import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/config/editor_info.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/ui_helpers.dart';
import '../../providers/app_state_provider.dart';
import '../../widgets/buttons.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _controller = PageController();
  int _page = 0;

  static const List<_Slide> _slides = [
    _Slide(
      icon: Icons.campaign_rounded,
      title: 'Des affiches pour votre marque',
      text:
          'Les entreprises publient leurs affiches. Les membres les diffusent sur leurs véhicules, boutiques et réseaux sociaux.',
      color: AppColors.primary,
    ),
    _Slide(
      icon: Icons.account_balance_wallet_rounded,
      title: 'Gagnez à chaque vue',
      text:
          '1,5 FCFA par vue validée sur les affiches numériques, 100 FCFA par jour et par affiche physique avec les 3 preuves.',
      color: AppColors.orange,
    ),
    _Slide(
      icon: Icons.verified_user_rounded,
      title: 'Simple, sécurisé, transparent',
      text:
          'Validation des preuves, retraits MTN MoMo, Moov, Celtis, Wave ou carte bancaire. Suivi en temps réel de chaque franc gagné.',
      color: Color(0xFF0F766E),
    ),
  ];

  Future<void> _finish() async {
    await context.read<AppStateProvider>().completeOnboarding();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final _Slide slide = _slides[_page];
    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBg : Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 12, 0),
              child: Row(
                children: [
                  Image.asset('assets/images/logo.png', height: 62),
                  const Spacer(),
                  TextButton(
                    onPressed: _finish,
                    child: const Text(
                      'Passer',
                      style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.textSecondary),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: _slides.length,
                onPageChanged: (int i) => setState(() => _page = i),
                itemBuilder: (BuildContext context, int i) {
                  final _Slide s = _slides[i];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          height: 190,
                          width: 190,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [alpha(s.color, 0.16), alpha(s.color, 0.04)],
                            ),
                          ),
                          child: Icon(s.icon, size: 82, color: s.color),
                        ),
                        const SizedBox(height: 34),
                        Text(
                          s.title,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 22,
                            height: 1.2,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.5,
                            color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          s.text,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13.5,
                            height: 1.5,
                            color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List<Widget>.generate(_slides.length, (int i) {
                final bool active = i == _page;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  height: 7,
                  width: active ? 24 : 7,
                  decoration: BoxDecoration(
                    color: active ? AppColors.primary : alpha(AppColors.textSecondary, 0.3),
                    borderRadius: BorderRadius.circular(10),
                  ),
                );
              }),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
              child: PrimaryButton(
                label: _page == _slides.length - 1 ? 'Commencer' : 'Suivant',
                icon: _page == _slides.length - 1 ? Icons.check_circle_rounded : Icons.arrow_forward_rounded,
                onPressed: () {
                  if (_page == _slides.length - 1) {
                    _finish();
                  } else {
                    _controller.nextPage(
                      duration: const Duration(milliseconds: 320),
                      curve: Curves.easeOut,
                    );
                  }
                },
              ),
            ),
            Text(
              slide.title.isEmpty
                  ? ''
                  : '© 2026 ${EditorInfo.editorName} — Tous droits réservés',
              style: TextStyle(
                fontSize: 9.5,
                color: alpha(isDark ? AppColors.textSecondaryDark : AppColors.textSecondary, 0.7),
              ),
            ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }
}

class _Slide {
  const _Slide({required this.icon, required this.title, required this.text, required this.color});
  final IconData icon;
  final String title;
  final String text;
  final Color color;
}
