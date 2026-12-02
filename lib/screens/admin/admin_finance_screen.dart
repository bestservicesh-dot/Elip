import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/ui_helpers.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/ui.dart';
import '../../models/wallet.dart';
import '../../providers/app_data_provider.dart';
import '../../widgets/app_card.dart';
import '../../widgets/buttons.dart';
import '../../widgets/gradient_header.dart';
import '../../widgets/inputs.dart';
import '../../widgets/tiles.dart';

class AdminFinanceScreen extends StatefulWidget {
  const AdminFinanceScreen({super.key});

  @override
  State<AdminFinanceScreen> createState() => _AdminFinanceScreenState();
}

class _AdminFinanceScreenState extends State<AdminFinanceScreen> {
  late final TextEditingController _companyRate;
  late final TextEditingController _memberRate;
  late final TextEditingController _commission;
  late final TextEditingController _referral;
  late final TextEditingController _minWithdrawal;
  late final TextEditingController _withdrawalFee;
  late final TextEditingController _minRecharge;
  late final TextEditingController _physicalRate;
  late final TextEditingController _loyaltyBonus;

  @override
  void initState() {
    super.initState();
    final AppDataProvider data = context.read<AppDataProvider>();
    _companyRate = TextEditingController(text: Fmt.decimal(data.settings.companyRate));
    _memberRate = TextEditingController(text: Fmt.decimal(data.settings.memberRate));
    _commission = TextEditingController(text: '${(data.settings.commissionRate * 100).round()}');
    _referral = TextEditingController(text: '${(data.settings.referralRate * 100).round()}');
    _minWithdrawal = TextEditingController(text: data.settings.minWithdrawal.round().toString());
    _withdrawalFee = TextEditingController(text: data.settings.withdrawalFee.round().toString());
    _minRecharge = TextEditingController(text: data.settings.minRecharge.round().toString());
    _physicalRate = TextEditingController(text: data.settings.physicalDailyRate.round().toString());
    _loyaltyBonus = TextEditingController(text: data.settings.loyaltyBonus.round().toString());
  }

  @override
  void dispose() {
    for (final TextEditingController c in [
      _companyRate,
      _memberRate,
      _commission,
      _referral,
      _minWithdrawal,
      _withdrawalFee,
      _minRecharge,
      _physicalRate,
      _loyaltyBonus,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  double _parse(TextEditingController c) =>
      double.tryParse(c.text.replaceAll(',', '.').replaceAll(RegExp(r'[^0-9.]'), '')) ?? 0;

  void _save() {
    final AppDataProvider data = context.read<AppDataProvider>();
    data.settings.companyRate = _parse(_companyRate);
    data.settings.memberRate = _parse(_memberRate);
    data.settings.commissionRate = (_parse(_commission) / 100).clamp(0.0, 1.0);
    data.settings.referralRate = (_parse(_referral) / 100).clamp(0.0, 1.0);
    data.settings.minWithdrawal = _parse(_minWithdrawal);
    data.settings.withdrawalFee = _parse(_withdrawalFee);
    data.settings.minRecharge = _parse(_minRecharge);
    data.settings.physicalDailyRate = _parse(_physicalRate);
    data.settings.loyaltyBonus = _parse(_loyaltyBonus);
    data.saveSettings();
    showSnack(context, 'Paramètres financiers enregistrés', success: true);
  }

  @override
  Widget build(BuildContext context) {
    final AppDataProvider data = context.watch<AppDataProvider>();
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final List<Withdrawal> pending = data.pendingWithdrawals;
    final List<Withdrawal> paid =
        data.withdrawals.where((Withdrawal w) => w.status != WithdrawalStatus.pending).toList();

    return Scaffold(
      body: Column(
        children: [
          GradientHeader(
            title: 'Gestion financière',
            subtitle: 'Tarifs, quotas et paiements',
            onBack: () => Navigator.of(context).pop(),
            child: Row(
              children: [
                Expanded(child: _mini('Revenus', Fmt.moneyShort(data.totalCompanyRevenue))),
                Expanded(child: _mini('Commission', Fmt.moneyShort(data.totalCommission))),
                Expanded(child: _mini('À payer', Fmt.moneyShort(data.totalToPay))),
                Expanded(child: _mini('Payé', Fmt.moneyShort(data.totalPaid))),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              children: [
                SectionHeader(title: 'Tarification des vues'),
                AppCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      AppTextField(
                        label: 'Tarif entreprise (FCFA / vue)',
                        controller: _companyRate,
                        icon: Icons.business_rounded,
                        keyboardType: TextInputType.number,
                      ),
                      const SizedBox(height: 12),
                      AppTextField(
                        label: 'Tarif membre (FCFA / vue)',
                        controller: _memberRate,
                        icon: Icons.person_rounded,
                        keyboardType: TextInputType.number,
                      ),
                      const SizedBox(height: 12),
                      AppTextField(
                        label: 'Taux de parrainage (%)',
                        controller: _referral,
                        icon: Icons.people_alt_rounded,
                        keyboardType: TextInputType.number,
                      ),
                      const SizedBox(height: 12),
                      AppTextField(
                        label: 'Commission éditeur (%)',
                        controller: _commission,
                        icon: Icons.percent_rounded,
                        keyboardType: TextInputType.number,
                      ),
                      const SizedBox(height: 10),
                      InfoBanner(
                        message: 'Marge actuelle : ${Fmt.decimal(data.settings.marginPerView)} FCFA / vue soit ${Fmt.decimal((data.settings.marginPerView / (data.settings.companyRate == 0 ? 1 : data.settings.companyRate)) * 100)} % du tarif entreprise.',
                        color: AppColors.info,
                      ),
                    ],
                  ),
                ),
                SectionHeader(title: 'Retraits & recharges'),
                AppCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      AppTextField(
                        label: 'Quota minimal de retrait (FCFA)',
                        controller: _minWithdrawal,
                        icon: Icons.lock_outline_rounded,
                        keyboardType: TextInputType.number,
                      ),
                      const SizedBox(height: 12),
                      AppTextField(
                        label: 'Frais de retrait (FCFA)',
                        controller: _withdrawalFee,
                        icon: Icons.receipt_rounded,
                        keyboardType: TextInputType.number,
                      ),
                      const SizedBox(height: 12),
                      AppTextField(
                        label: 'Recharge minimale entreprise (FCFA)',
                        controller: _minRecharge,
                        icon: Icons.add_card_rounded,
                        keyboardType: TextInputType.number,
                      ),
                    ],
                  ),
                ),
                SectionHeader(title: 'Affiches physiques'),
                AppCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      AppTextField(
                        label: 'Rémunération journalière (FCFA)',
                        controller: _physicalRate,
                        icon: Icons.local_print_shop_rounded,
                        keyboardType: TextInputType.number,
                      ),
                      const SizedBox(height: 12),
                      AppTextField(
                        label: 'Bonus fidélité 30 jours (FCFA)',
                        controller: _loyaltyBonus,
                        icon: Icons.emoji_events_rounded,
                        keyboardType: TextInputType.number,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                PrimaryButton(label: 'Enregistrer les paramètres', icon: Icons.save_rounded, onPressed: _save),
                SectionHeader(title: '${context.tr('Demandes de retrait')} (${pending.length})'),
                if (pending.isEmpty)
                  const EmptyState(
                    icon: Icons.account_balance_wallet_outlined,
                    title: 'Aucune demande en attente',
                    subtitle: 'Les demandes de retrait des membres apparaîtront ici.',
                  )
                else
                  ...pending.map(
                    (Withdrawal w) => WithdrawalTile(
                      withdrawal: w,
                      actions: Row(
                        children: [
                          Expanded(
                            child: SizedBox(
                              height: 36,
                              child: ElevatedButton(
                                onPressed: () async {
                                  final bool ok = await showConfirmDialog(
                                    context,
                                    title: 'Confirmer le paiement',
                                    message: 'Payer ${Fmt.money(w.netAmount)} à ${w.memberName} via ${w.network.label} ?',
                                    confirmLabel: 'Payer',
                                  );
                                  if (ok) {
                                    data.approveWithdrawal(w.id);
                                    showSnack(context, 'Retrait payé', success: true);
                                  }
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.success,
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                ),
                                child: Text(
                                  'Valider • ${Fmt.moneyShort(w.netAmount)}',
                                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: SizedBox(
                              height: 36,
                              child: OutlinedButton(
                                onPressed: () async {
                                  final String? motif = await showTextInputSheet(
                                    context,
                                    title: 'Motif du rejet',
                                    hint: 'Numéro invalide…',
                                    confirmLabel: 'Rejeter',
                                  );
                                  if (motif != null) {
                                    data.rejectWithdrawal(w.id, note: motif.isEmpty ? 'Non conforme' : motif);
                                  }
                                },
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.danger,
                                  side: BorderSide(color: alpha(AppColors.danger, 0.4)),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                ),
                                child: const Text('Rejeter', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                SectionHeader(title: 'Historique des paiements'),
                if (paid.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Text('Aucun paiement enregistré.', style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                  )
                else
                  ...paid.map((Withdrawal w) => WithdrawalTile(withdrawal: w)),
                const SizedBox(height: 12),
                InfoBanner(
                  message: isDark
                      ? 'Les modifications de tarifs s’appliquent immédiatement aux nouvelles preuves validées.'
                      : 'Les modifications de tarifs s’appliquent immédiatement aux nouvelles preuves validées. Pensez à informer les membres via la bannière d’annonce.',
                  color: AppColors.warning,
                  icon: Icons.info_rounded,
                ),
              ],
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
        Text(value, style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w900)),
        Text(label, style: TextStyle(color: alpha(Colors.white, 0.72), fontSize: 8.5, fontWeight: FontWeight.w600)),
      ],
    );
  }
}
