enum PosterType { digital, physical }

extension PosterTypeX on PosterType {
  String get label => this == PosterType.digital ? 'Affiche numérique' : 'Affiche physique';
  String get shortLabel => this == PosterType.digital ? 'Numérique' : 'Physique';
}

enum PosterStatus { pending, approved, published, refused, expired }

extension PosterStatusX on PosterStatus {
  String get label => switch (this) {
        PosterStatus.pending => 'En attente',
        PosterStatus.approved => 'Validée',
        PosterStatus.published => 'Publiée',
        PosterStatus.refused => 'Refusée',
        PosterStatus.expired => 'Terminée',
      };
}

/// Affiche (campagne visuelle) diffusée par les membres.
class Poster {
  Poster({
    required this.id,
    required this.title,
    required this.description,
    required this.advertiser,
    required this.type,
    required this.startDate,
    required this.endDate,
    this.companyId = 'c1',
    this.status = PosterStatus.published,
    this.budget = 100000,
    this.spent = 0,
    this.views = 0,
    this.members = 0,
    this.estimatedGain = 0,
    this.maxViewsPerMemberPerDay = 500,
    this.maxViewsTotal = 0,
    this.category = 'Promotion',
    this.cta = 'Découvrir',
    this.gradientIndex = 0,
    this.isFresh = false,
    this.quotaNote = '',
    this.imageUrl = '',
    this.createdByUserId = '',
  });

  final String id;
  final String title;
  final String description;
  final String advertiser;
  final PosterType type;
  final String companyId;
  PosterStatus status;
  DateTime startDate;
  DateTime endDate;
  double budget;
  double spent;
  int views;
  int members;
  double estimatedGain;
  int maxViewsPerMemberPerDay;
  int maxViewsTotal;
  String category;
  String cta;
  int gradientIndex;
  bool isFresh;
  String quotaNote;

  /// URL du visuel envoyé sur Supabase Storage (vide = visuel dégradé local).
  String imageUrl;

  /// Utilisateur de l'entreprise ayant créé la campagne (facturation multi-utilisateurs).
  String createdByUserId;

  bool get isDigital => type == PosterType.digital;
  bool get isPublished => status == PosterStatus.published;
  bool get isRunning => isPublished && endDate.isAfter(DateTime.now());

  double get budgetProgress => budget <= 0 ? 0 : (spent / budget).clamp(0.0, 1.0);

  int get daysLeft {
    final int d = endDate.difference(DateTime.now()).inDays;
    return d < 0 ? 0 : d;
  }

  int get daysTotal {
    final int d = endDate.difference(startDate).inDays;
    return d <= 0 ? 1 : d;
  }
}

enum CampaignStatus { draft, pending, active, paused, completed, refused }

extension CampaignStatusX on CampaignStatus {
  String get label => switch (this) {
        CampaignStatus.draft => 'Brouillon',
        CampaignStatus.pending => 'En attente',
        CampaignStatus.active => 'Active',
        CampaignStatus.paused => 'En pause',
        CampaignStatus.completed => 'Terminée',
        CampaignStatus.refused => 'Refusée',
      };
}

/// Campagne d'une entreprise.
class Campaign {
  Campaign({
    required this.id,
    required this.companyId,
    required this.companyName,
    required this.title,
    required this.budget,
    required this.spent,
    required this.views,
    required this.members,
    required this.startDate,
    required this.endDate,
    this.status = CampaignStatus.active,
    this.posterId,
    this.gradientIndex = 0,
    this.type = PosterType.digital,
    this.createdByUserId = '',
    this.imageUrl = '',
    this.invoiceId = '',
  });

  final String id;
  final String companyId;
  final String companyName;
  final String title;
  final String? posterId;
  double budget;
  double spent;
  int views;
  int members;
  CampaignStatus status;
  DateTime startDate;
  DateTime endDate;
  int gradientIndex;
  PosterType type;

  /// Utilisateur de l'entreprise qui a créé la campagne (clé de facturation).
  String createdByUserId;

  /// Visuel de la campagne (URL Storage ou chemin local).
  String imageUrl;

  /// Facture rattachée (générée par période + utilisateur).
  String invoiceId;

  double get progress => budget <= 0 ? 0 : (spent / budget).clamp(0.0, 1.0);
  double get remaining => budget - spent;
  bool get isLowBudget => remaining < 1000;
  int get daysLeft {
    final int d = endDate.difference(DateTime.now()).inDays;
    return d < 0 ? 0 : d;
  }
}
