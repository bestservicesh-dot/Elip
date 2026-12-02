import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/config/editor_info.dart';
import '../../core/l10n/app_l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/ui_helpers.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/ui.dart';
import '../../models/user.dart';
import '../../providers/app_data_provider.dart';
import '../../providers/app_state_provider.dart';
import '../../widgets/app_card.dart';
import '../../widgets/avatars.dart';
import '../../widgets/buttons.dart';
import '../common/legal_screen.dart';
import '../common/notifications_screen.dart';
import '../common/support_chat_screen.dart';
import '../common/support_screen.dart';
import 'edit_profile_screen.dart';
import 'leaderboard_screen.dart';
import 'referral_screen.dart';
import 'wallet_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppDataProvider data = context.watch<AppDataProvider>();
    final AppStateProvider state = context.watch<AppStateProvider>();
    final MemberProfile? member = data.currentMember;
    if (member == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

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
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 22),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Image.asset('assets/images/logo.png', height: 32),
                        const Spacer(),
                        GestureDetector(
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(builder: (_) => const NotificationsScreen()),
                          ),
                          child: Container(
                            height: 36,
                            width: 36,
                            decoration: BoxDecoration(
                              color: alpha(Colors.white, 0.18),
                              borderRadius: BorderRadius.circular(11),
                            ),
                            child: const Icon(Icons.notifications_none_rounded, color: Colors.white, size: 18),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        MemberAvatar(member: member, size: 64, showBadge: true),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                member.fullName,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 19,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -0.3,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${Fmt.phone(member.phone)} • ${member.city}',
                                style: TextStyle(color: alpha(Colors.white, 0.8), fontSize: 11, fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  StatusChip(label: '${member.badge.emoji} ${member.badge.label}', color: AppColors.orange),
                                  const SizedBox(width: 6),
                                  StatusChip(label: member.kycStatus, color: alpha(Colors.white, 0.24)),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: alpha(Colors.white, 0.14),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          Expanded(child: _HeaderStat(label: context.tr('Gains du mois'), value: Fmt.moneyShort(member.monthEarnings))),
                          Expanded(child: _HeaderStat(label: context.tr('Vues validées'), value: Fmt.views(member.approvedViews))),
                          Expanded(child: _HeaderStat(label: context.tr('Total retiré'), value: Fmt.moneyShort(member.totalWithdrawn))),
                          Expanded(child: _HeaderStat(label: 'Série', value: '${member.streakDays} j')),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _menuGroup(isDark, 'Mon compte', [
                  _MenuItem('Modifier mon profil', Icons.person_outline_rounded, () {
                    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const EditProfileScreen()));
                  }),
                  _MenuItem(context.tr('Retrait'), Icons.account_balance_wallet_outlined, () {
                    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const WalletScreen()));
                  }),
                  _MenuItem(context.tr('Parrainage'), Icons.card_giftcard_rounded, () {
                    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ReferralScreen()));
                  }),
                  _MenuItem(context.tr('Classement'), Icons.emoji_events_outlined, () {
                    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const LeaderboardScreen()));
                  }),
                  _MenuItem('Badges & progression', Icons.military_tech_outlined, () {
                    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const LeaderboardScreen(startOnBadges: true)));
                  }),
                ]),
                _menuGroup(isDark, 'Préférences', [
                  _MenuItem(
                    context.tr('Langue'),
                    Icons.translate_rounded,
                    null,
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _langChip(context, 'FR', 'fr', state),
                        const SizedBox(width: 6),
                        _langChip(context, 'EN', 'en', state),
                      ],
                    ),
                  ),
                  _MenuItem(
                    context.tr('Thème sombre'),
                    Icons.dark_mode_outlined,
                    null,
                    trailing: Switch(
                      value: state.isDark,
                      
                      onChanged: (_) => state.toggleTheme(),
                    ),
                  ),
                  _MenuItem(
                    'Notifications',
                    Icons.notifications_active_outlined,
                    null,
                    trailing: Switch(
                      value: member.notificationsEnabled,
                      
                      onChanged: (bool v) => data.updateMemberProfile(notificationsEnabled: v),
                    ),
                  ),
                ]),
                _menuGroup(isDark, 'Aide & informations', [
                  _MenuItem('Chat support en direct', Icons.support_agent_rounded, () {
                    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const SupportChatScreen()));
                  }),
                  _MenuItem('Centre d’aide & support', Icons.help_outline_rounded, () {
                    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const SupportScreen()));
                  }),
                  _MenuItem('Conditions & confidentialité', Icons.gavel_rounded, () {
                    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const LegalScreen()));
                  }),
                  _MenuItem('Réinitialiser les données démo', Icons.restart_alt_rounded, () async {
                    final bool ok = await showConfirmDialog(
                      context,
                      title: 'Réinitialiser la démo ?',
                      message: 'Toutes les données de démonstration seront restaurées.',
                      confirmLabel: 'Réinitialiser',
                      danger: true,
                    );
                    if (ok) data.resetDemoData();
                  }),
                ]),
                const SizedBox(height: 8),
                PrimaryButton(
                  label: context.tr('Déconnexion'),
                  icon: Icons.logout_rounded,
                  variant: ButtonVariant.ghost,
                  onPressed: () async {
                    final bool ok = await showConfirmDialog(
                      context,
                      title: context.tr('Déconnexion'),
                      message: 'Voulez-vous vraiment vous déconnecter ?',
                      confirmLabel: 'Se déconnecter',
                      danger: true,
                    );
                    if (ok) await data.logout();
                  },
                ),
                const SizedBox(height: 16),
                Center(
                  child: Column(
                    children: [
                      Image.asset('assets/images/logo.png', height: 46),
                      const SizedBox(height: 4),
                      Text(
                        'EliP v${EditorInfo.appVersion} • ${EditorInfo.editorName} · 2026',
                        style: const TextStyle(fontSize: 9.5, color: AppColors.textSecondary, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _langChip(BuildContext context, String label, String code, AppStateProvider state) {
    final bool selected = state.languageCode == code;
    return GestureDetector(
      onTap: () => state.setLocale(code),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : alpha(AppColors.textSecondary, 0.12),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w800,
            color: selected ? Colors.white : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _menuGroup(bool isDark, String title, List<_MenuItem> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8, top: 4),
          child: Text(
            title,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
            ),
          ),
        ),
        AppCard(
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 6),
          child: Column(
            children: items
                .map(
                  (_MenuItem item) => Column(
                    children: [
                      ListTile(
                        dense: true,
                        visualDensity: VisualDensity.compact,
                        leading: Container(
                          height: 32,
                          width: 32,
                          decoration: BoxDecoration(
                            color: alpha(AppColors.primary, 0.10),
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: Icon(item.icon, size: 17, color: AppColors.primary),
                        ),
                        title: Text(
                          item.label,
                          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                        ),
                        trailing: item.trailing ??
                            (item.onTap == null
                                ? null
                                : const Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.textSecondary)),
                        onTap: item.onTap,
                      ),
                      if (item != items.last)
                        Divider(height: 1, indent: 46, color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
                    ],
                  ),
                )
                .toList(),
          ),
        ),
        const SizedBox(height: 16),
      ],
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
      children: [
        Text(value, style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w900)),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: alpha(Colors.white, 0.72), fontSize: 8.5, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}

class _MenuItem {
  _MenuItem(this.label, this.icon, this.onTap, {this.trailing});
  final String label;
  final IconData icon;
  final VoidCallback? onTap;
  final Widget? trailing;
}
