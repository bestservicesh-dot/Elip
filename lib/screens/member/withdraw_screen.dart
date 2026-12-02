import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/ui_helpers.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/ui.dart';
import '../../models/user.dart';
import '../../models/wallet.dart';
import '../../providers/app_data_provider.dart';
import '../../widgets/app_card.dart';
import '../../widgets/buttons.dart';
import '../../widgets/gradient_header.dart';
import '../../widgets/inputs.dart';
import '../../widgets/tiles.dart';
import '../common/receipt_screen.dart';

class WithdrawScreen extends StatefulWidget {
  const WithdrawScreen({super.key});

  @override
  State<WithdrawScreen> createState() => _WithdrawScreenState();
}

class _WithdrawScreenState extends State<WithdrawScreen> {
  final TextEditingController _account = TextEditingController();
  final TextEditingController _amount = TextEditingController();
  PaymentNetwork _network = PaymentNetwork.mtn;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    final MemberProfile? member = context.read<AppDataProvider>().currentMember;
    if (member != null) {
      _account.text = member.payoutAccount.isNotEmpty ? member.payoutAccount : member.phone;
      _network = member.payoutNetwork;
      final double suggested = member.balance >= context.read<AppDataProvider>().minWithdrawal
          ? context.read<AppDataProvider>().minWithdrawal
          : member.balance;
      _amount.text = suggested.round().toString();
    }
  }

  @override
  void dispose() {
    _account.dispose();
    _amount.dispose();
    super.dispose();
  }

  double get _amountValue => double.tryParse(_amount.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

  Future<void> _submit() async {
    final AppDataProvider data = context.read<AppDataProvider>();
    if (_amountValue < data.minWithdrawal) {
      showSnack(context, 'Le quota minimal de retrait est de ${Fmt.moneyShort(data.minWithdrawal)}', error: true);
      return;
    }
    if (_amountValue > (data.currentMember?.balance ?? 0)) {
      showSnack(context, 'Montant supérieur à votre solde', error: true);
      return;
    }
    setState(() => _loading = true);
    final String? error = await data.requestWithdrawal(
      network: _network,
      account: _account.text,
      amount: _amountValue,
    );
    if (!mounted) return;
    setState(() => _loading = false);
    if (error != null) {
      showSnack(context, error, error: true);
      return;
    }
    final String reference = 'ELiP-WDR-${DateTime.now().millisecondsSinceEpoch % 10000}';
    final bool? openReceipt = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 64,
              width: 64,
              decoration: BoxDecoration(color: alpha(AppColors.success, 0.14), shape: BoxShape.circle),
              child: const Icon(Icons.check_rounded, color: AppColors.success, size: 34),
            ),
            const SizedBox(height: 14),
            const Text('Demande enregistrée', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
            const SizedBox(height: 6),
            Text(
              '${Fmt.money(_amountValue)} via ${_network.label}.\nVous recevrez ${Fmt.money(_amountValue - data.withdrawalFee)} après validation (24 h ouvrées).',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, height: 1.45, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () => Navigator.of(ctx).pop(false),
                    child: const Text('Fermer', style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(ctx).pop(true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('Voir le reçu', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    if (!mounted) return;
    if (openReceipt == true) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ReceiptScreen(
            title: 'Reçu de retrait',
            reference: reference,
            rows: [
              ['Membre', data.currentMember?.fullName ?? '-'],
              ['Réseau', _network.label],
              ['Numéro', _account.text],
              ['Montant demandé', Fmt.money(_amountValue)],
              ['Frais de retrait', Fmt.money(data.withdrawalFee)],
              ['Statut', 'En attente de validation'],
            ],
            totalLabel: 'Net à recevoir',
            totalValue: Fmt.money(_amountValue - data.withdrawalFee),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppDataProvider data = context.watch<AppDataProvider>();
    final MemberProfile? member = data.currentMember;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final double balance = member?.balance ?? 0;
    final double fee = data.withdrawalFee;
    final double net = (_amountValue - fee) < 0 ? 0 : _amountValue - fee;

    return Scaffold(
      body: Column(
        children: [
          GradientHeader(
            title: 'Retrait de gains',
            onBack: () => Navigator.of(context).pop(),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              children: [
                AppCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr('Solde disponible'),
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        Fmt.money(balance),
                        style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900, color: AppColors.primary, letterSpacing: -1),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          const Icon(Icons.check_circle_rounded, size: 16, color: AppColors.success),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Quota minimal ${Fmt.moneyShort(data.minWithdrawal)} ${balance >= data.minWithdrawal ? 'atteint' : 'non atteint'}',
                              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: AppColors.success),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        balance >= data.minWithdrawal
                            ? 'Vous pouvez effectuer un retrait dès maintenant'
                            : 'Continuez à diffuser les affiches pour débloquer le retrait',
                        style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
                SectionHeader(title: context.tr('Choix du réseau')),
                NetworkPicker(
                  networks: data.settings.activeNetworks,
                  selected: _network,
                  onChanged: (PaymentNetwork n) => setState(() => _network = n),
                ),
                SectionHeader(title: context.tr('Coordonnées de retrait')),
                AppTextField(
                  label: 'Numéro de téléphone',
                  controller: _account,
                  icon: Icons.call_rounded,
                  keyboardType: TextInputType.phone,
                  hint: '+229 01 XX XX XX XX',
                ),
                const SizedBox(height: 12),
                AppTextField(
                  label: context.tr('Montant du retrait'),
                  controller: _amount,
                  icon: Icons.payments_outlined,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _quickAmount(context, 'Min', data.minWithdrawal),
                    const SizedBox(width: 8),
                    _quickAmount(context, 'Moitié', balance / 2),
                    const SizedBox(width: 8),
                    _quickAmount(context, 'Tout', balance),
                  ],
                ),
                const SizedBox(height: 12),
                InfoBanner(
                  message: 'Frais de retrait : ${Fmt.money(fee)} • Vous recevrez : ${Fmt.money(net)}',
                  color: AppColors.info,
                ),
                const SizedBox(height: 14),
                PrimaryButton(
                  label: context.tr('Retirer maintenant'),
                  variant: ButtonVariant.orange,
                  icon: Icons.arrow_outward_rounded,
                  loading: _loading,
                  onPressed: _submit,
                ),
                SectionHeader(
                  title: context.tr('Historique des retraits'),
                  actionLabel: context.tr('Voir tout'),
                ),
                if (data.myWithdrawals.isEmpty)
                  const EmptyState(
                    icon: Icons.receipt_long_rounded,
                    title: 'Aucun retrait',
                    subtitle: 'Votre premier retrait apparaîtra ici.',
                  )
                else
                  ...data.myWithdrawals.take(4).map((Withdrawal w) => WithdrawalTile(withdrawal: w)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _quickAmount(BuildContext context, String label, double value) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _amount.text = value.round().toString()),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkCard : const Color(0xFFF2F5FC),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
          ),
          child: Column(
            children: [
              Text(
                label,
                style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.textSecondary),
              ),
              Text(
                Fmt.group(value),
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: AppColors.primary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
