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
import '../common/receipt_screen.dart';
import '../common/support_screen.dart';

class RechargeScreen extends StatefulWidget {
  const RechargeScreen({super.key});

  @override
  State<RechargeScreen> createState() => _RechargeScreenState();
}

class _RechargeScreenState extends State<RechargeScreen> {
  final TextEditingController _amount = TextEditingController(text: '25000');
  PaymentNetwork _network = PaymentNetwork.mtn;
  bool _loading = false;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  double get _value => double.tryParse(_amount.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

  Future<void> _submit() async {
    final AppDataProvider data = context.read<AppDataProvider>();
    if (_value < data.settings.minRecharge) {
      showSnack(context, 'Recharge minimale : ${Fmt.moneyShort(data.settings.minRecharge)}', error: true);
      return;
    }
    setState(() => _loading = true);
    final String? error = await data.rechargeCompany(amount: _value, network: _network);
    if (!mounted) return;
    setState(() => _loading = false);
    if (error != null) {
      showSnack(context, error, error: true);
      return;
    }
    final String reference = 'ELiP-RCH-${DateTime.now().millisecondsSinceEpoch % 10000}';
    final bool? receipt = await showDialog<bool>(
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
            const Text('Recharge confirmée', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
            const SizedBox(height: 6),
            Text(
              '${Fmt.money(_value)} ajoutés à votre solde publicitaire via ${_network.label}.',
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
                    child: const Text('Reçu PDF', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    if (!mounted) return;
    if (receipt == true) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ReceiptScreen(
            title: 'Reçu de recharge',
            reference: reference,
            rows: [
              ['Entreprise', data.currentCompany?.name ?? '-'],
              ['Réseau de paiement', _network.label],
              ['Montant rechargé', Fmt.money(_value)],
              ['Frais de transaction', '0 FCFA'],
              ['Nouveau solde', Fmt.money(data.currentCompany?.balance ?? 0)],
            ],
            totalLabel: 'Total payé',
            totalValue: Fmt.money(_value),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppDataProvider data = context.watch<AppDataProvider>();
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final CompanyProfile? company = data.currentCompany;
    final double estimatedViews = _value / data.settings.companyRate;

    return Scaffold(
      body: Column(
        children: [
          GradientHeader(
            title: context.tr('Recharger le compte'),
            subtitle: 'Solde publicitaire',
            onBack: () => Navigator.of(context).pop(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  Fmt.money(company?.balance ?? 0),
                  style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w900, letterSpacing: -1),
                ),
                Text(
                  'Disponible pour vos campagnes • Minimum ${Fmt.moneyShort(data.settings.minRecharge)}',
                  style: TextStyle(color: alpha(Colors.white, 0.8), fontSize: 10.5, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              children: [
                AppTextField(
                  label: 'Montant de la recharge (FCFA)',
                  controller: _amount,
                  icon: Icons.payments_outlined,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [5000.0, 10000.0, 25000.0, 50000.0, 100000.0].map((double v) {
                    return GestureDetector(
                      onTap: () => setState(() => _amount.text = v.round().toString()),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: isDark ? AppColors.darkCard : const Color(0xFFF2F5FC),
                          borderRadius: BorderRadius.circular(30),
                          border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
                        ),
                        child: Text(
                          Fmt.group(v),
                          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: AppColors.primary),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                SectionHeader(title: context.tr('Méthodes de paiement actives')),
                NetworkPicker(
                  networks: data.settings.activeNetworks,
                  selected: _network,
                  onChanged: (PaymentNetwork n) => setState(() => _network = n),
                ),
                const SizedBox(height: 14),
                AppCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          const Text('Montant', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
                          const Spacer(),
                          Text(Fmt.money(_value), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                        ],
                      ),
                      const Divider(height: 16),
                      Row(
                        children: [
                          const Text('Frais', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
                          const Spacer(),
                          Text(_value >= data.settings.minRecharge ? 'Offerts' : '—', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.success)),
                        ],
                      ),
                      const Divider(height: 16),
                      Row(
                        children: [
                          const Text('Vues estimées', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
                          const Spacer(),
                          Text('≈ ${Fmt.views(estimatedViews)} vues', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: AppColors.primary)),
                        ],
                      ),
                      const Divider(height: 16),
                      Row(
                        children: [
                          const Text('Total à payer', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w900)),
                          const Spacer(),
                          Text(Fmt.money(_value), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.orange)),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                PrimaryButton(
                  label: context.tr('Recharger'),
                  icon: Icons.add_card_rounded,
                  variant: ButtonVariant.orange,
                  loading: _loading,
                  onPressed: _submit,
                ),
                const SizedBox(height: 12),
                InfoBanner(
                  message: 'Paiement sécurisé. Une facture PDF est générée automatiquement pour chaque recharge.',
                  color: AppColors.info,
                ),
                const SizedBox(height: 10),
                Center(
                  child: TextButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => const SupportScreen()),
                    ),
                    icon: const Icon(Icons.help_outline_rounded, size: 16),
                    label: const Text(
                      'Besoin d’aide pour le paiement ?',
                      style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
