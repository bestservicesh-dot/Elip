import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/ui_helpers.dart';

/// Affichage d'une note (lecture seule).
class RatingStars extends StatelessWidget {
  const RatingStars({super.key, required this.rating, this.size = 15, this.showValue = true, this.count});

  final double rating;
  final double size;
  final bool showValue;
  final int? count;

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ...List<Widget>.generate(5, (int i) {
          final double value = rating - i;
          return Icon(
            value >= 0.75
                ? Icons.star_rounded
                : (value >= 0.25 ? Icons.star_half_rounded : Icons.star_outline_rounded),
            size: size,
            color: AppColors.orange,
          );
        }),
        if (showValue) ...[
          const SizedBox(width: 4),
          Text(
            rating.toStringAsFixed(1),
            style: TextStyle(
              fontSize: size * 0.78,
              fontWeight: FontWeight.w900,
              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
            ),
          ),
        ],
        if (count != null) ...[
          const SizedBox(width: 4),
          Text(
            '($count)',
            style: TextStyle(
              fontSize: size * 0.72,
              fontWeight: FontWeight.w600,
              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
            ),
          ),
        ],
      ],
    );
  }
}

/// Sélecteur de note interactif.
class RatingInput extends StatelessWidget {
  const RatingInput({super.key, required this.value, required this.onChanged, this.size = 34});

  final double value;
  final ValueChanged<double> onChanged;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List<Widget>.generate(5, (int i) {
        final bool filled = value >= i + 1;
        return GestureDetector(
          onTap: () => onChanged((i + 1).toDouble()),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: Icon(
              filled ? Icons.star_rounded : Icons.star_outline_rounded,
              size: size,
              color: filled ? AppColors.orange : alpha(AppColors.textSecondary, 0.5),
            ),
          ),
        );
      }),
    );
  }
}

/// Carte compacte d'un avis.
class ReviewTile extends StatelessWidget {
  const ReviewTile({super.key, required this.authorName, required this.rating, required this.date, this.comment = ''});

  final String authorName;
  final double rating;
  final DateTime date;
  final String comment;

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                height: 30,
                width: 30,
                decoration: BoxDecoration(color: alpha(AppColors.primary, 0.12), shape: BoxShape.circle),
                alignment: Alignment.center,
                child: Text(
                  authorName.isEmpty ? '?' : authorName.substring(0, 1).toUpperCase(),
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: AppColors.primary),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  authorName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                  ),
                ),
              ),
              RatingStars(rating: rating, size: 12, showValue: false),
            ],
          ),
          if (comment.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 5, left: 38),
              child: Text(
                comment,
                style: TextStyle(
                  fontSize: 11,
                  height: 1.4,
                  color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.only(top: 3, left: 38),
            child: Text(
              '${date.day}/${date.month}/${date.year}',
              style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}
