import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/config/editor_info.dart';
import '../../core/l10n/app_l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/ui_helpers.dart';
import '../../core/utils/ui.dart';
import '../../models/user.dart';
import '../../providers/app_data_provider.dart';
import '../../widgets/buttons.dart';
import '../../widgets/inputs.dart';
import 'forgot_password_screen.dart';
import 'otp_screen.dart';
import 'register_company_screen.dart';
import 'register_member_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _phone = TextEditingController(text: '+229 97 12 34 56');
  final TextEditingController _password = TextEditingController(text: '123456');
  UserRole _role = UserRole.member;
  bool _obscure = true;

  @override
  void dispose() {
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final AppDataProvider data = context.read<AppDataProvider>();
    final String? error = await data.login(
      phone: _phone.text,
      password: _password.text,
      selectedRole: _role,
    );
    if (!mounted) return;
    if (error != null) {
      showSnack(context, error, error: true);
    }
  }

  void _fillDemo(UserRole role) {
    setState(() {
      _role = role;
      switch (role) {
        case UserRole.member:
          _phone.text = '+229 97 12 34 56';
          break;
        case UserRole.company:
          _phone.text = '+229 97 00 11 22';
          break;
        case UserRole.admin:
          _phone.text = '+229 90 00 00 00';
          break;
      }
      _password.text = '123456';
    });
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final AppDataProvider data = context.watch<AppDataProvider>();
    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBg : Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 28),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(child: Image.asset('assets/images/logo.png', height: 96)),
                const SizedBox(height: 6),
                Center(
                  child: Text(
                    context.tr('Connexion'),
                    style: TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.5,
                      color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Center(
                  child: Text(
                    'Accédez à votre espace EliP',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                Text(
                  context.tr('Je suis'),
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: UserRole.values.map((UserRole r) {
                    final bool selected = r == _role;
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: GestureDetector(
                          onTap: () => setState(() => _role = r),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 6),
                            decoration: BoxDecoration(
                              color: selected ? AppColors.primary : (isDark ? AppColors.darkCard : const Color(0xFFF2F5FC)),
                              borderRadius: BorderRadius.circular(13),
                              border: Border.all(
                                color: selected
                                    ? AppColors.primary
                                    : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
                              ),
                            ),
                            child: Column(
                              children: [
                                Icon(
                                  r == UserRole.member
                                      ? Icons.person_rounded
                                      : (r == UserRole.company ? Icons.business_rounded : Icons.shield_rounded),
                                  size: 18,
                                  color: selected ? Colors.white : AppColors.primary,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  r.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    color: selected ? Colors.white : (isDark ? AppColors.textPrimaryDark : AppColors.textPrimary),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 18),
                AppTextField(
                  label: _role == UserRole.company ? 'Téléphone ou email' : context.tr('Numéro de téléphone'),
                  controller: _phone,
                  icon: Icons.phone_iphone_rounded,
                  keyboardType: TextInputType.phone,
                  validator: (String? v) => (v == null || v.trim().length < 6) ? 'Numéro obligatoire' : null,
                ),
                const SizedBox(height: 12),
                AppTextField(
                  label: context.tr('Mot de passe'),
                  controller: _password,
                  icon: Icons.lock_outline_rounded,
                  obscure: _obscure,
                  validator: (String? v) => (v == null || v.length < 4) ? 'Mot de passe trop court' : null,
                  suffixIcon: IconButton(
                    onPressed: () => setState(() => _obscure = !_obscure),
                    icon: Icon(
                      _obscure ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                      size: 19,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => const ForgotPasswordScreen()),
                    ),
                    child: Text(
                      context.tr('Mot de passe oublié ?'),
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.primary),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                PrimaryButton(
                  label: context.tr('Se connecter'),
                  icon: Icons.login_rounded,
                  loading: data.busy,
                  onPressed: _submit,
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: PrimaryButton(
                        label: 'OTP',
                        variant: ButtonVariant.ghost,
                        icon: Icons.sms_rounded,
                        height: 46,
                        fontSize: 13,
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => OtpScreen(phone: _phone.text, role: _role),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: PrimaryButton(
                        label: context.tr('Créer un compte'),
                        variant: ButtonVariant.outline,
                        icon: Icons.person_add_alt_1_rounded,
                        height: 46,
                        fontSize: 13,
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(builder: (_) => const RegisterMemberScreen()),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkCard : const Color(0xFFF7F9FE),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.science_rounded, size: 15, color: AppColors.orange),
                          const SizedBox(width: 6),
                          Text(
                            context.tr('Comptes de démonstration'),
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: UserRole.values.map((UserRole r) {
                          return GestureDetector(
                            onTap: () => _fillDemo(r),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: alpha(AppColors.primary, 0.08),
                                borderRadius: BorderRadius.circular(30),
                              ),
                              child: Text(
                                '${r.label} • ${r == UserRole.member ? '+229 97 12 34 56' : (r == UserRole.company ? '+229 97 00 11 22' : '+229 90 00 00 00')}',
                                style: const TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Mot de passe démo : 123456',
                        style: TextStyle(fontSize: 9.5, color: AppColors.textSecondary, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    const Expanded(child: Divider()),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Text(
                        context.tr('Entreprise'),
                        style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary, fontWeight: FontWeight.w700),
                      ),
                    ),
                    const Expanded(child: Divider()),
                  ],
                ),
                const SizedBox(height: 10),
                PrimaryButton(
                  label: 'Créer un compte entreprise',
                  variant: ButtonVariant.ghost,
                  icon: Icons.business_center_rounded,
                  height: 46,
                  fontSize: 13,
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const RegisterCompanyScreen()),
                  ),
                ),
                const SizedBox(height: 16),
                Center(
                  child: Text(
                    'EliP v${EditorInfo.appVersion} • ${EditorInfo.editorEmail}',
                    style: TextStyle(fontSize: 9.5, color: alpha(AppColors.textSecondary, 0.8)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
