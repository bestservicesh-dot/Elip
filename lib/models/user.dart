import 'wallet.dart';

enum UserRole { member, company, admin }

extension UserRoleX on UserRole {
  String get label => switch (this) {
        UserRole.member => 'Membre',
        UserRole.company => 'Entreprise',
        UserRole.admin => 'Admin / Éditeur',
      };

  String get subtitle => switch (this) {
        UserRole.member => 'Je diffuse les affiches et je gagne',
        UserRole.company => 'Je diffuse ma marque auprès des membres',
        UserRole.admin => 'Je gère la plateforme EliP',
      };
}

/// Type de support déclaré par le membre.
enum SupportType { vehicle, moto, wall, house, shop, social }

extension SupportTypeX on SupportType {
  String get label => switch (this) {
        SupportType.vehicle => 'Véhicule (taxi / voiture)',
        SupportType.moto => 'Moto',
        SupportType.wall => 'Mur',
        SupportType.house => 'Maison',
        SupportType.shop => 'Boutique',
        SupportType.social => 'Réseaux sociaux',
      };

  String get shortLabel => switch (this) {
        SupportType.vehicle => 'Véhicule',
        SupportType.moto => 'Moto',
        SupportType.wall => 'Mur',
        SupportType.house => 'Maison',
        SupportType.shop => 'Boutique',
        SupportType.social => 'Réseaux',
      };

  bool get isPhysical => this != SupportType.social;
}

enum MemberStatus { pending, active, blocked }

extension MemberStatusX on MemberStatus {
  String get label => switch (this) {
        MemberStatus.pending => 'En attente',
        MemberStatus.active => 'Actif',
        MemberStatus.blocked => 'Bloqué',
      };
}

enum BadgeTier { nouveau, actif, pro, vip, ambassadeur }

extension BadgeTierX on BadgeTier {
  String get label => switch (this) {
        BadgeTier.nouveau => 'Nouveau',
        BadgeTier.actif => 'Actif',
        BadgeTier.pro => 'Pro',
        BadgeTier.vip => 'VIP',
        BadgeTier.ambassadeur => 'Ambassadeur',
      };

  String get emoji => switch (this) {
        BadgeTier.nouveau => '🌱',
        BadgeTier.actif => '⚡',
        BadgeTier.pro => '🏅',
        BadgeTier.vip => '💎',
        BadgeTier.ambassadeur => '👑',
      };
}

class MemberProfile {
  MemberProfile({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.phone,
    this.email = '',
    this.city = 'Cotonou',
    this.country = 'Bénin',
    this.support = SupportType.moto,
    this.status = MemberStatus.active,
    this.badge = BadgeTier.actif,
    this.balance = 0,
    this.totalWithdrawn = 0,
    this.monthEarnings = 0,
    this.todayEarnings = 0,
    this.activePosters = 0,
    this.pendingProofs = 0,
    this.approvedViews = 0,
    this.streakDays = 0,
    this.referrals = 0,
    this.rating = 4.8,
    this.referralCode = '',
    this.sponsorCode,
    this.payoutNetwork = PaymentNetwork.mtn,
    this.payoutAccount = '',
    this.kycStatus = 'Vérifié',
    this.identityNumber = '',
    this.avatarUrl = '',
    this.identityUrl = '',
    DateTime? joinedAt,
    this.notificationsEnabled = true,
  }) : joinedAt = joinedAt ?? DateTime(2024, 3, 12);

  final String id;
  String firstName;
  String lastName;
  String phone;
  String email;
  String city;
  String country;
  SupportType support;
  MemberStatus status;
  BadgeTier badge;
  double balance;
  double totalWithdrawn;
  double monthEarnings;
  double todayEarnings;
  int activePosters;
  int pendingProofs;
  int approvedViews;
  int streakDays;
  int referrals;
  double rating;
  String referralCode;
  String? sponsorCode;
  PaymentNetwork payoutNetwork;
  String payoutAccount;
  String kycStatus;
  String identityNumber;
  String avatarUrl;

  /// URL de la pièce d'identité (KYC) envoyée sur Supabase Storage.
  String identityUrl;
  DateTime joinedAt;
  bool notificationsEnabled;

  String get fullName => '$firstName $lastName'.trim();

  String get initials =>
      '${firstName.isEmpty ? '?' : firstName[0]}${lastName.isEmpty ? '' : lastName[0]}'.toUpperCase();

  /// Un membre peut retirer si son compte est actif et validé.
  bool get canSubmitProofs => status == MemberStatus.active;
}

enum CompanyStatus { pending, active, suspended }

extension CompanyStatusX on CompanyStatus {
  String get label => switch (this) {
        CompanyStatus.pending => 'En attente',
        CompanyStatus.active => 'Actif',
        CompanyStatus.suspended => 'Suspendu',
      };
}

class CompanyProfile {
  CompanyProfile({
    required this.id,
    required this.name,
    required this.rccm,
    required this.ifu,
    required this.sector,
    required this.manager,
    required this.phone,
    required this.email,
    this.balance = 0,
    this.spent = 0,
    this.totalViews = 0,
    this.activeMembers = 0,
    this.campaignsCount = 0,
    this.status = CompanyStatus.active,
    this.logoText = '',
    this.logoUrl = '',
    this.city = 'Cotonou',
    DateTime? joinedAt,
  }) : joinedAt = joinedAt ?? DateTime(2024, 2, 2);

  final String id;
  String name;
  String rccm;
  String ifu;
  String sector;
  String manager;
  String phone;
  String email;
  double balance;
  double spent;
  int totalViews;
  int activeMembers;
  int campaignsCount;
  CompanyStatus status;
  String logoText;

  /// URL du logo envoyé sur Supabase Storage.
  String logoUrl;
  String city;
  DateTime joinedAt;

  String get initials => logoText.isNotEmpty
      ? logoText
      : (name.isEmpty ? '?' : name.trim().substring(0, 2).toUpperCase());

  bool get hasLowBalance => balance < 1000;
}
