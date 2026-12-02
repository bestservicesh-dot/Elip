import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/ui_helpers.dart';
import '../../core/utils/ui.dart';
import '../../providers/app_data_provider.dart';
import '../../services/media_service.dart';
import '../../widgets/buttons.dart';
import '../../widgets/inputs.dart';
import '../../widgets/media_picker_field.dart';

class RegisterCompanyScreen extends StatefulWidget {
  const RegisterCompanyScreen({super.key});

  @override
  State<RegisterCompanyScreen> createState() => _RegisterCompanyScreenState();
}

class _RegisterCompanyScreenState extends State<RegisterCompanyScreen> {
  final TextEditingController _name = TextEditingController();
  final TextEditingController _rccm = TextEditingController();
  final TextEditingController _ifu = TextEditingController();
  final TextEditingController _manager = TextEditingController();
  final TextEditingController _phone = TextEditingController(text: '+229 ');
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  String _sector = 'Agroalimentaire';
  bool _cgu = false;
  PickedMedia? _logoMedia;
  bool _loading = false;

  static const List<String> _sectors = [
    'Agroalimentaire',
    'Restauration',
    'Commerce / Mode',
    'Services',
    'Énergie solaire',
    'Supermarché bio',
    'Télécoms',
    'Éducation',
    'Tourisme',
    'Autre',
  ];

  @override
  void dispose() {
    for (final TextEditingController c in [_name, _rccm, _ifu, _manager, _phone, _email, _password]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (_name.text.trim().isEmpty || _rccm.text.trim().isEmpty) {
      showSnack(context, 'Nom de l’entreprise et RCCM obligatoires', error: true);
      return;
    }
    if (_email.text.trim().isEmpty || !_email.text.contains('@')) {
      showSnack(context, 'Email professionnel invalide', error: true);
      return;
    }
    if (!_cgu) {
      showSnack(context, 'Veuillez accepter les conditions', error: true);
      return;
    }
    setState(() => _loading = true);
    final String? error = await context.read<AppDataProvider>().registerCompany(
          name: _name.text.trim(),
          rccm: _rccm.text.trim(),
          ifu: _ifu.text.trim(),
          sector: _sector,
          manager: _manager.text.trim(),
          phone: _phone.text.trim(),
          email: _email.text.trim(),
          password: _password.text,
          logoUrl: _logoMedia?.remoteUrl ?? '',
        );
    if (!mounted) return;
    setState(() => _loading = false);
    if (error != null) {
      showSnack(context, error, error: true);
      return;
    }
    Navigator.of(context).popUntil((Route<dynamic> route) => route.isFirst);
    showSnack(context, 'Compte entreprise créé — en attente de validation', success: true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Compte entreprise')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 8, 22, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: AppColors.brandGradient,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: [
                  Container(
                    height: 44,
                    width: 44,
                    decoration: BoxDecoration(color: alpha(Colors.white, 0.18), borderRadius: BorderRadius.circular(12)),
                    child: const Icon(Icons.business_rounded, color: Colors.white),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Faites connaître votre marque',
                          style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w900),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Des centaines de membres diffusent vos affiches chaque jour.',
                          style: TextStyle(color: Colors.white70, fontSize: 10.5, height: 1.35),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            AppTextField(
              label: "Nom de l'entreprise",
              controller: _name,
              icon: Icons.business_center_rounded,
              textCapitalization: TextCapitalization.words,
              hint: 'NatureFit SARL',
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: AppTextField(
                    label: 'RCCM',
                    controller: _rccm,
                    icon: Icons.description_outlined,
                    hint: 'RB/COT/24 B 1245',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: AppTextField(
                    label: 'IFU',
                    controller: _ifu,
                    icon: Icons.pin_outlined,
                    keyboardType: TextInputType.number,
                    hint: '3202412345678',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            AppDropdown<String>(
              label: 'Secteur d’activité',
              value: _sector,
              items: _sectors,
              icon: Icons.category_outlined,
              onChanged: (String v) => setState(() => _sector = v),
            ),
            const SizedBox(height: 12),
            AppTextField(
              label: 'Responsable',
              controller: _manager,
              icon: Icons.person_outline_rounded,
              textCapitalization: TextCapitalization.words,
              hint: 'Nom du responsable',
            ),
            const SizedBox(height: 12),
            AppTextField(
              label: context.tr('Numéro de téléphone'),
              controller: _phone,
              icon: Icons.phone_iphone_rounded,
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 12),
            AppTextField(
              label: 'Email professionnel',
              controller: _email,
              icon: Icons.alternate_email_rounded,
              keyboardType: TextInputType.emailAddress,
              hint: 'contact@entreprise.bj',
            ),
            const SizedBox(height: 12),
            AppTextField(
              label: context.tr('Mot de passe'),
              controller: _password,
              icon: Icons.lock_outline_rounded,
              obscure: true,
            ),
            const SizedBox(height: 12),
            MediaPickerField(
              label: 'Logo de l’entreprise',
              value: _logoMedia,
              folder: 'logos',
              bucket: 'posters',
              ownerId: _email.text.trim(),
              allowDocument: true,
              aspectRatio: 2.6,
              hint: 'PNG ou JPG carré de préférence — affiché dans le dashboard et les factures.',
              onChanged: (PickedMedia? media) {
                setState(() => _logoMedia = media);
              },
            ),
            const SizedBox(height: 14),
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
                        'J’accepte les conditions générales entreprises, la facturation à 3 FCFA / vue validée et la politique de confidentialité EliP.',
                        style: TextStyle(fontSize: 11.5, height: 1.4, color: AppColors.textSecondary, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            PrimaryButton(
              label: 'Créer mon compte entreprise',
              icon: Icons.check_circle_rounded,
              loading: _loading,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
