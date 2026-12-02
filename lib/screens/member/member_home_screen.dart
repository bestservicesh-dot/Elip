import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/ui_helpers.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/ui.dart';
import '../../models/poster.dart';
import '../../models/proof.dart';
import '../../models/user.dart';
import '../../providers/app_data_provider.dart';
import '../../widgets/app_card.dart';
import '../../widgets/avatars.dart';
import '../../widgets/tiles.dart';
import 'notifications_bell.dart';
import 'physical_proof_screen.dart';
import 'poster_detail_screen.dart';
import 'posters_screen.dart';
import 'wallet_screen.dart';
import 'withdraw_screen.dart';

class MemberHomeScreen extends StatelessWidget {
  const MemberHomeScreen({super.key, required this.onTabChange});

  final ValueChanged<int> onTabChange;

  @override
  Widget build(BuildContext context) {
    final AppDataProvider data = context.watch<AppDataProvider>();
    final MemberProfile? member = data.currentMember;
    if (member == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final List<Poster> digital = data.digitalPosters;
    final List<Poster> physical = data.physicalPosters;

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async => Future<void>.delayed(const Duration(milliseconds: 600)),
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            _Header(member: member),
            Transform.translate(
              offset: const Offset(0, -34),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: _BalanceCard(member: member),
                  ),
                  const SizedBox(height: 14),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        _QuickAction(
                          icon: Icons.image_rounded,
                          label: context.tr('Affiches du jour'),
                          color: AppColors.orange,
                          onTap: () => onTabChange(1),
                        ),
                        _QuickAction(
                          icon: Icons.photo_camera_rounded,
                          label: context.tr('Soumettre une preuve'),
                          color: AppColors.primary,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const PostersScreen(showProofHint: true),
                            ),
                          ),
                        ),
                        _QuickAction(
                          icon: Icons.account_balance_wallet_rounded,
                          label: context.tr('Retrait'),
                          color: const Color(0xFF0F766E),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(builder: (_) => const WithdrawScreen()),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (data.settings.announcementEnabled)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                      child: InfoBanner(
                        message: data.settings.announcement,
                        color: AppColors.primary,
                        icon: Icons.campaign_rounded,
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                    child: SectionHeader(
                      title: context.tr('Affiches publicitaires à télécharger'),
                      actionLabel: context.tr('Voir tout'),
                      onAction: () => onTabChange(1),
                    ),
                  ),
                  if (digital.isEmpty)
                    const EmptyState(
                      icon: Icons.image_not_supported_rounded,
                      title: 'Aucune affiche pour le moment',
                      subtitle: 'Les nouvelles affiches validées apparaîtront ici.',
                    )
                  else
                    ...digital.take(3).map(
                          (Poster p) => Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                            child: PosterCard(
                              poster: p,
                              downloaded: data.downloadedPosterIds.contains(p.id),
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(builder: (_) => PosterDetailScreen(poster: p)),
                              ),
                              onDownload: () async {
                                await data.downloadPoster(p);
                                if (context.mounted) {
                                  showSnack(
                                    context,
                                    'Affiche téléchargée avec votre filigrane ${data.watermarkFor(p)}',
                                    success: true,
                                  );
                                }
                              },
                            ),
                          ),
                        ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                    child: SectionHeader(
                      title: 'Affiches physiques disponibles',
                      actionLabel: context.tr('Voir tout'),
                      onAction: () => onTabChange(1),
                    ),
                  ),
                  if (physical.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        'Aucune affiche physique disponible au siège pour le moment.',
                        style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                      ),
                    )
                  else
                    ...physical.map(
                      (Poster p) => Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                        child: _PhysicalCard(
                          poster: p,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(builder: (_) => PhysicalProofScreen(poster: p)),
                          ),
                        ),
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                    child: SectionHeader(
                      title: context.tr('Preuves du jour'),
                      actionLabel: context.tr('Historique'),
                      onAction: () => onTabChange(2),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    child: data.myProofs.take(3).isEmpty
                        ? const EmptyState(
                            icon: Icons.photo_library_outlined,
                            title: 'Aucune preuve soumise',
                            subtitle: 'Téléchargez une affiche puis soumettez votre capture d’écran.',
                          )
                        : Column(
                            children: data.myProofs
                                .take(3)
                                .map((Proof p) => ProofTile(proof: p))
                                .toList(),
                          ),
                  ),
                  _ReferralBanner(member: member, isDark: isDark),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.member});

  final MemberProfile member;

  @override
  Widget build(BuildContext context) {
    final AppDataProvider data = context.watch<AppDataProvider>();
    return Container(
      decoration: const BoxDecoration(
        gradient: AppColors.brandGradient,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 74),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Image.asset('assets/images/logo.png', height: 34),
                  const Spacer(),
                  NotificationsBell(unread: data.unreadNotifications),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Bonjour, ${member.firstName} 👋',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 21,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.4,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Prêt à générer des gains aujourd’hui ?',
                          style: TextStyle(
                            color: alpha(Colors.white, 0.8),
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            StatusChip(
                              label: '${member.badge.emoji} ${member.badge.label}',
                              color: AppColors.orange,
                            ),
                            const SizedBox(width: 6),
                            StatusChip(
                              label: member.support.shortLabel,
                              color: alpha(Colors.white, 0.22),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  MemberAvatar(member: member, size: 62, showBadge: true),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({required this.member});

  final MemberProfile member;

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final AppDataProvider data = context.watch<AppDataProvider>();
    return AppCard(
      padding: const EdgeInsets.all(16),
      radius: 22,
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr('Solde du portefeuille'),
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      Fmt.money(member.balance),
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -1,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: alpha(AppColors.orange, 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.trending_up_rounded, size: 13, color: AppColors.orange),
                        const SizedBox(width: 3),
                        Text(
                          context.tr('Gains du jour'),
                          style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: AppColors.orange),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '+${Fmt.moneyShort(member.todayEarnings)}',
                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: AppColors.orangeDark),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _MiniStatDark(
                  label: context.tr('Gains du mois'),
                  value: Fmt.moneyShort(member.monthEarnings),
                  isDark: isDark,
                ),
              ),
              Container(height: 26, width: 1, color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
              Expanded(
                child: _MiniStatDark(
                  label: context.tr('Vues validées'),
                  value: Fmt.views(member.approvedViews),
                  isDark: isDark,
                ),
              ),
              Container(height: 26, width: 1, color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
              Expanded(
                child: _MiniStatDark(
                  label: context.tr('Total retiré'),
                  value: Fmt.moneyShort(member.totalWithdrawn),
                  isDark: isDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const WalletScreen()),
                  ),
                  icon: const Icon(Icons.account_balance_wallet_outlined, size: 16),
                  label: Text(context.tr('Retrait'), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: BorderSide(color: alpha(AppColors.primary, 0.35)),
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const WithdrawScreen()),
                  ),
                  icon: const Icon(Icons.arrow_outward_rounded, size: 16),
                  label: Text(
                    data.canWithdraw ? context.tr('Retirer') : 'Objectif ${Fmt.moneyShort(data.minWithdrawal)}',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: data.canWithdraw ? AppColors.primary : AppColors.textSecondary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniStatDark extends StatelessWidget {
  const _MiniStatDark({required this.label, required this.value, required this.isDark});

  final String label;
  final String value;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w900,
            color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 1),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 9.5,
            fontWeight: FontWeight.w600,
            color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 3),
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkCard : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: alpha(color, 0.25)),
          ),
          child: Column(
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(height: 6),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 9.5,
                  height: 1.2,
                  fontWeight: FontWeight.w800,
                  color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PhysicalCard extends StatelessWidget {
  const _PhysicalCard({required this.poster, required this.onTap});

  final Poster poster;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final AppDataProvider data = context.watch<AppDataProvider>();
    final List<ProofKind> done = data.physicalSlotsSubmitted(poster);
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                height: 36,
                width: 36,
                decoration: BoxDecoration(color: alpha(AppColors.orange, 0.14), borderRadius: BorderRadius.circular(10)),
                child: const Icon(Icons.local_print_shop_rounded, color: AppColors.orange, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      poster.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      '${context.tr('Retrait')} au siège • 100 F / jour',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: ProofKind.values
                .where((ProofKind k) => k.isPhysical)
                .map((ProofKind k) {
              final bool validated = done.contains(k);
              return Expanded(
                child: Container(
                  margin: const EdgeInsets.only(right: 6),
                  padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
                  decoration: BoxDecoration(
                    color: validated ? alpha(AppColors.success, 0.12) : (isDark ? const Color(0xFF1B2444) : const Color(0xFFF2F5FC)),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        validated ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                        size: 15,
                        color: validated ? AppColors.success : AppColors.textSecondary,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        k.shortLabel,
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          color: validated ? AppColors.success : AppColors.textSecondary,
                        ),
                      ),
                      Text(
                        k.window,
                        style: const TextStyle(fontSize: 7.5, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _ReferralBanner extends StatelessWidget {
  const _ReferralBanner({required this.member, required this.isDark});

  final MemberProfile member;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      child: AppCard(
        gradient: AppColors.orangeGradient,
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            const Icon(Icons.card_giftcard_rounded, color: Colors.white, size: 26),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Invitez et gagnez 5 % à vie',
                    style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Code : ${member.referralCode} • ${member.referrals} filleul(s)',
                    style: TextStyle(color: alpha(Colors.white, 0.9), fontSize: 10.5, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
            const Icon(Icons.share_rounded, color: Colors.white, size: 18),
          ],
        ),
      ),
    );
  }
}
