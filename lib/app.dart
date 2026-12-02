import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'core/l10n/app_l10n.dart';
import 'core/theme/app_theme.dart';
import 'models/user.dart';
import 'providers/app_data_provider.dart';
import 'providers/app_state_provider.dart';
import 'screens/admin/admin_shell.dart';
import 'screens/auth/login_screen.dart';
import 'screens/common/onboarding_screen.dart';
import 'screens/common/splash_screen.dart';
import 'screens/company/company_shell.dart';
import 'screens/member/member_shell.dart';

class ElipApp extends StatelessWidget {
  const ElipApp({super.key});

  @override
  Widget build(BuildContext context) {
    final AppStateProvider state = context.watch<AppStateProvider>();
    return MaterialApp(
      title: 'EliP — Gagnez en Publiant',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: state.themeMode,
      locale: state.locale,
      supportedLocales: AppL10n.supportedLocales,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (BuildContext context, Widget? child) {
        final MediaQueryData mq = MediaQuery.of(context);
        // Taille de police bornée : l'interface reste propre sur tous les écrans.
        return MediaQuery(
          data: mq.copyWith(
            textScaler: TextScaler.linear(mq.textScaler.scale(1).clamp(0.9, 1.15)),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: const RootGate(),
    );
  }
}

/// Aiguillage central : splash → onboarding → connexion → espace par rôle.
class RootGate extends StatefulWidget {
  const RootGate({super.key});

  @override
  State<RootGate> createState() => _RootGateState();
}

class _RootGateState extends State<RootGate> {
  bool _splashDone = false;

  @override
  void initState() {
    super.initState();
    Future<void>.delayed(const Duration(milliseconds: 2300), () {
      if (mounted) setState(() => _splashDone = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppStateProvider state = context.watch<AppStateProvider>();
    final AppDataProvider data = context.watch<AppDataProvider>();

    Widget child;
    if (!_splashDone || !state.ready) {
      child = const SplashScreen();
    } else if (!data.isLoggedIn) {
      child = state.onboardingDone ? const LoginScreen() : const OnboardingScreen();
    } else {
      switch (data.role!) {
        case UserRole.member:
          child = const MemberShell();
          break;
        case UserRole.company:
          child = const CompanyShell();
          break;
        case UserRole.admin:
          child = const AdminShell();
          break;
      }
    }

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 400),
      child: KeyedSubtree(key: ValueKey<String>(child.runtimeType.toString()), child: child),
    );
  }
}
