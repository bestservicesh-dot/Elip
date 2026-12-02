import 'package:flutter/material.dart';

import '../../core/l10n/app_l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/ui.dart';
import '../../widgets/app_card.dart';
import '../../widgets/buttons.dart';
import '../../widgets/inputs.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final TextEditingController _phone = TextEditingController();
  final TextEditingController _code = TextEditingController();
  final TextEditingController _password = TextEditingController();
  int _step = 0;
  bool _loading = false;

  @override
  void dispose() {
    _phone.dispose();
    _code.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _next() async {
    if (_step == 0) {
      if (_phone.text.trim().length < 6) {
        showSnack(context, 'Numéro invalide', error: true);
        return;
      }
      setState(() => _loading = true);
      await Future<void>.delayed(const Duration(milliseconds: 700));
      if (!mounted) return;
      setState(() {
        _loading = false;
        _step = 1;
      });
      showSnack(context, 'Code envoyé par SMS & WhatsApp (démo : 123456)');
    } else if (_step == 1) {
      if (_code.text.trim() != '123456') {
        showSnack(context, 'Code invalide — code démo 123456', error: true);
        return;
      }
      setState(() => _step = 2);
    } else {
      if (_password.text.length < 6) {
        showSnack(context, '6 caractères minimum', error: true);
        return;
      }
      setState(() => _loading = true);
      await Future<void>.delayed(const Duration(milliseconds: 700));
      if (!mounted) return;
      setState(() => _loading = false);
      Navigator.of(context).pop();
      showSnack(context, 'Mot de passe réinitialisé. Connectez-vous.', success: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Mot de passe oublié ?'))),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppCard(
              gradient: AppColors.brandGradient,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.lock_reset_rounded, color: Colors.white, size: 32),
                  const SizedBox(height: 10),
                  const Text(
                    'Récupérez votre accès',
                    style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _step == 0
                        ? 'Indiquez le numéro associé à votre compte EliP.'
                        : (_step == 1 ? 'Saisissez le code reçu pour vérifier votre identité.' : 'Choisissez un nouveau mot de passe sécurisé.'),
                    style: const TextStyle(color: Colors.white70, fontSize: 11.5, height: 1.4),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            if (_step == 0)
              AppTextField(
                label: context.tr('Numéro de téléphone'),
                controller: _phone,
                icon: Icons.phone_iphone_rounded,
                keyboardType: TextInputType.phone,
                hint: '+229 97 00 00 00',
              )
            else if (_step == 1)
              AppTextField(
                label: context.tr('Code de vérification'),
                controller: _code,
                icon: Icons.password_rounded,
                keyboardType: TextInputType.number,
                hint: '123456',
              )
            else
              AppTextField(
                label: 'Nouveau mot de passe',
                controller: _password,
                icon: Icons.lock_outline_rounded,
                obscure: true,
              ),
            const SizedBox(height: 18),
            PrimaryButton(
              label: _step == 2 ? 'Réinitialiser' : context.tr('Continuer'),
              loading: _loading,
              onPressed: _next,
            ),
          ],
        ),
      ),
    );
  }
}
