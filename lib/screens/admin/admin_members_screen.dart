import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/ui_helpers.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/ui.dart';
import '../../models/proof.dart';
import '../../models/user.dart';
import '../../models/wallet.dart';
import '../../providers/app_data_provider.dart';
import '../../widgets/app_card.dart';
import '../../widgets/inputs.dart';
import '../../widgets/tiles.dart';

class AdminMembersScreen extends StatefulWidget {
  const AdminMembersScreen({super.key});

  @override
  State<AdminMembersScreen> createState() => _AdminMembersScreenState();
}

class _AdminMembersScreenState extends State<AdminMembersScreen> {
  String _query = '';
  MemberStatus? _filter;

  @override
  Widget build(BuildContext context) {
    final AppDataProvider data = context.watch<AppDataProvider>();
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    List<MemberProfile> members = data.members;
    if (_query.isNotEmpty) {
      final String q = _query.toLowerCase();
      members = members
          .where((MemberProfile m) =>
              m.fullName.toLowerCase().contains(q) ||
              m.phone.contains(q) ||
              m.city.toLowerCase().contains(q))
          .toList();
    }
    if (_filter != null) {
      members = members.where((MemberProfile m) => m.status == _filter).toList();
    }

    return Scaffold(
      appBar: AppBar(title: Text('${context.tr('Membres')} (${data.totalMembers})')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
            child: SearchField(
              hint: 'Rechercher un membre, un numéro, une ville',
              onChanged: (String v) => setState(() => _query = v),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                _filterChip(null, 'Tous (${data.members.length})', isDark),
                const SizedBox(width: 8),
                _filterChip(MemberStatus.active, 'Actifs', isDark),
                const SizedBox(width: 8),
                _filterChip(MemberStatus.pending, 'En attente', isDark),
                const SizedBox(width: 8),
                _filterChip(MemberStatus.blocked, 'Bloqués', isDark),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: members.isEmpty
                ? const EmptyState(
                    icon: Icons.person_off_outlined,
                    title: 'Aucun membre trouvé',
                    subtitle: 'Modifiez votre recherche ou vos filtres.',
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                    itemCount: members.length,
                    itemBuilder: (BuildContext context, int i) {
                      final MemberProfile m = members[i];
                      return Column(
                        children: [
                          MemberTile(
                            member: m,
                            subtitle:
                                '${m.support.shortLabel} • ${Fmt.moneyShort(m.balance)} • ${Fmt.views(m.approvedViews)} vues • ${m.kycStatus}',
                            onTap: () => _openMember(context, data, m),
                            trailing: PopupMenuButton<String>(
                              icon: const Icon(Icons.more_vert_rounded, size: 18),
                              onSelected: (String value) {
                                if (value == 'validate') {
                                  data.validateMember(m.id);
                                  showSnack(context, '${m.fullName} validé', success: true);
                                } else if (value == 'block') {
                                  data.toggleBlockMember(m.id);
                                  showSnack(
                                    context,
                                    m.status == MemberStatus.blocked
                                        ? '${m.fullName} débloqué'
                                        : '${m.fullName} bloqué',
                                    success: m.status == MemberStatus.blocked,
                                    error: m.status != MemberStatus.blocked,
                                  );
                                }
                              },
                              itemBuilder: (BuildContext ctx) => [
                                const PopupMenuItem<String>(
                                  value: 'validate',
                                  child: Text('Valider le compte', style: TextStyle(fontSize: 12.5)),
                                ),
                                PopupMenuItem<String>(
                                  value: 'block',
                                  child: Text(
                                    m.status == MemberStatus.blocked ? 'Débloquer' : 'Bloquer',
                                    style: const TextStyle(fontSize: 12.5),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _filterChip(MemberStatus? status, String label, bool isDark) {
    final bool selected = _filter == status;
    return GestureDetector(
      onTap: () => setState(() => _filter = status),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : (isDark ? AppColors.darkCard : Colors.white),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w800,
            color: selected ? Colors.white : (isDark ? AppColors.textSecondaryDark : AppColors.textSecondary),
          ),
        ),
      ),
    );
  }

  Future<void> _openMember(BuildContext context, AppDataProvider data, MemberProfile m) async {
    final List<Proof> proofs = data.proofs.where((Proof p) => p.memberId == m.id).toList();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (BuildContext ctx) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.72,
          builder: (BuildContext c, ScrollController controller) {
            return ListView(
              controller: controller,
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
              children: [
                const BottomSheetHandle(),
                MemberTile(member: m, subtitle: '${m.phone} • ${m.city} • ${m.country}'),
                AppCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      _row(c, 'Solde', Fmt.money(m.balance)),
                      const Divider(height: 16),
                      _row(c, 'Total retiré', Fmt.money(m.totalWithdrawn)),
                      const Divider(height: 16),
                      _row(c, 'Gains du mois', Fmt.money(m.monthEarnings)),
                      const Divider(height: 16),
                      _row(c, 'Vues validées', Fmt.views(m.approvedViews)),
                      const Divider(height: 16),
                      _row(c, 'Affiches actives', '${m.activePosters}'),
                      const Divider(height: 16),
                      _row(c, 'KYC', m.kycStatus),
                      const Divider(height: 16),
                      _row(c, 'Moyen de retrait', '${m.payoutNetwork.label} • ${m.payoutAccount}'),
                      const Divider(height: 16),
                      _row(c, 'Code parrainage', m.referralCode),
                      const Divider(height: 16),
                      _row(c, 'Note', '${m.rating} / 5'),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Preuves soumises (${proofs.length})',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                if (proofs.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Text('Aucune preuve soumise.', style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                  )
                else
                  ...proofs.map((Proof p) => ProofTile(proof: p)),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 44,
                        child: OutlinedButton(
                          onPressed: () {
                            data.toggleBlockMember(m.id);
                            Navigator.of(ctx).pop();
                          },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.danger,
                            side: BorderSide(color: alpha(AppColors.danger, 0.4)),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: Text(
                            m.status == MemberStatus.blocked ? 'Débloquer' : 'Bloquer',
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: SizedBox(
                        height: 44,
                        child: ElevatedButton(
                          onPressed: () {
                            data.validateMember(m.id);
                            Navigator.of(ctx).pop();
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: const Text('Valider le compte', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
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
