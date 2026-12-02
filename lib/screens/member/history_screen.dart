import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/proof.dart';
import '../../models/wallet.dart';
import '../../providers/app_data_provider.dart';
import '../../widgets/app_card.dart';
import '../../widgets/tiles.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 3, vsync: this);

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final AppDataProvider data = context.watch<AppDataProvider>();
    final List<WalletTransaction> gains = data.myTransactions
        .where((WalletTransaction t) => t.isCredit)
        .toList();
    final List<Withdrawal> withdrawals = data.myWithdrawals;
    final List<Proof> rejected = data.myProofs.where((Proof p) => p.status == ProofStatus.rejected).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('Historique')),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(52),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Container(
              height: 42,
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkCard : const Color(0xFFF2F5FC),
                borderRadius: BorderRadius.circular(14),
              ),
              child: TabBar(
                controller: _tabs,
                indicator: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(12),
                ),
                indicatorSize: TabBarIndicatorSize.tab,
                indicatorPadding: const EdgeInsets.all(4),
                dividerHeight: 0,
                labelColor: Colors.white,
                unselectedLabelColor: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                labelStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
                tabs: [
                  Tab(text: context.tr('Gains')),
                  Tab(text: context.tr('Retraits')),
                  Tab(text: context.tr('Rejets')),
                ],
              ),
            ),
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
            children: [
              AppCard(
                padding: const EdgeInsets.all(14),
                gradient: AppColors.brandGradient,
                child: Row(
                  children: [
                    const Icon(Icons.savings_rounded, color: Colors.white, size: 26),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            Fmt.money(data.currentMember?.monthEarnings ?? 0),
                            style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900),
                          ),
                          Text(
                            '${context.tr('Gains du mois')} • ${data.myProofs.where((Proof p) => p.isApproved).length} preuves validées',
                            style: const TextStyle(color: Colors.white70, fontSize: 10.5, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              if (gains.isEmpty)
                const EmptyState(
                  icon: Icons.savings_outlined,
                  title: 'Aucun gain enregistré',
                  subtitle: 'Vos gains apparaîtront ici après validation de vos preuves.',
                )
              else
                AppCard(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  child: Column(
                    children: gains
                        .map(
                          (WalletTransaction t) => Column(
                            children: [
                              TransactionTile(tx: t),
                              if (t != gains.last) const Divider(height: 1),
                            ],
                          ),
                        )
                        .toList(),
                  ),
                ),
            ],
          ),
          ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
            children: withdrawals.isEmpty
                ? const [
                    EmptyState(
                      icon: Icons.account_balance_wallet_outlined,
                      title: 'Aucun retrait',
                      subtitle: 'Vos demandes de retrait seront listées ici.',
                    )
                  ]
                : withdrawals.map((Withdrawal w) => WithdrawalTile(withdrawal: w)).toList(),
          ),
          ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
            children: rejected.isEmpty
                ? const [
                    EmptyState(
                      icon: Icons.check_circle_outline_rounded,
                      title: 'Aucun rejet',
                      subtitle: 'Toutes vos preuves ont été acceptées. Continuez ainsi !',
                    )
                  ]
                : rejected.map((Proof p) => ProofTile(proof: p)).toList(),
          ),
        ],
      ),
    );
  }
}
