import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/ui_helpers.dart';
import '../../core/utils/ui.dart';
import '../../models/user.dart';
import '../../providers/app_data_provider.dart';
import '../../widgets/app_card.dart';
import '../../widgets/buttons.dart';
import '../../widgets/gradient_header.dart';

class OtpScreen extends StatefulWidget {
  const OtpScreen({super.key, required this.phone, required this.role, this.title});

  final String phone;
  final UserRole role;
  final String? title;

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  final List<TextEditingController> _controllers = List<TextEditingController>.generate(6, (_) => TextEditingController());
  final List<FocusNode> _nodes = List<FocusNode>.generate(6, (_) => FocusNode());
  Timer? _timer;
  int _seconds = 45;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() => _seconds = 45);
    _timer = Timer.periodic(const Duration(seconds: 1), (Timer t) {
      if (!mounted) return;
      if (_seconds == 0) {
        t.cancel();
      } else {
        setState(() => _seconds--);
      }
    });
  }

  String get _code => _controllers.map((TextEditingController c) => c.text).join();

  Future<void> _verify() async {
    if (_code.length < 6) {
      showSnack(context, 'Saisissez les 6 chiffres du code', error: true);
      return;
    }
    setState(() => _loading = true);
    await Future<void>.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;
    if (_code != '123456') {
      setState(() => _loading = false);
      showSnack(context, 'Code invalide. Code démo : 123456', error: true);
      return;
    }
    final AppDataProvider data = context.read<AppDataProvider>();
    final String? error = await data.login(phone: widget.phone, password: '123456', selectedRole: widget.role);
    if (!mounted) return;
    setState(() => _loading = false);
    if (error != null) {
      showSnack(context, error, error: true);
      return;
    }
    Navigator.of(context).popUntil((Route<dynamic> route) => route.isFirst);
    showSnack(context, 'Connexion réussie', success: true);
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (final TextEditingController c in _controllers) {
      c.dispose();
    }
    for (final FocusNode f in _nodes) {
      f.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      body: Column(
        children: [
          GradientHeader(
            title: context.tr('Code de vérification'),
            subtitle: 'Code envoyé par SMS & WhatsApp au ${widget.phone}',
            onBack: () => Navigator.of(context).pop(),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 10),
                  Center(
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: alpha(AppColors.primary, 0.08),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.mark_email_read_rounded, size: 44, color: AppColors.primary),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Vérification en 2 étapes',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Saisissez le code à 6 chiffres reçu. Il est valable 5 minutes.',
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.4,
                      color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 22),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: List<Widget>.generate(6, (int i) {
                      return SizedBox(
                        width: 46,
                        child: TextField(
                          controller: _controllers[i],
                          focusNode: _nodes[i],
                          textAlign: TextAlign.center,
                          keyboardType: TextInputType.number,
                          maxLength: 1,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
                          decoration: InputDecoration(
                            counterText: '',
                            filled: true,
                            fillColor: isDark ? const Color(0xFF1B2444) : const Color(0xFFF2F5FC),
                            contentPadding: const EdgeInsets.symmetric(vertical: 14),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(color: AppColors.primary, width: 1.6),
                            ),
                          ),
                          onChanged: (String v) {
                            if (v.isNotEmpty && i < 5) {
                              _nodes[i + 1].requestFocus();
                            }
                            if (v.isEmpty && i > 0) {
                              _nodes[i - 1].requestFocus();
                            }
                            if (_code.length == 6) FocusScope.of(context).unfocus();
                            setState(() {});
                          },
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 18),
                  InfoBanner(
                    message: 'Mode démo : utilisez le code 123456. En production, le code est envoyé via ${context.watch<AppDataProvider>().settings.otpChannel}.',
                    color: AppColors.info,
                  ),
                  const SizedBox(height: 22),
                  PrimaryButton(
                    label: context.tr('Vérifier'),
                    icon: Icons.verified_rounded,
                    loading: _loading,
                    onPressed: _verify,
                  ),
                  const SizedBox(height: 12),
                  Center(
                    child: _seconds > 0
                        ? Text(
                            'Renvoyer le code dans ${_seconds}s',
                            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.w600),
                          )
                        : TextButton(
                            onPressed: _startTimer,
                            child: Text(
                              context.tr('Renvoyer le code'),
                              style: const TextStyle(fontWeight: FontWeight.w800),
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
