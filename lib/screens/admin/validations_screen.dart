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
import '../../widgets/app_card.dart';
import '../../widgets/tiles.dart';

class ValidationsScreen extends StatefulWidget {
  const ValidationsScreen({super.key});

  @override
  State<ValidationsScreen> createState() => _ValidationsScreenState();
}

class _ValidationsScreenState extends State<ValidationsScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 3, vsync: this);

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppDataProvider data = context.watch<AppDataProvider>();
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final List<Poster> posters = data.pendingPosters;
    final List<Proof> proofs = data.pendingProofs;
    final List<Withdrawal> withdrawals = data.pendingWithdrawals;

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('Validations')),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(46),
          child: Container(
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            height: 40,
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkCard : const Color(0xFFF2F5FC),
              borderRadius: BorderRadius.circular(14),
            ),
            child: TabBar(
              controller: _tabs,
              indicator: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(12)),
              indicatorSize: TabBarIndicatorSize.tab,
              indicatorPadding: const EdgeInsets.all(4),
              dividerHeight: 0,
              labelColor: Colors.white,
              unselectedLabelColor: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
              labelStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
              tabs: [
                Tab(text: '${context.tr('Affiches')} (${posters.length})'),
                Tab(text: '${context.tr('Preuves')} (${proofs.length})'),
                Tab(text: '${context.tr('Retraits')} (${withdrawals.length})'),
              ],
            ),
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: posters.isEmpty
                ? const [
                    EmptyState(
                      icon: Icons.check_circle_outline_rounded,
                      title: 'Aucune affiche à valider',
                      subtitle: 'Toutes les affiches soumises ont été traitées.',
                    )
                  ]
                : posters.map((Poster p) => _posterCard(context, data, p)).toList(),
          ),
          ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: proofs.isEmpty
                ? const [
                    EmptyState(
                      icon: Icons.verified_outlined,
                      title: 'Aucune preuve en attente',
                      subtitle: 'Les nouvelles preuves apparaîtront ici.',
                    )
                  ]
                : proofs.map((Proof p) => _proofCard(context, data, p)).toList(),
          ),
          ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: withdrawals.isEmpty
                ? const [
                    EmptyState(
                      icon: Icons.account_balance_wallet_outlined,
                      title: 'Aucun retrait en attente',
                      subtitle: 'Les demandes de retrait des membres apparaîtront ici.',
                    )
                  ]
                : withdrawals.map((Withdrawal w) => _withdrawalCard(context, data, w)).toList(),
          ),
        ],
      ),
    );
  }

  Widget _posterCard(BuildContext context, AppDataProvider data, Poster p) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return AppCard(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  p.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                  ),
                ),
              ),
              StatusChip(label: p.type.shortLabel, color: AppColors.orange, filled: false),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${p.advertiser} • Budget ${Fmt.money(p.budget)} • ${Fmt.date(p.startDate)} → ${Fmt.date(p.endDate)}',
            style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Text(
            p.description,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 10.5, height: 1.4, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _smallButton(
                  context,
                  'Valider',
                  AppColors.orange,
                  filled: true,
                  onTap: () {
                    data.approvePoster(p.id);
                    showSnack(context, 'Affiche validée — prête à publier', success: true);
                  },
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _smallButton(
                  context,
                  'Refuser',
                  AppColors.danger,
                  onTap: () async {
                    final String? motif = await showTextInputSheet(
                      context,
                      title: 'Motif du refus',
                      hint: 'Visuel non conforme à la charte…',
                      confirmLabel: 'Refuser',
                    );
                    if (motif != null) data.refusePoster(p.id, reason: motif.isEmpty ? 'Non conforme' : motif);
                  },
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _smallButton(
                  context,
                  'Publier',
                  AppColors.primary,
                  onTap: () {
                    data.publishPoster(p.id);
                    showSnack(context, 'Affiche publiée — membres notifiés', success: true);
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _proofCard(BuildContext context, AppDataProvider data, Proof p) {
    return AppCard(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          ProofTile(proof: p, showMember: true),
          Row(
            children: [
              Container(
                height: 40,
                width: 40,
                decoration: BoxDecoration(color: alpha(AppColors.primary, 0.10), borderRadius: BorderRadius.circular(10)),
                child: const Icon(Icons.image_rounded, size: 18, color: AppColors.primary),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  p.captureName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700),
                ),
              ),
              StatusChip(label: 'Empreinte ${p.hash}', color: AppColors.info, filled: false),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _smallButton(
                  context,
                  'Valider • +${p.kind == ProofKind.digital ? (p.views * data.settings.memberRate).round() : data.settings.physicalDailyRate.round()} F',
                  AppColors.success,
                  filled: true,
                  onTap: () {
                    data.validateProof(p.id);
                    showSnack(context, 'Preuve validée — gain crédité au membre', success: true);
                  },
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _smallButton(
                  context,
                  'Refuser',
                  AppColors.danger,
                  onTap: () async {
                    final String? motif = await showTextInputSheet(
                      context,
                      title: 'Motif du rejet',
                      hint: 'Capture illisible / doublon…',
                      confirmLabel: 'Refuser',
                    );
                    if (motif != null) data.rejectProof(p.id, note: motif.isEmpty ? 'Capture non conforme' : motif);
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _withdrawalCard(BuildContext context, AppDataProvider data, Withdrawal w) {
    return AppCard(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          WithdrawalTile(withdrawal: w),
          Row(
            children: [
              Expanded(
                child: _smallButton(
                  context,
                  'Payer ${Fmt.moneyShort(w.netAmount)}',
                  AppColors.success,
                  filled: true,
                  onTap: () async {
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
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _smallButton(
                  context,
                  'Rejeter',
                  AppColors.danger,
                  onTap: () async {
                    final String? motif = await showTextInputSheet(
                      context,
                      title: 'Motif du rejet',
                      hint: 'Numéro invalide…',
                      confirmLabel: 'Rejeter',
                    );
                    if (motif != null) data.rejectWithdrawal(w.id, note: motif.isEmpty ? 'Non conforme' : motif);
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _smallButton(
    BuildContext context,
    String label,
    Color color, {
    bool filled = false,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      height: 36,
      child: filled
          ? ElevatedButton(
              onPressed: onTap,
              style: ElevatedButton.styleFrom(
                backgroundColor: color,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
              ),
            )
          : OutlinedButton(
              onPressed: onTap,
              style: OutlinedButton.styleFrom(
                foregroundColor: color,
                side: BorderSide(color: alpha(color, 0.45)),
                padding: const EdgeInsets.symmetric(horizontal: 6),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
              ),
            ),
    );
  }
}
