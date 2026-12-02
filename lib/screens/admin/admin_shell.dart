import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_l10n.dart';
import '../../providers/app_data_provider.dart';
import '../../widgets/app_bottom_nav.dart';
import 'admin_companies_screen.dart';
import 'admin_dashboard_screen.dart';
import 'admin_members_screen.dart';
import 'admin_settings_screen.dart';
import 'validations_screen.dart';

class AdminShell extends StatefulWidget {
  const AdminShell({super.key});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _index = 0;

  void _go(int i) => setState(() => _index = i);

  @override
  Widget build(BuildContext context) {
    final AppDataProvider data = context.watch<AppDataProvider>();
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          AdminDashboardScreen(onTabChange: _go),
          const ValidationsScreen(),
          const AdminMembersScreen(),
          const AdminCompaniesScreen(),
          const AdminSettingsScreen(),
        ],
      ),
      bottomNavigationBar: AppBottomNav(
        index: _index,
        onChanged: _go,
        badgeIndex: 1,
        badgeCount: data.pendingValidationsCount,
        items: [
          NavItem(icon: Icons.dashboard_outlined, activeIcon: Icons.dashboard_rounded, label: context.tr('Dashboard')),
          NavItem(icon: Icons.verified_outlined, activeIcon: Icons.verified_rounded, label: context.tr('Validations')),
          NavItem(icon: Icons.people_outline_rounded, activeIcon: Icons.people_rounded, label: context.tr('Membres')),
          NavItem(icon: Icons.business_outlined, activeIcon: Icons.business_rounded, label: context.tr('Entreprises')),
          NavItem(icon: Icons.settings_outlined, activeIcon: Icons.settings_rounded, label: context.tr('Paramètres')),
        ],
      ),
    );
  }
}
