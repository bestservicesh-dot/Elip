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
import '../../widgets/gradient_header.dart';
import '../../widgets/inputs.dart';
import '../../widgets/media_picker_field.dart';
import '../../widgets/poster_visual.dart';

class SubmitProofScreen extends StatefulWidget {
  const SubmitProofScreen({super.key, required this.poster});

  final Poster poster;

  @override
  State<SubmitProofScreen> createState() => _SubmitProofScreenState();
}

class _SubmitProofScreenState extends State<SubmitProofScreen> {
  final TextEditingController _views = TextEditingController(text: '342');
  final TextEditingController _screenshot = TextEditingController();
  String _network = 'WhatsApp';
  bool _captureAdded = false;
  PickedMedia? _capture;
  bool _loading = false;

  static const List<String> _networks = ['WhatsApp', 'Facebook', 'Instagram', 'TikTok', 'Telegram'];

  @override
  void dispose() {
    _views.dispose();
    _screenshot.dispose();
    super.dispose();
  }

  int get _parsedViews => int.tryParse(_views.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

  Future<void> _submit() async {
    final AppDataProvider data = context.read<AppDataProvider>();
    if (!_captureAdded) {
      showSnack(context, 'Ajoutez la capture d’écran de votre statut', error: true);
      return;
    }
    if (_parsedViews < data.settings.minViewsPerProof) {
      showSnack(context, 'Minimum ${data.settings.minViewsPerProof} vues', error: true);
      return;
    }
    setState(() => _loading = true);
    final String? error = await data.submitDigitalProof(
      poster: widget.poster,
      views: _parsedViews,
      network: _network,
      captureName: _screenshot.text.isEmpty ? 'capture_${_network.toLowerCase()}.png' : _screenshot.text,
      captureUrl: _capture?.remoteUrl ?? '',
      storagePath: _capture == null ? '' : 'proofs/${data.currentMember?.id ?? 'anonyme'}/${_capture!.name}',
    );
    if (!mounted) return;
    setState(() => _loading = false);
    if (error != null) {
      showSnack(context, error, error: true);
      return;
    }
    await showDialog<void>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 64,
              width: 64,
              decoration: BoxDecoration(color: alpha(AppColors.success, 0.14), shape: BoxShape.circle),
              child: const Icon(Icons.check_rounded, color: AppColors.success, size: 34),
            ),
            const SizedBox(height: 14),
            const Text(
              'Preuve soumise !',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 6),
            Text(
              'Gain estimé : ${Fmt.money(_parsedViews * data.settings.memberRate)}\nVérification sous 24 h.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12.5, height: 1.4, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: ElevatedButton(
                onPressed: () => Navigator.of(ctx).pop(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('Fermer', style: TextStyle(fontWeight: FontWeight.w800)),
              ),
            ),
          ],
        ),
      ),
    );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final AppDataProvider data = context.watch<AppDataProvider>();
    final int proofsToday = data.proofsTodayForMember(data.currentMember?.id ?? '');
    final double gain = _parsedViews * data.settings.memberRate;

    return Scaffold(
      body: Column(
        children: [
          GradientHeader(
            title: 'Soumission Preuve Numérique',
            subtitle: 'Publiez, capturez, gagnez',
            onBack: () => Navigator.of(context).pop(),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              children: [
                AppCard(
                  gradient: AppColors.brandGradient,
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      const Icon(Icons.share_rounded, color: Colors.white, size: 22),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Publier sur réseaux sociaux',
                              style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w900),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Partagez votre affiche puis soumettez la preuve pour gagner des récompenses',
                              style: TextStyle(color: Colors.white70, fontSize: 10, height: 1.35),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                AppCard(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Affiche numérique à publier',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                                color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                              ),
                            ),
                          ),
                          const StatusChip(label: 'PRÊTE', color: AppColors.success),
                        ],
                      ),
                      const SizedBox(height: 10),
                      PosterVisual(poster: widget.poster, height: 120),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                AppCard(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.image_rounded, size: 16, color: AppColors.primary),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Capture d’écran du statut / post',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                                color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                              ),
                            ),
                          ),
                          if (_captureAdded)
                            const Icon(Icons.visibility_rounded, size: 16, color: AppColors.success),
                        ],
                      ),
                      const SizedBox(height: 10),
                      MediaPickerField(
                        label: 'Capture d’écran du statut / post',
                        value: _capture,
                        folder: 'proofs',
                        bucket: 'proofs',
                        ownerId: data.currentMember?.id,
                        aspectRatio: 16 / 9,
                        hint: 'Caméra ou galerie — la capture doit montrer le nombre de vues.',
                        onChanged: (PickedMedia? media) {
                          setState(() {
                            _capture = media;
                            _captureAdded = media != null;
                            _screenshot.text = media?.name ?? '';
                          });
                          if (media != null) {
                            showSnack(
                              context,
                              'Capture ajoutée — vérification anti-doublon effectuée',
                              success: true,
                            );
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                      AppTextField(
                        label: 'Nombre de vues visibles',
                        controller: _views,
                        icon: Icons.visibility_outlined,
                        keyboardType: TextInputType.number,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        onChanged: (_) => setState(() {}),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Quota : ${data.settings.maxViewsPerProof} vues max • ${proofsToday}/${data.settings.maxSubmissionsPerDay} preuves aujourd’hui',
                              style: const TextStyle(fontSize: 9.5, color: AppColors.textSecondary, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Publier sur',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _networks.map((String n) {
                    final bool selected = n == _network;
                    return GestureDetector(
                      onTap: () => setState(() => _network = n),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                        decoration: BoxDecoration(
                          color: selected ? AppColors.primary : (isDark ? AppColors.darkCard : Colors.white),
                          borderRadius: BorderRadius.circular(30),
                          border: Border.all(
                            color: selected ? AppColors.primary : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
                          ),
                        ),
                        child: Text(
                          n,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: selected ? Colors.white : (isDark ? AppColors.textPrimaryDark : AppColors.textPrimary),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                PrimaryButton(
                  label: 'Soumettre la capture',
                  icon: Icons.upload_rounded,
                  variant: ButtonVariant.orange,
                  loading: _loading,
                  onPressed: _submit,
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [alpha(AppColors.primary, 0.10), alpha(AppColors.primary, 0.03)],
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr('Calcul du gain'),
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.primary),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$_parsedViews vues × ${Fmt.decimal(data.settings.memberRate)} F = ${Fmt.money(gain)}',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.primary),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Taux : ${Fmt.decimal(data.settings.memberRate)} F par vue • Gain crédité après validation (24 h max)',
                        style: const TextStyle(fontSize: 10, color: AppColors.textSecondary, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: (_parsedViews / data.settings.maxViewsPerProof).clamp(0.0, 1.0),
                          minHeight: 8,
                          backgroundColor: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        'Objectif ${data.settings.maxViewsPerProof} vues • ${((_parsedViews / data.settings.maxViewsPerProof) * 100).clamp(0, 100).round()}%',
                        style: const TextStyle(fontSize: 9.5, color: AppColors.textSecondary, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                const InfoBanner(
                  message: 'La preuve sera vérifiée sous 24 h. Le gain est ajouté à votre portefeuille EliP dès validation.',
                  color: AppColors.orange,
                  icon: Icons.info_rounded,
                ),
                const SizedBox(height: 14),
                Center(
                  child: Text(
                    'EliP • Soumission sécurisée • Version 1.0.0',
                    style: TextStyle(fontSize: 9.5, color: alpha(AppColors.textSecondary, 0.8)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
