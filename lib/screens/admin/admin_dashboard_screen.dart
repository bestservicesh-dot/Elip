import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/ui_helpers.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/ui.dart';
import '../../models/poster.dart';
import '../../models/proof.dart';
import '../../models/wallet.dart';
import '../../providers/app_data_provider.dart';
import '../../widgets/activity_chart.dart';
import '../../widgets/app_card.dart';
import '../../widgets/stat_card.dart';
import '../../widgets/tiles.dart';
import '../member/notifications_bell.dart';
import 'admin_finance_screen.dart';
import 'poster_publish_screen.dart';

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key, required this.onTabChange});

  final ValueChanged<int> onTabChange;

  @override
  Widget build(BuildContext context) {
    final AppDataProvider data = context.watch<AppDataProvider>();
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final List<Poster> pendingPosters = data.pendingPosters;
    final List<Proof> pendingProofs = data.pendingProofs;
    final List<Withdrawal> pendingWithdrawals = data.pendingWithdrawals;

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
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 20),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Image.asset('assets/images/logo.png', height: 30),
                        const Spacer(),
                        NotificationsBell(unread: data.unreadNotifications),
                        const SizedBox(width: 8),
                        Container(
                          height: 36,
                          width: 36,
                          decoration: BoxDecoration(
                            color: alpha(Colors.white, 0.18),
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: const Icon(Icons.shield_rounded, color: Colors.white, size: 18),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    const Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Dashboard Admin / Éditeur',
                                style: TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w900, letterSpacing: -0.4),
                              ),
                              Text(
                                'Vue d’ensemble de la plateforme EliP',
                                style: TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Row(
              children: [
                Expanded(
                  child: StatCard(
                    icon: Icons.people_rounded,
                    label: context.tr('Total membres'),
                    value: Fmt.views(data.totalMembers),
                    delta: '+2 ce mois',
                    onTap: () => onTabChange(2),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: StatCard(
                    icon: Icons.business_rounded,
                    label: context.tr('Total entreprises'),
                    value: Fmt.views(data.totalCompanies),
                    delta: '+1 cette semaine',
                    color: AppColors.orange,
                    onTap: () => onTabChange(3),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
            child: Row(
              children: [
                Expanded(
                  child: StatCard(
                    icon: Icons.visibility_rounded,
                    label: context.tr('Vues du jour'),
                    value: Fmt.views(data.totalViewsToday),
                    delta: '+12% vs hier',
                    color: const Color(0xFF0F766E),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: StatCard(
                    icon: Icons.savings_rounded,
                    label: context.tr('Revenus'),
                    value: Fmt.moneyShort(data.totalCommission),
                    delta: '+8,5% ce mois',
                    color: const Color(0xFF7C3AED),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => const AdminFinanceScreen()),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: AppCard(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Activité des 7 derniers jours',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                          ),
                        ),
                      ),
                      const StatusChip(label: 'LIVE', color: AppColors.success),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ActivityChart(
                    values: const [18000, 24000, 21500, 31000, 28500, 38000, 45200],
                    labels: const ['Lun', 'Mar', 'Mer', 'Jeu', 'Ven', 'Sam', 'Dim'],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      _legend(AppColors.orange, 'Vues'),
                      const SizedBox(width: 12),
                      _legend(AppColors.primary, 'Revenus'),
                      const Spacer(),
                      Text(
                        'Total : ${Fmt.views(data.totalViewsToday)} vues',
                        style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: AppCard(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.account_balance_wallet_rounded, size: 18, color: AppColors.primary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Finances de la plateforme',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(builder: (_) => const AdminFinanceScreen()),
                        ),
                        child: Text(context.tr('Gérer'), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ProgressRow(
                    label: 'Revenus encaissés',
                    value: Fmt.moneyShort(data.totalCompanyRevenue),
                    ratio: data.totalCompanyRevenue / (data.totalCompanyRevenue + 1),
                    color: AppColors.primary,
                  ),
                  ProgressRow(
                    label: 'Commission éditeur (${(data.settings.commissionRate * 100).round()} %)',
                    value: Fmt.moneyShort(data.totalCommission),
                    ratio: 0.5,
                    color: AppColors.orange,
                  ),
                  ProgressRow(
                    label: context.tr('Total à payer'),
                    value: Fmt.moneyShort(data.totalToPay),
                    ratio: 0.7,
                    color: AppColors.warning,
                  ),
                  ProgressRow(
                    label: context.tr('Total payé'),
                    value: Fmt.moneyShort(data.totalPaid),
                    ratio: 0.9,
                    color: AppColors.success,
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            child: SectionHeader(
              title: '${context.tr('À valider')} (${data.pendingValidationsCount})',
              actionLabel: context.tr('Voir tout'),
              onAction: () => onTabChange(1),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                StatusChip(label: '${context.tr('Affiches')} (${pendingPosters.length})', color: AppColors.orange),
                const SizedBox(width: 6),
                StatusChip(label: '${context.tr('Preuves')} (${pendingProofs.length})', color: AppColors.primary, filled: false),
                const SizedBox(width: 6),
                StatusChip(label: '${context.tr('Retraits')} (${pendingWithdrawals.length})', color: AppColors.warning, filled: false),
              ],
            ),
          ),
          const SizedBox(height: 10),
          ...pendingPosters.take(2).map(
                (Poster p) => Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: AppCard(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.image_rounded, color: AppColors.orange, size: 20),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Affiche — ${p.title}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
                                  ),
                                  Text(
                                    'Soumise par : ${p.advertiser} • ${p.type.shortLabel}',
                                    style: const TextStyle(fontSize: 10, color: AppColors.textSecondary, fontWeight: FontWeight.w600),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        _actions(
                          context,
                          onValidate: () {
                            data.approvePoster(p.id);
                            showSnack(context, 'Affiche validée', success: true);
                          },
                          onRefuse: () async {
                            final String? motif = await showTextInputSheet(
                              context,
                              title: 'Motif du refus',
                              hint: 'Visuel non conforme…',
                              confirmLabel: 'Refuser',
                            );
                            if (motif != null) {
                              data.refusePoster(p.id, reason: motif.isEmpty ? 'Non conforme' : motif);
                            }
                          },
                          onPublish: () {
                            data.publishPoster(p.id);
                            showSnack(context, 'Affiche publiée — notifications envoyées', success: true);
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ...pendingProofs.take(1).map(
                (Proof p) => Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: AppCard(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      children: [
                        ProofTile(proof: p, showMember: true),
                        _actions(
                          context,
                          onValidate: () {
                            data.validateProof(p.id);
                            showSnack(context, 'Preuve validée — gain crédité', success: true);
                          },
                          onRefuse: () {
                            data.rejectProof(p.id);
                            showSnack(context, 'Preuve rejetée', error: true);
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ...pendingWithdrawals.take(1).map(
                (Withdrawal w) => Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: AppCard(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      children: [
                        WithdrawalTile(withdrawal: w),
                        _actions(
                          context,
                          onValidate: () {
                            data.approveWithdrawal(w.id);
                            showSnack(context, 'Retrait marqué comme payé', success: true);
                          },
                          onRefuse: () {
                            data.rejectWithdrawal(w.id);
                            showSnack(context, 'Retrait rejeté — montant recrédité', error: true);
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
            child: Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 46,
                    child: ElevatedButton.icon(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(builder: (_) => const PosterPublishScreen()),
                      ),
                      icon: const Icon(Icons.publish_rounded, size: 17),
                      label: Text(
                        context.tr('Publier les affiches du jour'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _legend(Color color, String label) {
    return Row(
      children: [
        Container(height: 8, width: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: AppColors.textSecondary)),
      ],
    );
  }

  Widget _actions(
    BuildContext context, {
    VoidCallback? onValidate,
    VoidCallback? onRefuse,
    VoidCallback? onPublish,
  }) {
    return Row(
      children: [
        Expanded(
          child: SizedBox(
            height: 36,
            child: ElevatedButton(
              onPressed: onValidate,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.orange,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: Text(context.tr('Valider'), style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800)),
            ),
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: SizedBox(
            height: 36,
            child: OutlinedButton(
              onPressed: onRefuse,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.danger,
                side: BorderSide(color: alpha(AppColors.danger, 0.4)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: Text(context.tr('Refuser'), style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800)),
            ),
          ),
        ),
        if (onPublish != null) ...[
          const SizedBox(width: 6),
          Expanded(
            child: SizedBox(
              height: 36,
              child: OutlinedButton(
                onPressed: onPublish,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: BorderSide(color: alpha(AppColors.primary, 0.4)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                child: Text(context.tr('Publier'), style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800)),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
