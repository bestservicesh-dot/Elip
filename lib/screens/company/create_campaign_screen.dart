import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/ui_helpers.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/ui.dart';
import '../../models/poster.dart';
import '../../providers/app_data_provider.dart';
import '../../services/media_service.dart';
import '../../widgets/app_card.dart';
import '../../widgets/buttons.dart';
import '../../widgets/inputs.dart';
import '../../widgets/media_picker_field.dart';

class CreateCampaignScreen extends StatefulWidget {
  const CreateCampaignScreen({super.key});

  @override
  State<CreateCampaignScreen> createState() => _CreateCampaignScreenState();
}

class _CreateCampaignScreenState extends State<CreateCampaignScreen> {
  final TextEditingController _title = TextEditingController();
  final TextEditingController _description = TextEditingController();
  final TextEditingController _budget = TextEditingController(text: '50000');
  final TextEditingController _cta = TextEditingController(text: 'En profiter');
  String _category = 'Promotion';
  PosterType _type = PosterType.digital;
  DateTime _start = DateTime.now();
  DateTime _end = DateTime.now().add(const Duration(days: 30));
  bool _visualUploaded = false;
  PickedMedia? _visual;
  bool _loading = false;

  static const List<String> _categories = [
    'Promotion',
    'Restauration',
    'Mode',
    'Services',
    'Supermarché',
    'Éducation',
    'Tourisme',
    'Offre spéciale',
  ];

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _budget.dispose();
    _cta.dispose();
    super.dispose();
  }

  double get _budgetValue => double.tryParse(_budget.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

  Future<void> _pickDate({required bool start}) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: start ? _start : _end,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (BuildContext ctx, Widget? child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(primary: AppColors.primary, onPrimary: Colors.white),
        ),
        child: child ?? const SizedBox.shrink(),
      ),
    );
    if (picked != null) {
      setState(() {
        if (start) {
          _start = picked;
          if (_end.isBefore(_start)) _end = _start.add(const Duration(days: 7));
        } else {
          _end = picked;
        }
      });
    }
  }

  Future<void> _submit() async {
    final AppDataProvider data = context.read<AppDataProvider>();
    if (_title.text.trim().isEmpty) {
      showSnack(context, 'Le titre de l’affiche est obligatoire', error: true);
      return;
    }
    if (!_visualUploaded) {
      showSnack(context, 'Ajoutez le visuel de l’affiche (image, PDF ou vidéo)', error: true);
      return;
    }
    if (_budgetValue < data.settings.minRecharge) {
      showSnack(context, 'Budget minimum : ${Fmt.moneyShort(data.settings.minRecharge)}', error: true);
      return;
    }
    setState(() => _loading = true);
    final String? error = await data.submitCampaign(
      title: _title.text.trim(),
      description: _description.text.trim(),
      budget: _budgetValue,
      startDate: _start,
      endDate: _end,
      type: _type,
      category: _category,
      cta: _cta.text.trim().isEmpty ? 'En savoir plus' : _cta.text.trim(),
      imageUrl: _visual?.remoteUrl ?? '',
    );
    if (!mounted) return;
    setState(() => _loading = false);
    if (error != null) {
      showSnack(context, error, error: true);
      return;
    }
    showSnack(context, 'Affiche soumise — validation sous 24 h', success: true);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final AppDataProvider data = context.watch<AppDataProvider>();
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final double estimatedViews = _budgetValue / data.settings.companyRate;

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Soumettre une affiche'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          MediaPickerField(
            label: 'Visuel de l’affiche',
            value: _visual,
            folder: 'posters',
            bucket: 'posters',
            ownerId: data.currentCompany?.id,
            allowDocument: true,
            allowCamera: true,
            aspectRatio: 16 / 9,
            hint: 'JPG, PNG, PDF ou MP4 — 8 Mo max. Le fichier est envoyé sur Supabase Storage.',
            onChanged: (PickedMedia? media) {
              setState(() {
                _visual = media;
                _visualUploaded = media != null;
              });
            },
          ),
          const SizedBox(height: 12),
          AppTextField(
            label: context.tr('Titre'),
            controller: _title,
            icon: Icons.title_rounded,
            hint: 'Promo Rentrée — Produits Locaux',
          ),
          const SizedBox(height: 12),
          AppTextField(
            label: context.tr('Description'),
            controller: _description,
            icon: Icons.notes_rounded,
            maxLines: 3,
            hint: 'Décrivez l’offre visible sur l’affiche',
          ),
          const SizedBox(height: 12),
          AppDropdown<String>(
            label: 'Catégorie',
            value: _category,
            items: _categories,
            icon: Icons.category_outlined,
            onChanged: (String v) => setState(() => _category = v),
          ),
          const SizedBox(height: 12),
          AppTextField(
            label: 'Appel à l’action (CTA)',
            controller: _cta,
            icon: Icons.touch_app_rounded,
            hint: 'En profiter',
          ),
          const SizedBox(height: 14),
          Text(
            'Type de diffusion',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _typeCard(
                  isDark,
                  PosterType.digital,
                  Icons.smartphone_rounded,
                  'Numérique',
                  '1,5 F / vue membre',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _typeCard(
                  isDark,
                  PosterType.physical,
                  Icons.local_print_shop_rounded,
                  'Physique',
                  '100 F / jour membre',
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _dateCard(context, isDark, 'Date de début', _start, () => _pickDate(start: true)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _dateCard(context, isDark, 'Date de fin', _end, () => _pickDate(start: false)),
              ),
            ],
          ),
          const SizedBox(height: 14),
          AppTextField(
            label: 'Budget de campagne (FCFA)',
            controller: _budget,
            icon: Icons.savings_outlined,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          AppCard(
            padding: const EdgeInsets.all(14),
            gradient: LinearGradient(colors: [alpha(AppColors.primary, 0.10), alpha(AppColors.primary, 0.03)]),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Estimation de diffusion',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '≈ ${Fmt.views(estimatedViews)} vues',
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: AppColors.primary),
                ),
                Text(
                  'Base : ${Fmt.decimal(data.settings.companyRate)} FCFA / vue validée • Budget disponible : ${Fmt.money(data.currentCompany?.balance ?? 0)}',
                  style: const TextStyle(fontSize: 10, height: 1.4, color: AppColors.textSecondary, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          InfoBanner(
            message: 'Votre affiche sera vérifiée par l’équipe EliP (24 h max) avant publication. Le budget est débité à chaque vue validée.',
            color: AppColors.info,
          ),
          const SizedBox(height: 16),
          PrimaryButton(
            label: 'Soumettre à validation',
            icon: Icons.send_rounded,
            loading: _loading,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }

  Widget _typeCard(bool isDark, PosterType type, IconData icon, String label, String subtitle) {
    final bool selected = _type == type;
    return GestureDetector(
      onTap: () => setState(() => _type = type),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected ? alpha(AppColors.primary, 0.10) : (isDark ? AppColors.darkCard : Colors.white),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.primary : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
            width: selected ? 1.8 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 20, color: selected ? AppColors.primary : AppColors.textSecondary),
            const SizedBox(height: 8),
            Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
            Text(
              subtitle,
              style: const TextStyle(fontSize: 9.5, color: AppColors.textSecondary, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dateCard(BuildContext context, bool isDark, String label, DateTime date, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkCard : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(Icons.calendar_today_rounded, size: 14, color: AppColors.primary),
                const SizedBox(width: 6),
                Text(Fmt.date(date), style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
