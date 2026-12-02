import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/ui_helpers.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/ui.dart';
import '../../models/poster.dart';
import '../../providers/app_data_provider.dart';
import '../../widgets/app_card.dart';

/// Publication quotidienne des affiches validées + réglage des quotas.
class PosterPublishScreen extends StatelessWidget {
  const PosterPublishScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppDataProvider data = context.watch<AppDataProvider>();
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final List<Poster> ready = data.posters
        .where((Poster p) => p.status == PosterStatus.approved || p.status == PosterStatus.pending)
        .toList();
    final List<Poster> live = data.posters.where((Poster p) => p.status == PosterStatus.published).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Publication du jour')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
        children: [
          AppCard(
            padding: const EdgeInsets.all(14),
            gradient: AppColors.brandGradient,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Affiches prêtes à publier',
                  style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 2),
                Text(
                  'La publication notifie automatiquement tous les membres actifs et ajoute l’affiche au fil du jour.',
                  style: TextStyle(color: alpha(Colors.white, 0.85), fontSize: 10.5, height: 1.4),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(color: alpha(Colors.white, 0.2), borderRadius: BorderRadius.circular(20)),
                      child: Text(
                        '${ready.length} en attente',
                        style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w800),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(color: alpha(Colors.white, 0.2), borderRadius: BorderRadius.circular(20)),
                      child: Text(
                        '${live.length} publiées',
                        style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          SectionHeader(title: 'À publier (${ready.length})'),
          if (ready.isEmpty)
            const EmptyState(
              icon: Icons.done_all_rounded,
              title: 'Tout est publié',
              subtitle: 'Aucune affiche en attente de publication aujourd’hui.',
            )
          else
            ...ready.map((Poster p) => _publishCard(context, data, p, isDark)),
          SectionHeader(title: 'En diffusion (${live.length})'),
          ...live.map(
            (Poster p) => AppCard(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          p.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
                        ),
                      ),
                      const StatusChip(label: 'En ligne', color: AppColors.success),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${p.type.shortLabel} • Quota ${p.maxViewsPerMemberPerDay} vues / membre / jour • ${p.daysLeft} j restants',
                    style: const TextStyle(fontSize: 10, color: AppColors.textSecondary, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: p.budgetProgress,
                      minHeight: 7,
                      backgroundColor: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Budget consommé : ${Fmt.money(p.spent)} / ${Fmt.money(p.budget)} • ${Fmt.views(p.views)} vues',
                    style: const TextStyle(fontSize: 9.5, color: AppColors.textSecondary, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _publishCard(BuildContext context, AppDataProvider data, Poster poster, bool isDark) {
    return AppCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  poster.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                  ),
                ),
              ),
              StatusChip(
                label: poster.status.label,
                color: poster.status == PosterStatus.approved ? AppColors.info : AppColors.warning,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${poster.advertiser} • ${poster.type.shortLabel} • Quota ${poster.maxViewsPerMemberPerDay} vues / membre / jour',
            style: const TextStyle(fontSize: 10, color: AppColors.textSecondary, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 38,
                  child: OutlinedButton(
                    onPressed: () async {
                      final String? quota = await showTextInputSheet(
                        context,
                        title: 'Quota de vues / membre / jour',
                        hint: '500',
                        initial: '${poster.maxViewsPerMemberPerDay}',
                        confirmLabel: 'Enregistrer',
                      );
                      if (quota != null) {
                        final int? value = int.tryParse(quota);
                        if (value != null && value > 0) {
                          poster.maxViewsPerMemberPerDay = value;
                          data.saveSettings();
                          if (context.mounted) {
                            showSnack(context, 'Quota mis à jour : $value vues / membre / jour', success: true);
                          }
                        }
                      }
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      side: BorderSide(color: alpha(AppColors.primary, 0.4)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    child: const Text('Quota', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: SizedBox(
                  height: 38,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      data.publishPoster(poster.id);
                      showSnack(context, 'Affiche publiée — membres notifiés', success: true);
                    },
                    icon: const Icon(Icons.publish_rounded, size: 15),
                    label: const Text('Publier maintenant', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.orange,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
