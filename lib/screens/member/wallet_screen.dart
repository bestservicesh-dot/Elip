import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/ui_helpers.dart';
import '../../core/utils/formatters.dart';
import '../../models/user.dart';
import '../../models/wallet.dart';
import '../../providers/app_data_provider.dart';
import '../../widgets/app_card.dart';
import '../../widgets/buttons.dart';
import '../../widgets/gradient_header.dart';
import '../../widgets/tiles.dart';
import 'withdraw_screen.dart';

class WalletScreen extends StatelessWidget {
  const WalletScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppDataProvider data = context.watch<AppDataProvider>();
    final MemberProfile? member = data.currentMember;
    if (member == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: Column(
        children: [
          GradientHeader(
            title: context.tr('Retrait'),
            subtitle: 'Portefeuille EliP',
            onBack: () => Navigator.of(context).pop(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.tr('Solde disponible'),
                  style: TextStyle(color: alpha(Colors.white, 0.8), fontSize: 11.5, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  Fmt.money(member.balance),
                  style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w900, letterSpacing: -1),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _HeaderStat(label: context.tr('Gains du jour'), value: Fmt.moneyShort(member.todayEarnings)),
                    ),
                    Expanded(
                      child: _HeaderStat(label: context.tr('Gains du mois'), value: Fmt.moneyShort(member.monthEarnings)),
                    ),
                    Expanded(
                      child: _HeaderStat(label: context.tr('Total retiré'), value: Fmt.moneyShort(member.totalWithdrawn)),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              children: [
                AppCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Container(
                            height: 34,
                            width: 34,
                            decoration: BoxDecoration(
                              color: alpha(data.canWithdraw ? AppColors.success : AppColors.warning, 0.14),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              data.canWithdraw ? Icons.check_rounded : Icons.lock_clock_rounded,
                              size: 18,
                              color: data.canWithdraw ? AppColors.success : AppColors.warning,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  data.canWithdraw
                                      ? '${context.tr('Quota minimal')} ${Fmt.moneyShort(data.minWithdrawal)} atteint'
                                      : 'Objectif : ${Fmt.moneyShort(data.minWithdrawal)}',
                                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
                                ),
                                Text(
                                  data.canWithdraw
                                      ? 'Vous pouvez effectuer un retrait dès maintenant'
                                      : 'Encore ${Fmt.moneyShort(data.minWithdrawal - member.balance)} de gains à générer',
                                  style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary, fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: (member.balance / data.minWithdrawal).clamp(0.0, 1.0),
                          minHeight: 8,
                          backgroundColor: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                PrimaryButton(
                  label: context.tr('Retirer maintenant'),
                  icon: Icons.arrow_outward_rounded,
                  variant: ButtonVariant.orange,
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const WithdrawScreen()),
                  ),
                ),
                SectionHeader(
                  title: context.tr('Historique des retraits'),
                  actionLabel: context.tr('Voir tout'),
                ),
                if (data.myWithdrawals.isEmpty)
                  const EmptyState(
                    icon: Icons.account_balance_wallet_outlined,
                    title: 'Aucun retrait effectué',
                    subtitle: 'Vos demandes de retrait apparaîtront ici.',
                  )
                else
                  ...data.myWithdrawals.map((Withdrawal w) => WithdrawalTile(withdrawal: w)),
                SectionHeader(title: 'Mouvements du portefeuille'),
                if (data.myTransactions.isEmpty)
                  const EmptyState(
                    icon: Icons.receipt_long_rounded,
                    title: 'Aucun mouvement',
                    subtitle: 'Vos gains et retraits seront listés ici.',
                  )
                else
                  AppCard(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                    child: Column(
                      children: data.myTransactions
                          .map(
                            (WalletTransaction t) => Column(
                              children: [
                                TransactionTile(tx: t),
                                if (t != data.myTransactions.last)
                                  Divider(color: isDark ? AppColors.darkBorder : AppColors.lightBorder, height: 1),
                              ],
                            ),
                          )
                          .toList(),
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

class _HeaderStat extends StatelessWidget {
  const _HeaderStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w900),
        ),
        Text(
          label,
          style: TextStyle(color: alpha(Colors.white, 0.7), fontSize: 9, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}
