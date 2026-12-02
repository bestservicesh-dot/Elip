import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/ui_helpers.dart';
import '../../core/utils/ui.dart';
import '../../models/user.dart';
import '../../models/wallet.dart';
import '../../providers/app_data_provider.dart';
import '../../services/media_service.dart';
import '../../widgets/app_card.dart';
import '../../widgets/buttons.dart';
import '../../widgets/inputs.dart';
import '../../widgets/media_picker_field.dart';

class RegisterMemberScreen extends StatefulWidget {
  const RegisterMemberScreen({super.key});

  @override
  State<RegisterMemberScreen> createState() => _RegisterMemberScreenState();
}

class _RegisterMemberScreenState extends State<RegisterMemberScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _firstName = TextEditingController();
  final TextEditingController _lastName = TextEditingController();
  final TextEditingController _phone = TextEditingController(text: '+229 ');
  final TextEditingController _password = TextEditingController();
  final TextEditingController _city = TextEditingController(text: 'Cotonou');
  final TextEditingController _identity = TextEditingController();
  final TextEditingController _sponsor = TextEditingController();

  int _step = 0;
  SupportType _support = SupportType.moto;
  PaymentNetwork _payout = PaymentNetwork.mtn;
  bool _idUploaded = false;
  bool _selfieUploaded = false;
  PickedMedia? _idMedia;
  PickedMedia? _selfieMedia;
  bool _cgu = false;
  bool _loading = false;

  @override
  void dispose() {
    for (final TextEditingController c in [_firstName, _lastName, _phone, _password, _city, _identity, _sponsor]) {
      c.dispose();
    }
    super.dispose();
  }

  bool _validateStepOne() {
    if (_firstName.text.trim().isEmpty || _lastName.text.trim().isEmpty) {
      showSnack(context, 'Nom et prénom obligatoires', error: true);
      return false;
    }
    if (_phone.text.replaceAll(RegExp(r'[^0-9]'), '').length < 8) {
      showSnack(context, 'Numéro de téléphone invalide', error: true);
      return false;
    }
    if (_password.text.length < 6) {
      showSnack(context, 'Mot de passe : 6 caractères minimum', error: true);
      return false;
    }
    return true;
  }

  Future<void> _submit() async {
    if (!_idUploaded) {
      showSnack(context, 'Ajoutez la photo de votre pièce d’identité (KYC)', error: true);
      return;
    }
    if (!_selfieUploaded) {
      showSnack(context, 'Ajoutez le selfie de vérification (KYC)', error: true);
      return;
    }
    if (!_cgu) {
      showSnack(context, 'Veuillez accepter les conditions d’utilisation', error: true);
      return;
    }
    setState(() => _loading = true);
    final AppDataProvider data = context.read<AppDataProvider>();
    final String? error = await data.registerMember(
      firstName: _firstName.text.trim(),
      lastName: _lastName.text.trim(),
      phone: _phone.text.trim(),
      password: _password.text,
      support: _support,
      payout: _payout,
      city: _city.text.trim(),
      identityNumber: _identity.text.trim(),
      sponsorCode: _sponsor.text.trim(),
      avatarUrl: _selfieMedia?.remoteUrl ?? '',
      identityUrl: _idMedia?.remoteUrl ?? '',
    );
    if (!mounted) return;
    setState(() => _loading = false);
    if (error != null) {
      showSnack(context, error, error: true);
      return;
    }
    Navigator.of(context).popUntil((Route<dynamic> route) => route.isFirst);
    showSnack(context, 'Compte créé ! Bonus de bienvenue : 500 FCFA', success: true);
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('Créer un compte')),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () {
            if (_step > 0) {
              setState(() => _step--);
            } else {
              Navigator.of(context).pop();
            }
          },
        ),
      ),
      body: Form(
        key: _formKey,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 0, 22, 6),
              child: Column(
                children: [
                  Row(
                    children: List<Widget>.generate(3, (int i) {
                      final bool done = i <= _step;
                      return Expanded(
                        child: Container(
                          margin: EdgeInsets.only(right: i == 2 ? 0 : 8),
                          height: 6,
                          decoration: BoxDecoration(
                            color: done ? AppColors.primary : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      _step == 0
                          ? 'Étape 1/3 — Informations personnelles'
                          : (_step == 1 ? 'Étape 2/3 — Support & vérification KYC' : 'Étape 3/3 — Paiement & conditions'),
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.primary),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(22, 12, 22, 22),
                child: _step == 0
                    ? _stepOne(isDark)
                    : (_step == 1 ? _stepTwo(isDark) : _stepThree(isDark)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 0, 22, 18),
              child: Row(
                children: [
                  if (_step > 0)
                    Expanded(
                      child: PrimaryButton(
                        label: context.tr('Retour'),
                        variant: ButtonVariant.ghost,
                        onPressed: () => setState(() => _step--),
                      ),
                    ),
                  if (_step > 0) const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: PrimaryButton(
                      label: _step == 2 ? "S'inscrire" : context.tr('Continuer'),
                      icon: _step == 2 ? Icons.check_circle_rounded : Icons.arrow_forward_rounded,
                      loading: _loading,
                      onPressed: () {
                        if (_step == 0) {
                          if (_validateStepOne()) setState(() => _step = 1);
                        } else if (_step == 1) {
                          setState(() => _step = 2);
                        } else {
                          _submit();
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stepOne(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppTextField(
          label: context.tr('Prénom'),
          controller: _firstName,
          icon: Icons.person_outline_rounded,
          textCapitalization: TextCapitalization.words,
          hint: 'Amadou',
        ),
        const SizedBox(height: 12),
        AppTextField(
          label: context.tr('Nom'),
          controller: _lastName,
          icon: Icons.badge_outlined,
          textCapitalization: TextCapitalization.words,
          hint: 'Djossou',
        ),
        const SizedBox(height: 12),
        AppTextField(
          label: context.tr('Numéro de téléphone'),
          controller: _phone,
          icon: Icons.phone_iphone_rounded,
          keyboardType: TextInputType.phone,
          hint: '+229 97 00 00 00',
        ),
        const SizedBox(height: 12),
        AppTextField(
          label: context.tr('Ville'),
          controller: _city,
          icon: Icons.location_city_rounded,
          textCapitalization: TextCapitalization.words,
        ),
        const SizedBox(height: 12),
        AppTextField(
          label: context.tr('Mot de passe'),
          controller: _password,
          icon: Icons.lock_outline_rounded,
          obscure: true,
          hint: '6 caractères minimum',
        ),
        const SizedBox(height: 14),
        InfoBanner(
          message: 'Votre numéro sert à recevoir vos paiements Mobile Money et vos notifications EliP.',
          color: AppColors.info,
        ),
      ],
    );
  }

  Widget _stepTwo(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.tr('Type de support'),
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: SupportType.values.map((SupportType s) {
            final bool selected = _support == s;
            final IconData icon = switch (s) {
              SupportType.vehicle => Icons.local_taxi_rounded,
              SupportType.moto => Icons.two_wheeler_rounded,
              SupportType.wall => Icons.wallpaper_rounded,
              SupportType.house => Icons.home_rounded,
              SupportType.shop => Icons.storefront_rounded,
              SupportType.social => Icons.share_rounded,
            };
            return GestureDetector(
              onTap: () => setState(() => _support = s),
              child: Container(
                width: (MediaQuery.sizeOf(context).width - 44 - 10) / 2,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: selected ? alpha(AppColors.primary, 0.10) : (isDark ? AppColors.darkCard : Colors.white),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: selected ? AppColors.primary : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
                    width: selected ? 1.8 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(icon, size: 20, color: selected ? AppColors.primary : AppColors.textSecondary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        s.shortLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: selected
                              ? AppColors.primary
                              : (isDark ? AppColors.textPrimaryDark : AppColors.textPrimary),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 18),
        AppTextField(
          label: '${context.tr('Preuve d’identité')} (CIP / Passeport)',
          controller: _identity,
          icon: Icons.credit_card_rounded,
          hint: 'Numéro de la pièce',
        ),
        const SizedBox(height: 12),
        MediaPickerField(
          label: 'Photo de la pièce d’identité',
          value: _idMedia,
          folder: 'kyc',
          bucket: 'kyc',
          ownerId: _phone.text.trim(),
          allowDocument: true,
          aspectRatio: 2.2,
          hint: 'Recto / verso lisible — envoyé de façon sécurisée sur Supabase Storage.',
          onChanged: (PickedMedia? media) {
            setState(() {
              _idMedia = media;
              _idUploaded = media != null;
            });
          },
        ),
        const SizedBox(height: 12),
        MediaPickerField(
          label: 'Selfie de vérification (KYC)',
          value: _selfieMedia,
          folder: 'avatars',
          bucket: 'avatars',
          ownerId: _phone.text.trim(),
          allowDocument: false,
          aspectRatio: 2.2,
          hint: 'Visage bien éclairé, sans lunettes.',
          onChanged: (PickedMedia? media) {
            setState(() {
              _selfieMedia = media;
              _selfieUploaded = media != null;
            });
          },
        ),
      ],
    );
  }

  Widget _stepThree(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.tr('Moyen de paiement'),
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Réseau utilisé pour recevoir vos retraits',
          style: TextStyle(fontSize: 11, color: AppColors.textSecondary, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 10),
        NetworkPicker(
          networks: context.watch<AppDataProvider>().settings.activeNetworks,
          selected: _payout,
          onChanged: (PaymentNetwork n) => setState(() => _payout = n),
        ),
        const SizedBox(height: 16),
        AppTextField(
          label: 'Code de parrainage (optionnel)',
          controller: _sponsor,
          icon: Icons.card_giftcard_rounded,
          hint: 'ELIP-XXXXXX',
        ),
        const SizedBox(height: 14),
        InfoBanner(
          message: 'Parrainez vos amis : vous recevez 5 % de leurs gains, à vie.',
          color: AppColors.orange,
          icon: Icons.people_alt_rounded,
        ),
        const SizedBox(height: 16),
        GestureDetector(
          onTap: () => setState(() => _cgu = !_cgu),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Checkbox(
                value: _cgu,
                onChanged: (bool? v) => setState(() => _cgu = v ?? false),
                activeColor: AppColors.primary,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              const Expanded(
                child: Padding(
                  padding: EdgeInsets.only(top: 12),
                  child: Text(
                    'J’accepte les conditions d’utilisation, la politique de confidentialité et je certifie l’exactitude de mes informations.',
                    style: TextStyle(fontSize: 11.5, height: 1.4, color: AppColors.textSecondary, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
