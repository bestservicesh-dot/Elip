import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/ui_helpers.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/ui.dart';
import '../../models/poster.dart';
import '../../models/user.dart';
import '../../providers/app_data_provider.dart';
import '../../widgets/app_card.dart';
import '../../widgets/inputs.dart';
import '../../widgets/tiles.dart';

class AdminCompaniesScreen extends StatefulWidget {
  const AdminCompaniesScreen({super.key});

  @override
  State<AdminCompaniesScreen> createState() => _AdminCompaniesScreenState();
}

class _AdminCompaniesScreenState extends State<AdminCompaniesScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final AppDataProvider data = context.watch<AppDataProvider>();
    List<CompanyProfile> companies = data.companies;
    if (_query.isNotEmpty) {
      final String q = _query.toLowerCase();
      companies = companies
          .where((CompanyProfile c) => c.name.toLowerCase().contains(q) || c.sector.toLowerCase().contains(q))
          .toList();
    }
    final double totalBalance = data.companies.fold<double>(0, (double s, CompanyProfile c) => s + c.balance);
    final double totalSpent = data.companies.fold<double>(0, (double s, CompanyProfile c) => s + c.spent);

    return Scaffold(
      appBar: AppBar(title: Text('${context.tr('Entreprises')} (${data.totalCompanies})')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
        children: [
          AppCard(
            padding: const EdgeInsets.all(14),
            gradient: AppColors.brandGradient,
            child: Row(
              children: [
                Expanded(child: _mini('Soldes cumulés', Fmt.moneyShort(totalBalance))),
                Expanded(child: _mini('Dépenses pubs', Fmt.moneyShort(totalSpent))),
                Expanded(child: _mini('Campagnes', '${data.posters.length}')),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SearchField(
            hint: 'Rechercher une entreprise, un secteur',
            onChanged: (String v) => setState(() => _query = v),
          ),
          const SizedBox(height: 12),
          ...companies.map(
            (CompanyProfile c) => CompanyTile(
              company: c,
              onTap: () => _openCompany(context, data, c),
              trailing: PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert_rounded, size: 18),
                onSelected: (String value) {
                  if (value == 'validate') {
                    data.validateCompany(c.id);
                    showSnack(context, '${c.name} validée', success: true);
                  } else {
                    data.toggleSuspendCompany(c.id);
                    showSnack(context, 'Statut de ${c.name} mis à jour', success: true);
                  }
                },
                itemBuilder: (BuildContext ctx) => const [
                  PopupMenuItem<String>(value: 'validate', child: Text('Valider l’entreprise', style: TextStyle(fontSize: 12.5))),
                  PopupMenuItem<String>(value: 'suspend', child: Text('Suspendre / Réactiver', style: TextStyle(fontSize: 12.5))),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _mini(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(value, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w900)),
        Text(label, style: TextStyle(color: alpha(Colors.white, 0.75), fontSize: 8.5, fontWeight: FontWeight.w600)),
      ],
    );
  }

  Future<void> _openCompany(BuildContext context, AppDataProvider data, CompanyProfile company) async {
    final List<Poster> posters = data.posters.where((Poster p) => p.companyId == company.id).toList();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (BuildContext ctx) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.75,
          builder: (BuildContext c, ScrollController controller) {
            return ListView(
              controller: controller,
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
              children: [
                const BottomSheetHandle(),
                CompanyTile(company: company),
                AppCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      _row(c, 'RCCM', company.rccm),
                      const Divider(height: 16),
                      _row(c, 'IFU', company.ifu),
                      const Divider(height: 16),
                      _row(c, 'Responsable', company.manager),
                      const Divider(height: 16),
                      _row(c, 'Téléphone', company.phone),
                      const Divider(height: 16),
                      _row(c, 'Email', company.email),
                      const Divider(height: 16),
                      _row(c, 'Solde publicitaire', Fmt.money(company.balance)),
                      const Divider(height: 16),
                      _row(c, 'Budget dépensé', Fmt.money(company.spent)),
                      const Divider(height: 16),
                      _row(c, 'Membres actifs', '${company.activeMembers}'),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Text('Affiches (${posters.length})', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                if (posters.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 14),
                    child: Text('Aucune affiche soumise.', style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                  )
                else
                  ...posters.map(
                    (Poster p) => AppCard(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  p.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                                ),
                                Text(
                                  '${Fmt.views(p.views)} vues • ${Fmt.moneyShort(p.spent)} / ${Fmt.moneyShort(p.budget)}',
                                  style: const TextStyle(fontSize: 10, color: AppColors.textSecondary, fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                          ),
                          StatusChip(
                            label: p.status.label,
                            color: p.status == PosterStatus.published ? AppColors.success : AppColors.warning,
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 44,
                        child: OutlinedButton(
                          onPressed: () {
                            data.toggleSuspendCompany(company.id);
                            Navigator.of(ctx).pop();
                          },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.danger,
                            side: BorderSide(color: alpha(AppColors.danger, 0.4)),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: const Text('Suspendre', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: SizedBox(
                        height: 44,
                        child: ElevatedButton(
                          onPressed: () {
                            data.validateCompany(company.id);
                            Navigator.of(ctx).pop();
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: const Text('Valider', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _row(BuildContext context, String label, String value) {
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
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
