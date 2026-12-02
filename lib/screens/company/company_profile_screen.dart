import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/ui_helpers.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/ui.dart';
import '../../models/user.dart';
import '../../providers/app_data_provider.dart';
import '../../providers/app_state_provider.dart';
import '../../widgets/app_card.dart';
import '../../widgets/avatars.dart';
import '../../widgets/buttons.dart';
import '../common/legal_screen.dart';
import '../common/support_screen.dart';
import 'invoices_screen.dart';
import 'recharge_screen.dart';
import 'team_screen.dart';

class CompanyProfileScreen extends StatelessWidget {
  const CompanyProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppDataProvider data = context.watch<AppDataProvider>();
    final AppStateProvider state = context.watch<AppStateProvider>();
    final CompanyProfile? company = data.currentCompany;
    if (company == null) return const Center(child: CircularProgressIndicator());

    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: AppColors.brandGradient,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(26)),
            ),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 22),
                child: Column(
                  children: [
                    CompanyAvatar(company: company, size: 64),
                    const SizedBox(height: 10),
                    Text(
                      company.name,
                      style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900),
                    ),
                    Text(
                      '${company.sector} • ${company.city}',
                      style: TextStyle(color: alpha(Colors.white, 0.8), fontSize: 11, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 6),
                    StatusChip(
                      label: company.status.label,
                      color: company.status == CompanyStatus.active ? AppColors.success : AppColors.warning,
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: alpha(Colors.white, 0.14),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          Expanded(child: _stat('Solde', Fmt.moneyShort(company.balance))),
                          Expanded(child: _stat('Dépensé', Fmt.moneyShort(company.spent))),
                          Expanded(child: _stat('Vues', Fmt.views(company.totalViews))),
                          Expanded(child: _stat('Membres', '${company.activeMembers}')),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionHeader(title: 'Informations légales', padding: const EdgeInsets.only(bottom: 8)),
                AppCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      _row(context, 'RCCM', company.rccm),
                      const Divider(height: 16),
                      _row(context, 'IFU', company.ifu),
                      const Divider(height: 16),
                      _row(context, 'Responsable', company.manager),
                      const Divider(height: 16),
                      _row(context, 'Téléphone', company.phone),
                      const Divider(height: 16),
                      _row(context, 'Email', company.email),
                      const Divider(height: 16),
                      _row(context, 'Client depuis', Fmt.date(company.joinedAt)),
                    ],
                  ),
                ),
                SectionHeader(title: 'Facturation'),
                AppCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      _row(context, 'Tarif par vue', '${Fmt.decimal(data.settings.companyRate)} FCFA'),
                      const Divider(height: 16),
                      _row(context, 'Recharge minimum', Fmt.money(data.settings.minRecharge)),
                      const Divider(height: 16),
                      _row(context, 'Alerte solde faible', 'Sous ${Fmt.moneyShort(1000)}'),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                PrimaryButton(
                  label: context.tr('Recharger le compte'),
                  icon: Icons.add_card_rounded,
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const RechargeScreen()),
                  ),
                ),
                SectionHeader(title: 'Facturation & équipe'),
                AppCard(
                  padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 6),
                  child: Column(
                    children: <Widget>[
                      ListTile(
                        dense: true,
                        leading: const Icon(Icons.groups_rounded, color: AppColors.primary),
                        title: const Text('Équipe & utilisateurs', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                        subtitle: Text(
                          '${data.currentCompanyUsers.length} utilisateur(s) · facturation par utilisateur',
                          style: const TextStyle(fontSize: 10),
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded, size: 18),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(builder: (_) => const TeamScreen()),
                        ),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        dense: true,
                        leading: const Icon(Icons.receipt_long_rounded, color: AppColors.primary),
                        title: const Text('Factures & relevés PDF', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                        subtitle: Text(
                          'Facturé ce mois : ${Fmt.money(data.billedThisPeriod)}',
                          style: const TextStyle(fontSize: 10),
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded, size: 18),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(builder: (_) => const InvoicesScreen()),
                        ),
                      ),
                    ],
                  ),
                ),
                SectionHeader(title: 'Préférences'),
                AppCard(
                  padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 6),
                  child: Column(
                    children: [
                      ListTile(
                        dense: true,
                        leading: const Icon(Icons.translate_rounded, color: AppColors.primary),
                        title: const Text('Langue', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _langChip(state, 'FR', 'fr'),
                            const SizedBox(width: 6),
                            _langChip(state, 'EN', 'en'),
                          ],
                        ),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        dense: true,
                        leading: const Icon(Icons.dark_mode_outlined, color: AppColors.primary),
                        title: Text(context.tr('Thème sombre'), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                        trailing: Switch(value: state.isDark, onChanged: (_) => state.toggleTheme()),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        dense: true,
                        leading: const Icon(Icons.help_outline_rounded, color: AppColors.primary),
                        title: const Text('Support EliP', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                        trailing: const Icon(Icons.chevron_right_rounded, size: 18),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(builder: (_) => const SupportScreen()),
                        ),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        dense: true,
                        leading: const Icon(Icons.gavel_rounded, color: AppColors.primary),
                        title: const Text('Conditions & confidentialité', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                        trailing: const Icon(Icons.chevron_right_rounded, size: 18),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(builder: (_) => const LegalScreen()),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                PrimaryButton(
                  label: context.tr('Déconnexion'),
                  icon: Icons.logout_rounded,
                  variant: ButtonVariant.ghost,
                  onPressed: () async {
                    final bool ok = await showConfirmDialog(
                      context,
                      title: context.tr('Déconnexion'),
                      message: 'Voulez-vous vraiment vous déconnecter ?',
                      confirmLabel: 'Se déconnecter',
                      danger: true,
                    );
                    if (ok) await data.logout();
                  },
                ),
                const SizedBox(height: 14),
                Center(
                  child: Text(
                    'EliP Entreprise v1.0.0',
                    style: TextStyle(fontSize: 9.5, color: alpha(AppColors.textSecondary, 0.8)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _langChip(AppStateProvider state, String label, String code) {
    final bool selected = state.languageCode == code;
    return GestureDetector(
      onTap: () => state.setLocale(code),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : alpha(AppColors.textSecondary, 0.12),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w800,
            color: selected ? Colors.white : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _stat(String label, String value) {
    return Column(
      children: [
        Text(value, style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w900)),
        Text(label, style: TextStyle(color: alpha(Colors.white, 0.72), fontSize: 8.5, fontWeight: FontWeight.w600)),
      ],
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
