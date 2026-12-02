import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/ui_helpers.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/ui.dart';
import '../../models/review.dart';
import '../../models/user.dart';
import '../../providers/app_data_provider.dart';
import '../../widgets/app_card.dart';
import '../../widgets/avatars.dart';
import '../../widgets/buttons.dart';
import '../../widgets/rating.dart';

/// Bloc « Avis & évaluations » réutilisé côté membre et entreprise.
class ReviewsSection extends StatelessWidget {
  const ReviewsSection({
    super.key,
    required this.targetId,
    required this.target,
    this.title = 'Avis & évaluations',
    this.rateLabel = 'Noter cette campagne',
  });

  final String targetId;
  final ReviewTarget target;
  final String title;
  final String rateLabel;

  @override
  Widget build(BuildContext context) {
    final AppDataProvider data = context.watch<AppDataProvider>();
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final List<Review> reviews = data.reviewsFor(targetId);
    final double average = data.averageFor(targetId);
    final bool alreadyReviewed = data.hasReviewed(targetId);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(title: title),
        AppCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: alpha(AppColors.orange, 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: [
                        Text(
                          reviews.isEmpty ? '—' : average.toStringAsFixed(1),
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: AppColors.orangeDark),
                        ),
                        Text(
                          '${reviews.length} avis',
                          style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: AppColors.orangeDark),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        RatingStars(rating: average, size: 16, showValue: false),
                        const SizedBox(height: 3),
                        Text(
                          reviews.isEmpty
                              ? 'Aucune évaluation pour le moment.'
                              : 'Note moyenne des ${target == ReviewTarget.member ? 'entreprises' : 'membres'} EliP',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            height: 1.4,
                            color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (reviews.isNotEmpty) ...[
                const SizedBox(height: 6),
                Divider(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
                ...reviews.take(3).map(
                      (Review r) => ReviewTile(
                        authorName: r.authorName,
                        rating: r.rating,
                        date: r.createdAt,
                        comment: r.comment,
                      ),
                    ),
              ],
              const SizedBox(height: 6),
              if (alreadyReviewed)
                Row(
                  children: [
                    const Icon(Icons.check_circle_rounded, size: 15, color: AppColors.success),
                    const SizedBox(width: 6),
                    Text(
                      'Vous avez déjà évalué ${target.label.toLowerCase()}',
                      style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: AppColors.success),
                    ),
                  ],
                )
              else
                SizedBox(
                  height: 40,
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => showReviewSheet(context, targetId: targetId, target: target, title: rateLabel),
                    icon: const Icon(Icons.star_rounded, size: 16),
                    label: Text(rateLabel, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800)),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.orange,
                      side: BorderSide(color: alpha(AppColors.orange, 0.5)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Feuille de notation (étoiles + commentaire).
Future<void> showReviewSheet(
  BuildContext context, {
  required String targetId,
  required ReviewTarget target,
  required String title,
}) async {
  double rating = 0;
  final TextEditingController comment = TextEditingController();
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (BuildContext ctx) {
      return StatefulBuilder(
        builder: (BuildContext ctx, void Function(void Function()) setState) {
          final bool isDark = Theme.of(ctx).brightness == Brightness.dark;
          return Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 12,
              bottom: MediaQuery.viewInsetsOf(ctx).bottom + 20,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const BottomSheetHandle(),
                Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
                const SizedBox(height: 4),
                Text(
                  'Votre avis aide toute la communauté EliP à progresser.',
                  style: TextStyle(
                    fontSize: 11,
                    color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 14),
                Center(child: RatingInput(value: rating, onChanged: (double v) => setState(() => rating = v))),
                Center(
                  child: Text(
                    rating == 0
                        ? 'Touchez les étoiles'
                        : '${rating.toStringAsFixed(0)} / 5 — ${_labelFor(rating)}',
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.orange),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: comment,
                  maxLines: 3,
                  maxLength: 180,
                  style: const TextStyle(fontSize: 12.5),
                  decoration: const InputDecoration(
                    hintText: 'Commentaire (optionnel) : qualité de l’affiche, fiabilité, paiement…',
                  ),
                ),
                PrimaryButton(
                  label: 'Envoyer mon évaluation',
                  icon: Icons.send_rounded,
                  height: 48,
                  onPressed: () {
                    final String? error = ctx.read<AppDataProvider>().addReview(
                      targetId: targetId,
                      target: target,
                      rating: rating,
                      comment: comment.text,
                    );
                    if (error != null) {
                      showSnack(ctx, error, error: true);
                      return;
                    }
                    Navigator.of(ctx).pop();
                    showSnack(context, 'Merci ! Votre évaluation a été enregistrée.', success: true);
                  },
                ),
                const SizedBox(height: 6),
              ],
            ),
          );
        },
      );
    },
  );
  comment.dispose();
}

String _labelFor(double rating) {
  if (rating >= 5) return 'Excellent';
  if (rating >= 4) return 'Très bien';
  if (rating >= 3) return 'Correct';
  if (rating >= 2) return 'Moyen';
  return 'À améliorer';
}

/// Sheet entreprise : noter un membre diffuseur.
Future<void> showRateMembersSheet(BuildContext context) async {
  final AppDataProvider data = context.read<AppDataProvider>();
  final bool isDark = Theme.of(context).brightness == Brightness.dark;
  final List<MemberProfile> members = List<MemberProfile>.from(data.members)
    ..sort((MemberProfile a, MemberProfile b) => b.approvedViews.compareTo(a.approvedViews));
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (BuildContext ctx) {
      return DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.8,
        builder: (BuildContext c, ScrollController controller) {
          return ListView(
            controller: controller,
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
            children: [
              const BottomSheetHandle(),
              const Text('Noter un membre', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
              const SizedBox(height: 3),
              Text(
                'Évaluez la qualité de diffusion des membres actifs sur vos campagnes.',
                style: TextStyle(
                  fontSize: 11,
                  height: 1.4,
                  color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 10),
              ...members.take(8).map(
                    (MemberProfile m) => AppCard(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          MemberAvatar(member: m, size: 40, showBadge: true),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  m.fullName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
                                ),
                                Text(
                                  '${m.support.shortLabel} • ${Fmt.views(m.approvedViews)} vues • ${m.city}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 10, color: AppColors.textSecondary, fontWeight: FontWeight.w600),
                                ),
                                const SizedBox(height: 3),
                                RatingStars(rating: m.rating, size: 11),
                              ],
                            ),
                          ),
                          SizedBox(
                            height: 32,
                            child: TextButton(
                              onPressed: data.hasReviewed(m.id)
                                  ? null
                                  : () {
                                      Navigator.of(ctx).pop();
                                      showReviewSheet(
                                        context,
                                        targetId: m.id,
                                        target: ReviewTarget.member,
                                        title: 'Noter ${m.fullName}',
                                      );
                                    },
                              style: TextButton.styleFrom(
                                backgroundColor: data.hasReviewed(m.id)
                                    ? alpha(AppColors.success, 0.12)
                                    : alpha(AppColors.orange, 0.12),
                                padding: const EdgeInsets.symmetric(horizontal: 10),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
                              ),
                              child: Text(
                                data.hasReviewed(m.id) ? 'Noté' : 'Noter',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  color: data.hasReviewed(m.id) ? AppColors.success : AppColors.orangeDark,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
            ],
          );
        },
      );
    },
  );
}
