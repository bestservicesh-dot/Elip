import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/ui_helpers.dart';
import '../../core/utils/ui.dart';
import '../../models/poster.dart';
import '../../models/proof.dart';
import '../../providers/app_data_provider.dart';
import '../../widgets/app_card.dart';
import '../../widgets/tiles.dart';
import 'physical_proof_screen.dart';
import 'poster_detail_screen.dart';

class PostersScreen extends StatefulWidget {
  const PostersScreen({super.key, this.showProofHint = false});

  final bool showProofHint;

  @override
  State<PostersScreen> createState() => _PostersScreenState();
}

class _PostersScreenState extends State<PostersScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this, initialIndex: widget.showProofHint ? 2 : 0);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final AppDataProvider data = context.watch<AppDataProvider>();
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('Affiches')),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: alpha(AppColors.orange, 0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${data.digitalPosters.length + data.physicalPosters.length} actives',
                style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: AppColors.orange),
              ),
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(56),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Container(
              height: 44,
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkCard : const Color(0xFFF2F5FC),
                borderRadius: BorderRadius.circular(14),
              ),
              child: TabBar(
                controller: _tabs,
                indicator: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(12),
                ),
                indicatorSize: TabBarIndicatorSize.tab,
                indicatorPadding: const EdgeInsets.all(4),
                dividerHeight: 0,
                labelColor: Colors.white,
                unselectedLabelColor: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                labelStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
                unselectedLabelStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                tabs: const [
                  Tab(text: 'Numériques'),
                  Tab(text: 'Physiques'),
                  Tab(text: 'Mes preuves'),
                ],
              ),
            ),
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          _DigitalTab(posters: data.digitalPosters),
          _PhysicalTab(posters: data.physicalPosters),
          _ProofsTab(),
        ],
      ),
    );
  }
}

class _DigitalTab extends StatelessWidget {
  const _DigitalTab({required this.posters});

  final List<Poster> posters;

  @override
  Widget build(BuildContext context) {
    final AppDataProvider data = context.watch<AppDataProvider>();
    if (posters.isEmpty) {
      return const EmptyState(
        icon: Icons.image_not_supported_rounded,
        title: 'Aucune affiche numérique',
        subtitle: 'Revenez plus tard : de nouvelles campagnes sont publiées chaque jour.',
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      children: [
        InfoBanner(
          message: '1,5 FCFA par vue validée • Quota ${data.settings.maxViewsPerProof} vues / preuve • ${data.settings.maxSubmissionsPerDay} preuves / jour',
          color: AppColors.info,
        ),
        const SizedBox(height: 12),
        ...posters.map(
          (Poster p) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: PosterCard(
              poster: p,
              downloaded: data.downloadedPosterIds.contains(p.id),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => PosterDetailScreen(poster: p)),
              ),
              onDownload: () async {
                await data.downloadPoster(p);
                if (context.mounted) {
                  showSnack(context, 'Affiche téléchargée — filigrane ${data.watermarkFor(p)}', success: true);
                }
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _PhysicalTab extends StatelessWidget {
  const _PhysicalTab({required this.posters});

  final List<Poster> posters;

  @override
  Widget build(BuildContext context) {
    final AppDataProvider data = context.watch<AppDataProvider>();
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    if (posters.isEmpty) {
      return const EmptyState(
        icon: Icons.local_print_shop_rounded,
        title: 'Aucune affiche physique',
        subtitle: 'Les affiches à coller sur véhicule, moto, mur ou boutique sont annoncées ici.',
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      children: [
        InfoBanner(
          message: 'Trois preuves obligatoires par jour : Matin 07h–10h, Midi 12h–14h, Soir 17h–20h. Paiement : ${data.settings.physicalDailyRate.round()} FCFA / jour.',
          color: AppColors.orange,
          icon: Icons.schedule_rounded,
        ),
        const SizedBox(height: 12),
        ...posters.map((Poster p) {
          final List<ProofKind> done = data.physicalSlotsSubmitted(p);
          return AppCard(
            margin: const EdgeInsets.only(bottom: 10),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => PhysicalProofScreen(poster: p)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      height: 40,
                      width: 40,
                      decoration: BoxDecoration(
                        color: alpha(AppColors.orange, 0.14),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.local_print_shop_rounded, color: AppColors.orange, size: 20),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            '${p.advertiser} • ${p.category}',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    StatusChip(
                      label: '${done.length}/3',
                      color: done.length == 3 ? AppColors.success : AppColors.warning,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  p.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    height: 1.35,
                    color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(Icons.place_rounded, size: 14, color: alpha(AppColors.primary, 0.8)),
                    const SizedBox(width: 4),
                    const Text(
                      'Retrait au siège EliP — Ganhi, Cotonou',
                      style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
                    ),
                    const Spacer(),
                    Text(
                      _shortGain(p),
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: AppColors.orange),
                    ),
                  ],
                ),
              ],
            ),
          );
        }),
      ],
    );
  }
}

String _shortGain(Poster p) => '${p.type == PosterType.physical ? '100' : '1,5'} F / ${p.type == PosterType.physical ? 'jour' : 'vue'}';

class _ProofsTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final AppDataProvider data = context.watch<AppDataProvider>();
    final List<Proof> proofs = data.myProofs;
    if (proofs.isEmpty) {
      return const EmptyState(
        icon: Icons.photo_library_outlined,
        title: 'Aucune preuve soumise',
        subtitle: 'Téléchargez une affiche puis soumettez votre capture d’écran pour gagner.',
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      children: proofs.map((Proof p) => ProofTile(proof: p)).toList(),
    );
  }
}
