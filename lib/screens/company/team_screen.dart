import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/ui_helpers.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/ui.dart';
import '../../models/company_user.dart';
import '../../models/invoice.dart';
import '../../models/user.dart';
import '../../providers/app_data_provider.dart';
import '../../widgets/app_card.dart';
import '../../widgets/buttons.dart';
import '../../widgets/inputs.dart';
import 'invoices_screen.dart';

/// Gestion des utilisateurs du compte entreprise.
///
/// Chaque collaborateur dispose d'un rôle (administrateur, finance,
/// communication, lecture seule). Les campagnes qu'il crée sont facturées à son
/// nom : cet écran donne accès à ses factures individuelles.
class TeamScreen extends StatelessWidget {
  const TeamScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppDataProvider data = context.watch<AppDataProvider>();
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final CompanyProfile? company = data.currentCompany;
    final List<CompanyUser> users = data.currentCompanyUsers;
    final List<CompanyInvoice> invoices = data.companyInvoices;
    final double billed = invoices.fold<double>(0, (double s, CompanyInvoice i) => s + i.total);

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('Équipe & utilisateurs')),
        actions: <Widget>[
          IconButton(
            tooltip: 'Factures',
            icon: const Icon(Icons.receipt_long_rounded),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const InvoicesScreen()),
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
                  company?.name ?? 'Entreprise',
                  style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 2),
                Text(
                  'Facturation multi-utilisateurs',
                  style: TextStyle(
                    color: alpha(Colors.white, 0.82),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: <Widget>[
                    Expanded(child: _kpi('Utilisateurs', '${users.length}')),
                    Expanded(
                      child: _kpi('Actifs', '${users.where((CompanyUser u) => u.active).length}'),
                    ),
                    Expanded(child: _kpi('Facturé ce mois', Fmt.moneyShort(billed))),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: PrimaryButton(
                  label: 'Ajouter un utilisateur',
                  icon: Icons.person_add_alt_1_rounded,
                  height: 46,
                  fontSize: 12,
                  onPressed: () => _showUserSheet(context, data),
                ),
              ),
            ],
          ),
          SectionHeader(title: 'Collaborateurs'),
          ...users.map((CompanyUser user) => _userCard(context, data, user, isDark)),
          const SizedBox(height: 8),
          InfoBanner(
            icon: Icons.info_outline_rounded,
            message:
                'Chaque campagne est rattachée à l’utilisateur qui l’a créée. Les factures PDF sont éditées par utilisateur puis consolidées dans un relevé multi-pages.',
            color: AppColors.primary,
          ),
        ],
      ),
    );
  }

  Widget _userCard(BuildContext context, AppDataProvider data, CompanyUser user, bool isDark) {
    final List<CompanyInvoice> myInvoices = data
        .companyInvoices
        .where((CompanyInvoice i) => i.userId == user.id)
        .toList();
    final double total = myInvoices.fold<double>(0, (double s, CompanyInvoice i) => s + i.total);
    final int campaigns = data.campaignsForUser(user.id).length;

    return AppCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                height: 42,
                width: 42,
                decoration: BoxDecoration(
                  color: user.active
                      ? alpha(AppColors.primary, 0.12)
                      : alpha(AppColors.textSecondary, 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Text(
                  user.displayInitials,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    color: user.active ? AppColors.primary : AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Flexible(
                          child: Text(
                            user.fullName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                            ),
                          ),
                        ),
                        if (data.currentCompanyUser?.id == user.id) ...<Widget>[
                          const SizedBox(width: 6),
                          const StatusChip(label: 'Session', color: AppColors.success),
                        ],
                      ],
                    ),
                    Text(
                      user.email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              StatusChip(
                label: user.role.shortLabel,
                color: user.role == CompanyUserRole.owner
                    ? AppColors.orange
                    : (user.active ? AppColors.primary : AppColors.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              Expanded(
                child: _metric('Campagnes', '$campaigns', isDark),
              ),
              Expanded(
                child: _metric('Facturé (mois)', Fmt.moneyShort(total), isDark),
              ),
              Expanded(
                child: _metric('Statut', user.active ? 'Actif' : 'Désactivé', isDark),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: <Widget>[
              Expanded(
                child: TextButton.icon(
                  onPressed: () async {
                    final String? error = data.toggleCompanyUser(user.id);
                    if (error != null && context.mounted) {
                      showSnack(context, error, error: true);
                    }
                  },
                  icon: Icon(
                    user.active ? Icons.pause_circle_outline_rounded : Icons.play_circle_outline_rounded,
                    size: 16,
                  ),
                  label: Text(
                    user.active ? 'Désactiver' : 'Réactiver',
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
                  ),
                  style: TextButton.styleFrom(foregroundColor: AppColors.orange),
                ),
              ),
              Expanded(
                child: TextButton.icon(
                  onPressed: () => _showUserSheet(context, data, user: user),
                  icon: const Icon(Icons.edit_rounded, size: 16),
                  label: const Text('Modifier', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
                  style: TextButton.styleFrom(foregroundColor: AppColors.primary),
                ),
              ),
              Expanded(
                child: TextButton.icon(
                  onPressed: user.active ? () => data.switchCompanyUser(user.id) : null,
                  icon: const Icon(Icons.login_rounded, size: 16),
                  label: const Text('Session', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
                  style: TextButton.styleFrom(foregroundColor: AppColors.success),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _metric(String label, String value, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          value,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w900,
            color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 9,
            fontWeight: FontWeight.w600,
            color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _kpi(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          value,
          style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w900),
        ),
        Text(
          label,
          style: TextStyle(color: alpha(Colors.white, 0.75), fontSize: 9, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }

  Future<void> _showUserSheet(
    BuildContext context,
    AppDataProvider data, {
    CompanyUser? user,
  }) async {
    final TextEditingController name = TextEditingController(text: user?.fullName ?? '');
    final TextEditingController email = TextEditingController(text: user?.email ?? '');
    final TextEditingController phone = TextEditingController(text: user?.phone ?? '');
    CompanyUserRole role = user?.role ?? CompanyUserRole.communication;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (BuildContext ctx) {
        return StatefulBuilder(
          builder: (BuildContext ctx, StateSetter setSheet) {
            return Padding(
              padding: EdgeInsets.only(
                left: 18,
                right: 18,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
                top: 4,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      user == null ? 'Ajouter un utilisateur' : 'Modifier l’utilisateur',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 12),
                    AppTextField(
                      label: 'Nom complet',
                      controller: name,
                      icon: Icons.person_outline_rounded,
                      hint: 'Prénom et nom',
                    ),
                    const SizedBox(height: 10),
                    AppTextField(
                      label: 'E-mail',
                      controller: email,
                      icon: Icons.alternate_email_rounded,
                      keyboardType: TextInputType.emailAddress,
                      hint: 'prenom@entreprise.bj',
                    ),
                    const SizedBox(height: 10),
                    AppTextField(
                      label: 'Téléphone',
                      controller: phone,
                      icon: Icons.phone_iphone_rounded,
                      keyboardType: TextInputType.phone,
                      inputFormatters: <TextInputFormatter>[FilteringTextInputFormatter.allow(RegExp(r'[0-9 +]'))],
                      hint: '+229 …',
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Rôle',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: Theme.of(ctx).brightness == Brightness.dark
                            ? AppColors.textSecondaryDark
                            : AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    ...CompanyUserRole.values.map(
                      (CompanyUserRole r) => RadioListTile<CompanyUserRole>(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        value: r,
                        groupValue: role,
                        onChanged: (CompanyUserRole? value) =>
                            setSheet(() => role = value ?? role),
                        title: Text(
                          r.label,
                          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
                        ),
                        subtitle: Text(r.description, style: const TextStyle(fontSize: 10)),
                      ),
                    ),
                    const SizedBox(height: 10),
                    PrimaryButton(
                      label: user == null ? 'Ajouter' : 'Enregistrer',
                      icon: Icons.check_rounded,
                      onPressed: () async {
                        final String? error = user == null
                            ? data.addCompanyUser(
                                fullName: name.text,
                                email: email.text,
                                phone: phone.text,
                                role: role,
                              )
                            : data.updateCompanyUser(
                                user.id,
                                fullName: name.text,
                                email: email.text,
                                phone: phone.text,
                                role: role,
                              );
                        if (!ctx.mounted) return;
                        Navigator.of(ctx).pop();
                        if (!context.mounted) return;
                        if (error != null) {
                          showSnack(context, error, error: true);
                        } else {
                          showSnack(
                            context,
                            user == null ? 'Utilisateur ajouté' : 'Utilisateur mis à jour',
                            success: true,
                          );
                        }
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
