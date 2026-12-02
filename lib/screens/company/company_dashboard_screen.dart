import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/ui_helpers.dart';
import '../../core/utils/formatters.dart';
import '../../models/poster.dart';
import '../../models/user.dart';
import '../../providers/app_data_provider.dart';
import '../../widgets/app_card.dart';
import '../../widgets/avatars.dart';
import '../../widgets/buttons.dart';
import '../../widgets/tiles.dart';
import '../member/notifications_bell.dart';
import 'campaigns_screen.dart';
import 'create_campaign_screen.dart';
import 'recharge_screen.dart';

class CompanyDashboardScreen extends StatelessWidget {
  const CompanyDashboardScreen({super.key, required this.onTabChange, this.onOpenNotifications});

  final ValueChanged<int> onTabChange;
  final VoidCallback? onOpenNotifications;

  @override
  Widget build(BuildContext context) {
    final AppDataProvider data = context.watch<AppDataProvider>();
    final CompanyProfile? company = data.currentCompany;
    if (company == null) return const Center(child: CircularProgressIndicator());
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final List<Campaign> campaigns = data.myCampaigns;
    final List<Campaign> active = campaigns.where((Campaign c) => c.status == CampaignStatus.active).toList();

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async => Future<void>.delayed(const Duration(milliseconds: 600)),
        child: ListView(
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
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 62),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Image.asset('assets/images/logo.png', height: 30),
                          const Spacer(),
                          NotificationsBell(unread: data.unreadNotifications),
                          const SizedBox(width: 8),
                          CompanyAvatar(company: company, size: 36),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Dashboard Entreprise',
                                  style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: -0.4),
                                ),
                                Text(
                                  '${company.name} • ${company.sector}',
                                  style: TextStyle(color: alpha(Colors.white, 0.8), fontSize: 11.5, fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                          ),
                          StatusChip(
                            label: company.status.label,
                            color: company.status == CompanyStatus.active ? AppColors.success : AppColors.warning,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Transform.translate(
              offset: const Offset(0, -46),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: AppCard(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      context.tr('Solde publicitaire'),
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      Fmt.money(company.balance),
                                      style: const TextStyle(fontSize: 27, fontWeight: FontWeight.w900, color: AppColors.primary, letterSpacing: -1),
                                    ),
                                    Text(
                                      'Disponible pour vos campagnes',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600,
                                        color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Column(
                                children: [
                                  SizedBox(
                                    height: 40,
                                    child: ElevatedButton.icon(
                                      onPressed: () => Navigator.of(context).push(
                                        MaterialPageRoute<void>(builder: (_) => const RechargeScreen()),
                                      ),
                                      icon: const Icon(Icons.add_rounded, size: 16),
                                      label: Text(context.tr('Recharger'), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppColors.orange,
                                        foregroundColor: Colors.white,
                                        elevation: 0,
                                        padding: const EdgeInsets.symmetric(horizontal: 12),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Minimum ${Fmt.moneyShort(data.settings.minRecharge)}',
                                    style: const TextStyle(fontSize: 8.5, fontWeight: FontWeight.w700, color: AppColors.orange),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          if (company.hasLowBalance) ...[
                            const SizedBox(height: 12),
                            InfoBanner(
                              message: 'Solde faible : rechargez pour éviter la suspension de vos campagnes.',
                              color: AppColors.danger,
                              icon: Icons.warning_amber_rounded,
                              actionLabel: 'Recharger',
                              onAction: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(builder: (_) => const RechargeScreen()),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                    child: Row(
                      children: [
                        Expanded(
                          child: _metric(
                            isDark,
                            icon: Icons.visibility_rounded,
                            label: 'Total vues',
                            value: Fmt.views(company.totalViews),
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _metric(
                            isDark,
                            icon: Icons.receipt_long_rounded,
                            label: context.tr('Budget dépensé'),
                            value: Fmt.moneyShort(company.spent),
                            color: AppColors.orange,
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
                          child: _metric(
                            isDark,
                            icon: Icons.people_alt_rounded,
                            label: context.tr('Membres actifs'),
                            value: '${company.activeMembers}',
                            color: const Color(0xFF0F766E),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _metric(
                            isDark,
                            icon: Icons.campaign_rounded,
                            label: context.tr('Campagnes'),
                            value: '${active.length}/${campaigns.length}',
                            color: const Color(0xFF7C3AED),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                    child: SectionHeader(
                      title: context.tr('Performance par affiche'),
                      actionLabel: context.tr('Voir tout'),
                      onAction: () => onTabChange(1),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        const Icon(Icons.info_outline_rounded, size: 13, color: AppColors.textSecondary),
                        const SizedBox(width: 5),
                        Text(
                          'Tarif ${Fmt.decimal(data.settings.companyRate)} F / vue • Suivi en temps réel',
                          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (campaigns.isEmpty)
                    const EmptyState(
                      icon: Icons.campaign_outlined,
                      title: 'Aucune campagne',
                      subtitle: 'Soumettez votre première affiche pour toucher des milliers de membres.',
                    )
                  else
                    ...campaigns.take(3).map(
                          (Campaign c) => Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: CampaignTile(
                              campaign: c,
                              poster: data.posterById(c.posterId ?? ''),
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(builder: (_) => CampaignDetailScreen(campaign: c)),
                              ),
                            ),
                          ),
                        ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
                    child: PrimaryButton(
                      label: context.tr('Soumettre une affiche'),
                      icon: Icons.add_photo_alternate_rounded,
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(builder: (_) => const CreateCampaignScreen()),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _metric(bool isDark, {required IconData icon, required String label, required String value, required Color color}) {
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            height: 34,
            width: 34,
            decoration: BoxDecoration(color: alpha(color, 0.12), borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, size: 17, color: color),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w900,
                    color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                  ),
                ),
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
            ),
          ),
        ],
      ),
    );
  }
}
