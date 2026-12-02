import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/config/editor_info.dart';
import '../../core/l10n/app_l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/ui_helpers.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/ui.dart';
import '../../models/company_user.dart';
import '../../models/invoice.dart';
import '../../models/user.dart';
import '../../models/wallet.dart';
import '../../providers/app_data_provider.dart';
import '../../services/pdf_service.dart';
import '../../widgets/app_card.dart';
import '../../widgets/buttons.dart';
import '../../widgets/tiles.dart';
import '../common/receipt_screen.dart';
import 'recharge_screen.dart';
import 'team_screen.dart';

/// Période de facturation proposée à l'entreprise.
enum BillingRange { currentMonth, lastMonth, all }

extension BillingRangeX on BillingRange {
  String get label => switch (this) {
        BillingRange.currentMonth => 'Ce mois',
        BillingRange.lastMonth => 'Mois dernier',
        BillingRange.all => 'Tout',
      };
}

/// Factures & reçus entreprise — **facturation PDF multi-utilisateurs**.
///
/// Chaque campagne est rattachée à un utilisateur de l'équipe ; l'écran permet
/// d'exporter la facture d'un utilisateur ou un relevé consolidé multi-pages.
class InvoicesScreen extends StatefulWidget {
  const InvoicesScreen({super.key});

  @override
  State<InvoicesScreen> createState() => _InvoicesScreenState();
}

class _InvoicesScreenState extends State<InvoicesScreen> {
  BillingRange _range = BillingRange.currentMonth;
  final Set<String> _selected = <String>{};
  bool _exporting = false;

  DateTime get _start {
    final DateTime now = DateTime.now();
    return switch (_range) {
      BillingRange.currentMonth => DateTime(now.year, now.month),
      BillingRange.lastMonth => DateTime(now.year, now.month - 1),
      BillingRange.all => DateTime(2024, 1),
    };
  }

  DateTime get _end {
    final DateTime now = DateTime.now();
    return switch (_range) {
      BillingRange.currentMonth => DateTime(now.year, now.month + 1, 0),
      BillingRange.lastMonth => DateTime(now.year, now.month, 0),
      BillingRange.all => now,
    };
  }

  String get _periodLabel {
    final DateTime from = _start;
    final DateTime to = _end;
    return '${_monthLabel(from)} → ${_monthLabel(to)}';
  }

  static String _monthLabel(DateTime d) {
    const List<String> months = <String>[
      'janvier', 'février', 'mars', 'avril', 'mai', 'juin',
      'juillet', 'août', 'septembre', 'octobre', 'novembre', 'décembre',
    ];
    return '${months[d.month - 1]} ${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    final AppDataProvider data = context.watch<AppDataProvider>();
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final CompanyProfile? company = data.currentCompany;
    final List<CompanyInvoice> invoices =
        data.invoicesForPeriod(start: _start, end: _end);
    final CompanyInvoice? consolidated =
        data.consolidatedForPeriod(start: _start, end: _end);
    final List<WalletTransaction> recharges = data.companyTransactions
        .where((WalletTransaction t) => t.type == WalletTxType.recharge)
        .toList();
    final double totalRecharged =
        recharges.fold<double>(0, (double sum, WalletTransaction t) => sum + t.amount);
    final double totalInvoiced =
        invoices.fold<double>(0, (double sum, CompanyInvoice i) => sum + i.total);

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('Factures & reçus')),
        actions: <Widget>[
          IconButton(
            tooltip: 'Équipe & utilisateurs',
            icon: const Icon(Icons.groups_rounded),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const TeamScreen()),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
        children: <Widget>[
          AppCard(
            padding: const EdgeInsets.all(16),
            gradient: AppColors.brandGradient,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Facturé sur la période',
                  style: TextStyle(
                    color: alpha(Colors.white, 0.8),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  Fmt.money(totalInvoiced),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.8,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: <Widget>[
                    Expanded(child: _mini('Total rechargé', Fmt.moneyShort(totalRecharged))),
                    Expanded(child: _mini('Solde', Fmt.moneyShort(company?.balance ?? 0))),
                    Expanded(child: _mini('Utilisateurs', '${invoices.length}')),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: <Widget>[
                    const Icon(Icons.info_outline_rounded, color: Colors.white, size: 13),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Tarif ${Fmt.decimal(data.settings.companyRate)} FCFA / vue · '
                        'documents émis par ${EditorInfo.editorName}',
                        style: TextStyle(
                          color: alpha(Colors.white, 0.85),
                          fontSize: 9.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: <Widget>[
              Expanded(
                child: SizedBox(
                  height: 44,
                  child: ElevatedButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => const RechargeScreen()),
                    ),
                    icon: const Icon(Icons.add_card_rounded, size: 17),
                    label: Text(
                      context.tr('Recharger'),
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.orange,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SizedBox(
                  height: 44,
                  child: OutlinedButton.icon(
                    onPressed: invoices.isEmpty || _exporting
                        ? null
                        : () => _exportBundle(data, invoices, consolidated),
                    icon: _exporting
                        ? const SizedBox(
                            height: 14,
                            width: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.picture_as_pdf_rounded, size: 17),
                    label: const Text(
                      'Relevé PDF',
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Wrap(
              spacing: 8,
              children: BillingRange.values
                  .map(
                    (BillingRange r) => ChoiceChip(
                      label: Text(r.label, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                      selected: _range == r,
                      onSelected: (_) => setState(() {
                        _range = r;
                        _selected.clear();
                      }),
                    ),
                  )
                  .toList(),
            ),
          ),
          SectionHeader(title: 'Factures par utilisateur'),
          if (invoices.isEmpty)
            const EmptyState(
              icon: Icons.receipt_long_outlined,
              title: 'Aucune facture sur la période',
              subtitle: 'Les campagnes diffusées sur la période génèrent automatiquement une facture par utilisateur.',
            )
          else ...<Widget>[
            ...invoices.map((CompanyInvoice invoice) => _invoiceCard(context, data, invoice, isDark)),
            const SizedBox(height: 6),
            AppCard(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Sélection : ${_selected.length} facture(s)',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Exportez les factures cochées dans un seul PDF multi-pages.',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: PrimaryButton(
                          label: 'Tout sélectionner',
                          icon: Icons.checklist_rounded,
                          height: 42,
                          fontSize: 11.5,
                          variant: ButtonVariant.ghost,
                          onPressed: () => setState(() {
                            if (_selected.length == invoices.length) {
                              _selected.clear();
                            } else {
                              _selected
                                ..clear()
                                ..addAll(invoices.map((CompanyInvoice i) => i.number));
                            }
                          }),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: PrimaryButton(
                          label: 'Exporter la sélection',
                          icon: Icons.download_rounded,
                          height: 42,
                          fontSize: 11.5,
                          onPressed: _selected.isEmpty || _exporting
                              ? null
                              : () => _exportSelected(data, invoices, consolidated),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
          if (consolidated != null) ...<Widget>[
            SectionHeader(title: 'Facture consolidée'),
            AppCard(
              padding: const EdgeInsets.all(14),
              onTap: () => _exportConsolidated(data, consolidated),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Container(
                        height: 38,
                        width: 38,
                        decoration: BoxDecoration(
                          color: alpha(AppColors.orange, 0.14),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: const Icon(Icons.summarize_rounded, size: 18, color: AppColors.orange),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              consolidated.number,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                                color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                              ),
                            ),
                            Text(
                              '${consolidated.campaignCount} campagnes · ${Fmt.views(consolidated.viewsTotal)} vues',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: <Widget>[
                          Text(
                            Fmt.moneyShort(consolidated.total),
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900),
                          ),
                          StatusChip(
                            label: consolidated.computedStatus.label,
                            color: consolidated.computedStatus == InvoiceStatus.paid
                                ? AppColors.success
                                : AppColors.warning,
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: <Widget>[
                      const Icon(Icons.picture_as_pdf_rounded, size: 14, color: AppColors.primary),
                      const SizedBox(width: 6),
                      Text(
                        'Télécharger la facture consolidée (PDF)',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
          SectionHeader(title: 'Historique des recharges'),
          if (recharges.isEmpty)
            const EmptyState(
              icon: Icons.receipt_long_outlined,
              title: 'Aucune facture',
              subtitle: 'Chaque recharge génère automatiquement une facture PDF.',
            )
          else
            ...recharges.map(
              (WalletTransaction t) => AppCard(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ReceiptScreen(
                      title: 'Facture de recharge',
                      reference: t.reference,
                      rows: <List<String>>[
                        <String>[' Entreprise', company?.name ?? '-'],
                        <String>['Réseau', t.method?.label ?? 'Mobile Money'],
                        <String>['Date', Fmt.dateTime(t.date)],
                        <String>['Solde publicitaire', Fmt.money(company?.balance ?? 0)],
                      ],
                      totalLabel: 'Montant payé',
                      totalValue: Fmt.money(t.amount),
                    ),
                  ),
                ),
                child: Row(
                  children: <Widget>[
                    Container(
                      height: 38,
                      width: 38,
                      decoration: BoxDecoration(
                        color: alpha(AppColors.success, 0.12),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: const Icon(Icons.receipt_long_rounded, size: 18, color: AppColors.success),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            t.label,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            '${Fmt.dateTime(t.date)} • ${t.reference}',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      Fmt.moneyShort(t.amount),
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w900, color: AppColors.success),
                    ),
                    const Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.textSecondary),
                  ],
                ),
              ),
            ),
          SectionHeader(title: 'Mouvements de campagne'),
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            child: Column(
              children: data.companyTransactions.isEmpty
                  ? <Widget>[
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 20),
                        child: Text(
                          'Les dépenses de campagne apparaîtront ici.',
                          style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                        ),
                      ),
                    ]
                  : data.companyTransactions
                      .map(
                        (WalletTransaction t) => Column(
                          children: <Widget>[
                            TransactionTile(tx: t),
                            if (t != data.companyTransactions.last) const Divider(height: 1),
                          ],
                        ),
                      )
                      .toList(),
            ),
          ),
          const SizedBox(height: 12),
          Center(
            child: Text(
              'Documents émis par ${EditorInfo.editorFullName} · ${EditorInfo.editorEmail}',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w600,
                color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _invoiceCard(
    BuildContext context,
    AppDataProvider data,
    CompanyInvoice invoice,
    bool isDark,
  ) {
    final bool checked = _selected.contains(invoice.number);
    final CompanyUser? user = data.companyUserById(invoice.userId);
    return AppCard(
      key: ValueKey<String>(invoice.number),
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Checkbox(
                value: checked,
                visualDensity: VisualDensity.compact,
                onChanged: (bool? value) => setState(() {
                  if (value ?? false) {
                    _selected.add(invoice.number);
                  } else {
                    _selected.remove(invoice.number);
                  }
                }),
              ),
              Container(
                height: 34,
                width: 34,
                decoration: BoxDecoration(
                  color: alpha(AppColors.primary, 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: Text(
                  user?.displayInitials ?? 'TO',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    color: AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      invoice.userName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      '${invoice.userRole} · ${invoice.campaignCount} campagnes · ${Fmt.views(invoice.viewsTotal)} vues',
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w600,
                        color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  Text(
                    Fmt.moneyShort(invoice.total),
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w900,
                      color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                    ),
                  ),
                  StatusChip(
                    label: invoice.computedStatus.label,
                    color: invoice.computedStatus == InvoiceStatus.paid
                        ? AppColors.success
                        : (invoice.computedStatus == InvoiceStatus.issued
                            ? AppColors.warning
                            : AppColors.info),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              Text(
                invoice.number,
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w700,
                  color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                ),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: () => _exportSingle(data, invoice),
                icon: const Icon(Icons.picture_as_pdf_rounded, size: 15),
                label: const Text('PDF', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  minimumSize: const Size(0, 30),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Export PDF
  // ---------------------------------------------------------------------------

  Future<void> _exportSingle(AppDataProvider data, CompanyInvoice invoice) async {
    final CompanyProfile? company = data.currentCompany;
    if (company == null) return;
    setState(() => _exporting = true);
    final File? file = await PdfService.buildInvoicePdf(
      invoice: invoice,
      company: company,
      user: data.companyUserById(invoice.userId),
    );
    if (!mounted) return;
    setState(() => _exporting = false);
    _report(file, 'Facture ${invoice.number}');
  }

  Future<void> _exportConsolidated(AppDataProvider data, CompanyInvoice invoice) async {
    final CompanyProfile? company = data.currentCompany;
    if (company == null) return;
    setState(() => _exporting = true);
    final File? file = await PdfService.buildInvoicePdf(
      invoice: invoice,
      company: company,
    );
    if (!mounted) return;
    setState(() => _exporting = false);
    _report(file, 'Facture consolidée');
  }

  Future<void> _exportBundle(
    AppDataProvider data,
    List<CompanyInvoice> invoices,
    CompanyInvoice? consolidated,
  ) async {
    final CompanyProfile? company = data.currentCompany;
    if (company == null) return;
    setState(() => _exporting = true);
    final File? file = await PdfService.buildInvoiceBundlePdf(
      company: company,
      invoices: invoices,
      periodLabel: _periodLabel,
      users: data.currentCompanyUsers,
      consolidated: consolidated,
    );
    if (!mounted) return;
    setState(() => _exporting = false);
    _report(file, 'Relevé multi-utilisateurs');
  }

  Future<void> _exportSelected(
    AppDataProvider data,
    List<CompanyInvoice> invoices,
    CompanyInvoice? consolidated,
  ) async {
    final CompanyProfile? company = data.currentCompany;
    if (company == null) return;
    final List<CompanyInvoice> selected = invoices
        .where((CompanyInvoice i) => _selected.contains(i.number))
        .toList();
    if (selected.isEmpty) return;
    setState(() => _exporting = true);
    final File? file = await PdfService.buildInvoiceBundlePdf(
      company: company,
      invoices: selected,
      periodLabel: '${_periodLabel} · sélection',
      users: data.currentCompanyUsers,
      consolidated: consolidated,
    );
    if (!mounted) return;
    setState(() => _exporting = false);
    _report(file, '${selected.length} facture(s) sélectionnée(s)');
  }

  void _report(File? file, String label) {
    if (file == null) {
      showSnack(context, 'Génération du PDF impossible sur cet appareil', error: true);
      return;
    }
    showSnack(context, '$label enregistré : ${file.path}', success: true);
  }

  Widget _mini(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          value,
          style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w900),
        ),
        Text(
          label,
          style: TextStyle(color: alpha(Colors.white, 0.72), fontSize: 8.5, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}
