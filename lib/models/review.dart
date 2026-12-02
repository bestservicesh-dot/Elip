/// Cible d'une évaluation.
enum ReviewTarget { campaign, member, company }

extension ReviewTargetX on ReviewTarget {
  String get label => switch (this) {
        ReviewTarget.campaign => 'Campagne',
        ReviewTarget.member => 'Membre',
        ReviewTarget.company => 'Entreprise',
      };
}

/// Évaluation laissée par un membre (campagne/entreprise) ou une entreprise (membre).
class Review {
  Review({
    required this.id,
    required this.targetId,
    required this.target,
    required this.authorId,
    required this.authorName,
    required this.rating,
    required this.createdAt,
    this.comment = '',
    this.isFromCompany = false,
  });

  final String id;
  final String targetId;
  final ReviewTarget target;
  final String authorId;
  final String authorName;
  final double rating;
  final DateTime createdAt;
  final String comment;
  final bool isFromCompany;
}
