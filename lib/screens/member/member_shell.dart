import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_l10n.dart';
import '../../providers/app_data_provider.dart';
import '../../widgets/app_bottom_nav.dart';
import 'history_screen.dart';
import 'member_home_screen.dart';
import 'posters_screen.dart';
import 'profile_screen.dart';

class MemberShell extends StatefulWidget {
  const MemberShell({super.key});

  @override
  State<MemberShell> createState() => _MemberShellState();
}

class _MemberShellState extends State<MemberShell> {
  int _index = 0;

  void _go(int i) => setState(() => _index = i);

  @override
  Widget build(BuildContext context) {
    final AppDataProvider data = context.watch<AppDataProvider>();
    final List<Widget> pages = [
      MemberHomeScreen(onTabChange: _go),
      const PostersScreen(),
      const HistoryScreen(),
      const ProfileScreen(),
    ];
    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: AppBottomNav(
        index: _index,
        onChanged: _go,
        badgeIndex: 0,
        badgeCount: data.unreadNotifications,
        items: [
          NavItem(icon: Icons.home_outlined, activeIcon: Icons.home_rounded, label: context.tr('Accueil')),
          NavItem(icon: Icons.image_outlined, activeIcon: Icons.image_rounded, label: context.tr('Affiches')),
          NavItem(icon: Icons.history_rounded, activeIcon: Icons.history_toggle_off_rounded, label: context.tr('Historique')),
          NavItem(icon: Icons.person_outline_rounded, activeIcon: Icons.person_rounded, label: context.tr('Profil')),
        ],
      ),
    );
  }
}
