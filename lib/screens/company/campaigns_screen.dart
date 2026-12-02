import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/ui_helpers.dart';
import '../../core/utils/formatters.dart';
import '../../models/poster.dart';
import '../../providers/app_data_provider.dart';
import '../../widgets/app_card.dart';
import '../../widgets/poster_visual.dart';
import '../../widgets/tiles.dart';
import '../../models/review.dart';
import '../common/reviews_section.dart';
import 'create_campaign_screen.dart';

class CampaignsScreen extends StatefulWidget {
  const CampaignsScreen({super.key});

  @override
  State<CampaignsScreen> createState() => _CampaignsScreenState();
}

class _CampaignsScreenState extends State<CampaignsScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 3, vsync: this);

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppDataProvider data = context.watch<AppDataProvider>();
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final List<Campaign> all = data.myCampaigns;
    final List<Campaign> actives = all.where((Campaign c) => c.status == CampaignStatus.active).toList();
    final List<Campaign> pending = all
        .where((Campaign c) => c.status == CampaignStatus.pending || c.status == CampaignStatus.draft)
        .toList();
    final List<Campaign> ended = all
        .where((Campaign c) => c.status == CampaignStatus.completed || c.status == CampaignStatus.refused)
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('Campagnes')),
        actions: [
          IconButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const CreateCampaignScreen()),
            ),
            icon: const Icon(Icons.add_circle_outline_rounded),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(42),
          child: TabBar(
            controller: _tabs,
            labelColor: AppColors.primary,
            indicatorColor: AppColors.primary,
            unselectedLabelColor: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
            labelStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
            tabs: [
              Tab(text: 'Actives (${actives.length})'),
              Tab(text: 'En attente (${pending.length})'),
              Tab(text: 'Terminées (${ended.length})'),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const CreateCampaignScreen()),
        ),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Nouvelle affiche', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5)),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          _list(context, data, actives),
          _list(context, data, pending),
          _list(context, data, ended),
        ],
      ),
    );
  }

  Widget _list(BuildContext context, AppDataProvider data, List<Campaign> items) {
    if (items.isEmpty) {
      return const EmptyState(
        icon: Icons.campaign_outlined,
        title: 'Aucune campagne ici',
        subtitle: 'Créez une affiche pour diffuser votre marque auprès des membres EliP.',
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 90),
      children: items
          .map(
            (Campaign c) => CampaignTile(
              campaign: c,
              poster: data.posterById(c.posterId ?? ''),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => CampaignDetailScreen(campaign: c)),
              ),
            ),
          )
          .toList(),
    );
  }
}

class CampaignDetailScreen extends StatelessWidget {
  const CampaignDetailScreen({super.key, required this.campaign});

  final Campaign campaign;

  @override
  Widget build(BuildContext context) {
    final AppDataProvider data = context.watch<AppDataProvider>();
    final Poster? poster = data.posterById(campaign.posterId ?? '');
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final double commissionValue = campaign.spent * data.settings.commissionRate;

    return Scaffold(
      appBar: AppBar(title: const Text('Détail de la campagne')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          if (poster != null) PosterVisual(poster: poster, height: 170),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Text(
                  campaign.title,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                  ),
                ),
              ),
              StatusChip(
                label: campaign.status.label,
                color: campaign.status == CampaignStatus.active ? AppColors.success : AppColors.warning,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${Fmt.date(campaign.startDate)} → ${Fmt.date(campaign.endDate)} • ${campaign.daysLeft} jours restants',
            style: const TextStyle(fontSize: 11, color: AppColors.textSecondary, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 14),
          AppCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(child: _stat(isDark, 'Vues validées', Fmt.views(campaign.views), AppColors.primary)),
                    Expanded(child: _stat(isDark, 'Membres', '${campaign.members}', const Color(0xFF0F766E))),
                    Expanded(child: _stat(isDark, 'Budget', Fmt.moneyShort(campaign.budget), AppColors.orange)),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: campaign.progress,
                    minHeight: 9,
                    backgroundColor: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Text(
                      'Dépensé : ${Fmt.money(campaign.spent)}',
                      style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: AppColors.textSecondary),
                    ),
                    const Spacer(),
                    Text(
                      'Restant : ${Fmt.money(campaign.remaining)}',
                      style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: AppColors.primary),
                    ),
                  ],
                ),
              ],
            ),
          ),
          SectionHeader(title: 'Facturation EliP'),
          AppCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                _row(context, 'Tarif facturé (entreprise)', '${Fmt.decimal(data.settings.companyRate)} FCFA / vue'),
                const Divider(height: 16),
                _row(context, 'Reversé aux membres', '${Fmt.decimal(data.settings.memberRate)} FCFA / vue'),
                const Divider(height: 16),
                _row(context, 'Commission éditeur', '${(data.settings.commissionRate * 100).round()} %'),
                const Divider(height: 16),
                _row(context, 'Coût total des vues', Fmt.money(campaign.spent)),
                const Divider(height: 16),
                _row(context, 'Dont commission EliP', Fmt.money(commissionValue), highlight: true),
              ],
            ),
          ),
          ReviewsSection(
            targetId: campaign.posterId ?? campaign.id,
            target: ReviewTarget.campaign,
            rateLabel: 'Noter cette campagne',
          ),
          const SizedBox(height: 4),
          SizedBox(
            height: 44,
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => showRateMembersSheet(context),
              icon: const Icon(Icons.people_alt_rounded, size: 17),
              label: const Text('Noter un membre diffuseur', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                side: BorderSide(color: alpha(AppColors.primary, 0.4)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (campaign.isLowBudget)
            InfoBanner(
              message: 'Budget restant inférieur à 1 000 FCFA : rechargez pour poursuivre la diffusion.',
              color: AppColors.danger,
              icon: Icons.warning_amber_rounded,
            ),
          const SizedBox(height: 12),
          Text(
            'La campagne est diffusée automatiquement après validation par l’équipe EliP. Vous pouvez suspendre la diffusion à tout moment depuis le support.',
            style: TextStyle(
              fontSize: 10.5,
              height: 1.5,
              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _stat(bool isDark, String label, String value, Color color) {
    return Column(
      children: [
        Text(value, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: color)),
        Text(
          label,
          style: TextStyle(
            fontSize: 9.5,
            fontWeight: FontWeight.w600,
            color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _row(BuildContext context, String label, String value, {bool highlight = false}) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
            color: highlight ? AppColors.orange : (isDark ? AppColors.textPrimaryDark : AppColors.textPrimary),
          ),
        ),
      ],
    );
  }
}
