import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_l10n.dart';
import '../../providers/app_data_provider.dart';
import '../../widgets/app_bottom_nav.dart';
import '../common/notifications_screen.dart';
import 'campaigns_screen.dart';
import 'company_dashboard_screen.dart';
import 'company_profile_screen.dart';
import 'invoices_screen.dart';

class CompanyShell extends StatefulWidget {
  const CompanyShell({super.key});

  @override
  State<CompanyShell> createState() => _CompanyShellState();
}

class _CompanyShellState extends State<CompanyShell> {
  int _index = 0;

  void _go(int i) => setState(() => _index = i);

  @override
  Widget build(BuildContext context) {
    final AppDataProvider data = context.watch<AppDataProvider>();
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          CompanyDashboardScreen(
            onTabChange: _go,
            onOpenNotifications: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const NotificationsScreen()),
            ),
          ),
          const CampaignsScreen(),
          const InvoicesScreen(),
          const CompanyProfileScreen(),
        ],
      ),
      bottomNavigationBar: AppBottomNav(
        index: _index,
        onChanged: _go,
        badgeIndex: 0,
        badgeCount: data.unreadNotifications,
        items: [
          NavItem(icon: Icons.dashboard_outlined, activeIcon: Icons.dashboard_rounded, label: context.tr('Accueil')),
          NavItem(icon: Icons.campaign_outlined, activeIcon: Icons.campaign_rounded, label: context.tr('Campagnes')),
          NavItem(icon: Icons.receipt_long_outlined, activeIcon: Icons.receipt_long_rounded, label: 'Factures'),
          NavItem(icon: Icons.person_outline_rounded, activeIcon: Icons.person_rounded, label: context.tr('Profil')),
        ],
      ),
    );
  }
}
