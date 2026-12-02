import 'poster.dart';

/// Statut d'une facture de diffusion.
enum InvoiceStatus { draft, issued, partiallyPaid, paid, cancelled }

extension InvoiceStatusX on InvoiceStatus {
  String get label => switch (this) {
        InvoiceStatus.draft => 'Brouillon',
        InvoiceStatus.issued => 'Émise',
        InvoiceStatus.partiallyPaid => 'Partiellement réglée',
        InvoiceStatus.paid => 'Réglée',
        InvoiceStatus.cancelled => 'Annulée',
      };

  bool get isSettled => this == InvoiceStatus.paid || this == InvoiceStatus.cancelled;
}

/// Ligne de facture (une campagne diffusée sur la période).
class InvoiceLine {
  const InvoiceLine({
    required this.campaignId,
    required this.label,
    required this.quantity,
    required this.unitPrice,
    this.detail = '',
    this.invoiceId = '',
  });

  final String campaignId;
  final String label;
  final String detail;

  /// Nombre de vues facturées.
  final int quantity;

  /// Tarif unitaire (FCFA / vue).
  final double unitPrice;

  final String invoiceId;

  double get total => quantity * unitPrice;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'campaign_id': campaignId,
        'label': label,
        'detail': detail,
        'quantity': quantity,
        'unit_price': unitPrice,
      };

  static InvoiceLine fromJson(Map<String, dynamic> json) => InvoiceLine(
        campaignId: '${json['campaign_id'] ?? ''}',
        label: '${json['label'] ?? ''}',
        detail: '${json['detail'] ?? ''}',
        quantity: (json['quantity'] as num?)?.toInt() ?? 0,
        unitPrice: (json['unit_price'] as num?)?.toDouble() ?? 0,
      );
}

/// Facture émise par l'éditeur (BSH) pour un compte entreprise.
///
/// Une facture est générée **par utilisateur** de l'entreprise sur une période
/// donnée, puis consolidée dans un relevé multi-utilisateurs (PDF multi-pages).
class CompanyInvoice {
  CompanyInvoice({
    required this.number,
    required this.companyId,
    required this.companyName,
    required this.periodStart,
    required this.periodEnd,
    required this.issuedAt,
    this.userId = '',
    this.userName = 'Tous les utilisateurs',
    this.userRole = '',
    this.lines = const <InvoiceLine>[],
    this.paid = 0,
    this.taxRate = 0,
    this.status = InvoiceStatus.issued,
    this.notes = '',
  });

  final String number;
  final String companyId;
  final String companyName;
  final String userId;
  final String userName;
  final String userRole;
  final DateTime periodStart;
  final DateTime periodEnd;
  final DateTime issuedAt;
  final List<InvoiceLine> lines;

  /// Montant déjà réglé (recharges affectées à la période).
  double paid;

  /// Taux de TVA appliqué (0 = « TVA non applicable » pour les micro-entreprises).
  final double taxRate;

  InvoiceStatus status;
  final String notes;

  double get subtotal =>
      lines.fold<double>(0, (double sum, InvoiceLine l) => sum + l.total);

  double get tax => subtotal * taxRate;

  double get total => subtotal + tax;

  double get balanceDue {
    final double due = total - paid;
    return due < 0 ? 0 : due;
  }

  int get viewsTotal => lines.fold<int>(0, (int sum, InvoiceLine l) => sum + l.quantity);

  int get campaignCount => lines.length;

  bool get isConsolidated => userId.isEmpty;

  DateTime get dueAt => issuedAt.add(const Duration(days: 15));

  /// Recalcule le statut en fonction du montant réglé.
  InvoiceStatus get computedStatus {
    if (status == InvoiceStatus.cancelled || status == InvoiceStatus.draft) return status;
    if (paid <= 0) return InvoiceStatus.issued;
    if (paid + 0.5 >= total) return InvoiceStatus.paid;
    return InvoiceStatus.partiallyPaid;
  }

  /// Numérotation lisible : `EliP-FAC-2026-11-ELIP-C1-U2`.
  static String buildNumber({
    required DateTime period,
    required String companyId,
    String userId = '',
  }) {
    final String ym =
        '${period.year}-${period.month.toString().padLeft(2, '0')}';
    final String company = companyId.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
    final String user = userId.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
    return 'EliP-FAC-$ym-$company${user.isEmpty ? '' : '-$user'}';
  }

  /// Construit la facture d'un utilisateur à partir de ses campagnes.
  factory CompanyInvoice.fromCampaigns({
    required String companyId,
    required String companyName,
    required List<Campaign> campaigns,
    required double unitPrice,
    required DateTime periodStart,
    required DateTime periodEnd,
    String userId = '',
    String userName = 'Tous les utilisateurs',
    String userRole = '',
    double paid = 0,
    double taxRate = 0,
    DateTime? issuedAt,
  }) {
    final List<InvoiceLine> lines = campaigns
        .where((Campaign c) => c.views > 0)
        .map(
          (Campaign c) => InvoiceLine(
            campaignId: c.id,
            label: c.title,
            detail: '${c.views} vues · ${c.members} diffuseurs · '
                '${c.type.shortLabel}',
            quantity: c.views,
            unitPrice: unitPrice,
          ),
        )
        .toList();
    return CompanyInvoice(
      number: buildNumber(period: periodStart, companyId: companyId, userId: userId),
      companyId: companyId,
      companyName: companyName,
      userId: userId,
      userName: userName,
      userRole: userRole,
      periodStart: periodStart,
      periodEnd: periodEnd,
      issuedAt: issuedAt ?? DateTime.now(),
      lines: lines,
      paid: paid,
      taxRate: taxRate,
      status: paid <= 0 ? InvoiceStatus.issued : InvoiceStatus.partiallyPaid,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'number': number,
        'company_id': companyId,
        'company_name': companyName,
        'user_id': userId,
        'user_name': userName,
        'user_role': userRole,
        'period_start': periodStart.toIso8601String(),
        'period_end': periodEnd.toIso8601String(),
        'issued_at': issuedAt.toIso8601String(),
        'lines': lines.map((InvoiceLine l) => l.toJson()).toList(),
        'paid': paid,
        'tax_rate': taxRate,
        'status': status.name,
        'notes': notes,
      };
}
