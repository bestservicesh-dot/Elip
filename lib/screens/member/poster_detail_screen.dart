import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/ui.dart';
import '../../models/poster.dart';
import '../../models/review.dart';
import '../../providers/app_data_provider.dart';
import '../../widgets/app_card.dart';
import '../../widgets/buttons.dart';
import '../../widgets/gradient_header.dart';
import '../../widgets/poster_visual.dart';
import '../common/reviews_section.dart';
import 'physical_proof_screen.dart';
import 'submit_proof_screen.dart';

class PosterDetailScreen extends StatelessWidget {
  const PosterDetailScreen({super.key, required this.poster});

  final Poster poster;

  @override
  Widget build(BuildContext context) {
    final AppDataProvider data = context.watch<AppDataProvider>();
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final bool downloaded = data.downloadedPosterIds.contains(poster.id);

    return Scaffold(
      body: Column(
        children: [
          GradientHeader(
            title: poster.type.label,
            subtitle: poster.advertiser,
            onBack: () => Navigator.of(context).pop(),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              children: [
                PosterVisual(
                  poster: poster,
                  height: 210,
                  showWatermark: downloaded,
                  watermarkText: data.watermarkFor(poster),
                  borderRadius: 18,
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    StatusChip(
                      label: poster.type.shortLabel,
                      color: poster.isDigital ? AppColors.info : AppColors.orange,
                    ),
                    const SizedBox(width: 6),
                    StatusChip(label: '${poster.daysLeft} j restants', color: AppColors.success, filled: false),
                    const Spacer(),
                    if (poster.isFresh)
                      const StatusChip(label: 'NOUVEAU', color: AppColors.orange),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  poster.title,
                  style: TextStyle(
                    fontSize: 19,
                    height: 1.2,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.4,
                    color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  poster.description,
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.5,
                    color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 14),
                AppCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      _row(context, 'Période', '${Fmt.shortDate(poster.startDate)} → ${Fmt.shortDate(poster.endDate)}'),
                      Divider(color: isDark ? AppColors.darkBorder : AppColors.lightBorder, height: 18),
                      _row(
                        context,
                        poster.isDigital ? 'Rémunération' : 'Rémunération',
                        poster.isDigital
                            ? '${Fmt.decimal(data.settings.memberRate)} FCFA / vue validée'
                            : '${data.settings.physicalDailyRate.round()} FCFA / jour (3 preuves)',
                      ),
                      Divider(color: isDark ? AppColors.darkBorder : AppColors.lightBorder, height: 18),
                      _row(
                        context,
                        'Quota',
                        poster.isDigital
                            ? '${poster.maxViewsPerMemberPerDay} vues / membre / jour'
                            : '3 preuves / jour (matin, midi, soir)',
                      ),
                      Divider(color: isDark ? AppColors.darkBorder : AppColors.lightBorder, height: 18),
                      _row(context, 'Gain estimé', Fmt.money(poster.estimatedGain), highlight: true),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                InfoBanner(
                  message: data.settings.watermarkEnabled
                      ? 'Filigrane anti-fraude : ${data.watermarkFor(poster)} est injecté automatiquement dans votre copie téléchargée pour tracer les vues.'
                      : 'Le filigrane est désactivé par l’administrateur.',
                  color: AppColors.primary,
                ),
                const SizedBox(height: 14),
                if (poster.isDigital) ...[
                  Text(
                    'Partager sur',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: ['WhatsApp', 'Facebook', 'Instagram', 'TikTok', 'Telegram']
                        .map(
                          (String n) => Expanded(
                            child: GestureDetector(
                              onTap: () => showSnack(context, 'Affiche copiée pour $n — collez-la sur votre statut.', success: true),
                              child: Container(
                                margin: const EdgeInsets.only(right: 6),
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                decoration: BoxDecoration(
                                  color: isDark ? AppColors.darkCard : Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
                                ),
                                child: Center(
                                  child: Text(
                                    n.substring(0, n.length > 2 ? 2 : 2),
                                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: AppColors.primary),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 16),
                  PrimaryButton(
                    label: downloaded ? 'Affiche téléchargée' : context.tr('Télécharger'),
                    icon: downloaded ? Icons.check_circle_rounded : Icons.download_rounded,
                    variant: downloaded ? ButtonVariant.ghost : ButtonVariant.primary,
                    onPressed: () async {
                      await data.downloadPoster(poster);
                      if (context.mounted) {
                        showSnack(context, 'Affiche prête dans votre galerie EliP', success: true);
                      }
                    },
                  ),
                  const SizedBox(height: 10),
                  PrimaryButton(
                    label: context.tr('Soumettre une preuve'),
                    icon: Icons.upload_rounded,
                    variant: ButtonVariant.orange,
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => SubmitProofScreen(poster: poster)),
                    ),
                  ),
                ] else
                  PrimaryButton(
                    label: 'Preuves du jour (3 créneaux)',
                    icon: Icons.photo_camera_rounded,
                    variant: ButtonVariant.orange,
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => PhysicalProofScreen(poster: poster)),
                    ),
                  ),
                const SizedBox(height: 4),
                ReviewsSection(
                  targetId: poster.id,
                  target: ReviewTarget.campaign,
                  rateLabel: 'Noter cette campagne',
                ),
                const SizedBox(height: 10),
                AppCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Règles de diffusion',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 8),
                      ..._rules(poster.isDigital).map(
                        (String r) => Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(Icons.check_circle_rounded, size: 14, color: AppColors.success),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  r,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    height: 1.4,
                                    color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<String> _rules(bool digital) => digital
      ? const [
          'Publiez l’affiche sur WhatsApp Statut, Facebook, Instagram, TikTok ou Telegram.',
          'Attendez au moins 24 h puis faites une capture montrant le nombre de vues visible.',
          'Une seule capture par affiche et par jour. Les doublons sont détectés automatiquement.',
          'La capture doit être non recadrée et datée du jour.',
        ]
      : const [
          'Retirez l’affiche physique au siège EliP (Ganhi, Cotonou) sur présentation de votre code membre.',
          'Collez-la sur votre véhicule, moto, mur ou boutique de manière visible.',
          'Envoyez trois photos : matin (07h–10h), midi (12h–14h), soir (17h–20h).',
          'Chaque photo doit montrer l’affiche + le support + la date et la position GPS.',
          'Si une preuve manque, aucun paiement n’est effectué pour la journée.',
        ];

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
