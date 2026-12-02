import '../core/config/editor_info.dart';

/// Rôle d'un utilisateur rattaché à un compte entreprise.
///
/// La facturation EliP est **multi-utilisateurs** : chaque campagne est créée
/// par un utilisateur précis et les factures sont éditées par utilisateur puis
/// consolidées pour l'entreprise.
enum CompanyUserRole { owner, finance, communication, viewer }

extension CompanyUserRoleX on CompanyUserRole {
  String get label => switch (this) {
        CompanyUserRole.owner => 'Administrateur',
        CompanyUserRole.finance => 'Finance',
        CompanyUserRole.communication => 'Communication',
        CompanyUserRole.viewer => 'Lecture seule',
      };

  String get shortLabel => switch (this) {
        CompanyUserRole.owner => 'Admin',
        CompanyUserRole.finance => 'Finance',
        CompanyUserRole.communication => 'Com.',
        CompanyUserRole.viewer => 'Lecture',
      };

  String get description => switch (this) {
        CompanyUserRole.owner => 'Accès complet, gestion de l’équipe et de la facturation',
        CompanyUserRole.finance => 'Recharges, paiements et téléchargement des factures',
        CompanyUserRole.communication => 'Création et suivi des campagnes',
        CompanyUserRole.viewer => 'Consultation des performances uniquement',
      };

  bool get canCreateCampaigns =>
      this == CompanyUserRole.owner ||
      this == CompanyUserRole.finance ||
      this == CompanyUserRole.communication;

  bool get canPay => this == CompanyUserRole.owner || this == CompanyUserRole.finance;

  bool get canManageTeam => this == CompanyUserRole.owner;
}

/// Utilisateur d'un compte entreprise (collaborateur autorisé).
class CompanyUser {
  CompanyUser({
    required this.id,
    required this.companyId,
    required this.fullName,
    required this.email,
    this.phone = '',
    this.role = CompanyUserRole.communication,
    this.active = true,
    DateTime? createdAt,
    this.initials = '',
  }) : createdAt = createdAt ?? DateTime(2025, 1, 6);

  final String id;
  final String companyId;
  String fullName;
  String email;
  String phone;
  CompanyUserRole role;
  bool active;
  final DateTime createdAt;
  String initials;

  String get displayInitials {
    if (initials.isNotEmpty) return initials;
    final List<String> parts =
        fullName.trim().split(RegExp(r'\s+')).where((String p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  /// Libellé utilisé dans les factures PDF et les filtres.
  String get invoiceLabel => '$fullName — $email';

  static String demoOwnerName({String company = EditorInfo.brandName}) =>
      'Responsable $company';
}
