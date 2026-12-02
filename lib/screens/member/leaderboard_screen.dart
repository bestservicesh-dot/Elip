import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/ui_helpers.dart';
import '../../core/utils/formatters.dart';
import '../../models/user.dart';
import '../../providers/app_data_provider.dart';
import '../../widgets/app_card.dart';
import '../../widgets/avatars.dart';

class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key, this.startOnBadges = false});

  final bool startOnBadges;

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 2, vsync: this, initialIndex: widget.startOnBadges ? 1 : 0);

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppDataProvider data = context.watch<AppDataProvider>();
    final List<MemberProfile> board = data.leaderboard;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final MemberProfile? me = data.currentMember;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Classement & badges'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(42),
          child: TabBar(
            controller: _tabs,
            labelColor: AppColors.primary,
            unselectedLabelColor: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
            indicatorColor: AppColors.primary,
            labelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
            tabs: const [
              Tab(text: 'Top 10 du mois'),
              Tab(text: 'Badges'),
            ],
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: AppColors.brandGradient,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  children: [
                    const Icon(Icons.emoji_events_rounded, color: AppColors.orange, size: 32),
                    const SizedBox(height: 6),
                    const Text(
                      'Top 10 du mois',
                      style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Les 3 premiers reçoivent un bonus EliP à la fin du mois',
                      style: TextStyle(color: alpha(Colors.white, 0.8), fontSize: 10.5),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (board.length > 1) _podium(board[1], 2, 62),
                        const SizedBox(width: 10),
                        if (board.isNotEmpty) _podium(board[0], 1, 82),
                        const SizedBox(width: 10),
                        if (board.length > 2) _podium(board[2], 3, 54),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              ...board.asMap().entries.map((MapEntry<int, MemberProfile> entry) {
                final int rank = entry.key + 1;
                final MemberProfile m = entry.value;
                final bool isMe = m.id == me?.id;
                return AppCard(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  borderColor: isMe ? AppColors.primary : null,
                  child: Row(
                    children: [
                      SizedBox(
                        width: 26,
                        child: Text(
                          '$rank',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                            color: rank <= 3 ? AppColors.orange : AppColors.textSecondary,
                          ),
                        ),
                      ),
                      MemberAvatar(member: m, size: 38, showBadge: true),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    isMe ? '${m.fullName} (vous)' : m.fullName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
                                  ),
                                ),
                                const SizedBox(width: 5),
                                StatusChip(label: m.badge.label, color: AppColors.primary, filled: false),
                              ],
                            ),
                            Text(
                              '${m.approvedViews} vues • ${m.city}',
                              style: const TextStyle(fontSize: 10, color: AppColors.textSecondary, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        Fmt.moneyShort(m.monthEarnings),
                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w900, color: AppColors.success),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
          ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            children: [
              _badgeCard(
                isDark,
                BadgeTier.nouveau,
                'Compte créé et première preuve soumise',
                '0 — 1 000 vues validées',
                me?.badge == BadgeTier.nouveau,
              ),
              _badgeCard(
                isDark,
                BadgeTier.actif,
                'Membre régulier, preuves quotidiennes',
                '1 000 — 8 000 vues validées',
                me?.badge == BadgeTier.actif,
              ),
              _badgeCard(
                isDark,
                BadgeTier.pro,
                'Membre fiable, 3 affiches actives minimum',
                '8 000 — 15 000 vues validées',
                me?.badge == BadgeTier.pro,
              ),
              _badgeCard(
                isDark,
                BadgeTier.vip,
                'Accès prioritaire aux nouvelles campagnes',
                '15 000 — 50 000 vues validées',
                me?.badge == BadgeTier.vip,
              ),
              _badgeCard(
                isDark,
                BadgeTier.ambassadeur,
                'Bonus mensuel, support dédié, commissions parrainage +2 %',
                '50 000 vues validées et +',
                me?.badge == BadgeTier.ambassadeur,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _podium(MemberProfile m, int rank, double size) {
    final Color color = rank == 1
        ? const Color(0xFFFFD166)
        : (rank == 2 ? const Color(0xFFE2E8F0) : const Color(0xFFE0A96D));
    return Column(
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            MemberAvatar(member: m, size: size * 0.62),
            Positioned(
              right: -6,
              top: -6,
              child: Container(
                height: 20,
                width: 20,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                alignment: Alignment.center,
                child: Text(
                  '$rank',
                  style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: Colors.black87),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        SizedBox(
          width: 74,
          child: Text(
            m.firstName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w800),
          ),
        ),
        Text(
          Fmt.moneyShort(m.monthEarnings),
          style: const TextStyle(color: AppColors.orange, fontSize: 10.5, fontWeight: FontWeight.w900),
        ),
      ],
    );
  }

  Widget _badgeCard(bool isDark, BadgeTier tier, String desc, String condition, bool current) {
    return AppCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      borderColor: current ? AppColors.primary : null,
      child: Row(
        children: [
          Container(
            height: 44,
            width: 44,
            decoration: BoxDecoration(
              color: alpha(AppColors.primary, current ? 0.14 : 0.06),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(tier.emoji, style: const TextStyle(fontSize: 20)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      tier.label,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                        color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                      ),
                    ),
                    if (current) ...[
                      const SizedBox(width: 6),
                      const StatusChip(label: 'ACTUEL', color: AppColors.primary),
                    ],
                  ],
                ),
                Text(
                  desc,
                  style: const TextStyle(fontSize: 10.5, height: 1.35, color: AppColors.textSecondary, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 2),
                Text(
                  condition,
                  style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: AppColors.orange),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
