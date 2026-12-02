import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/ui_helpers.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/ui.dart';
import '../../models/poster.dart';
import '../../models/proof.dart';
import '../../models/user.dart';
import '../../core/config/env.dart';
import '../../providers/app_data_provider.dart';
import '../../services/media_service.dart';
import '../../widgets/app_card.dart';
import '../../widgets/buttons.dart';
import '../../widgets/gradient_header.dart';

class PhysicalProofScreen extends StatefulWidget {
  const PhysicalProofScreen({super.key, required this.poster});

  final Poster poster;

  @override
  State<PhysicalProofScreen> createState() => _PhysicalProofScreenState();
}

class _PhysicalProofScreenState extends State<PhysicalProofScreen> {
  bool _loading = false;

  Future<void> _capture(
    ProofKind slot, {
    required MediaSource source,
  }) async {
    final AppDataProvider data = context.read<AppDataProvider>();
    final PickedMedia? media = await MediaService.pickImage(source: source);
    if (media == null) {
      final String? error = MediaService.lastError;
      if (error != null && mounted) showSnack(context, error, error: true);
      return;
    }
    setState(() => _loading = true);
    await MediaService.upload(
      media,
      bucket: Env.bucketProofs,
      folder: 'proofs/physique',
      ownerId: data.currentMember?.id,
    );
    final String? error = await data.submitPhysicalProof(
      poster: widget.poster,
      slot: slot,
      captureName: media.name,
      geoTag: 'Cotonou — 6.3654, 2.4183',
      captureUrl: media.remoteUrl,
      storagePath: 'proofs/physique/${data.currentMember?.id ?? 'anonyme'}/${media.name}',
    );
    if (!mounted) return;
    setState(() => _loading = false);
    if (error != null) {
      showSnack(context, error, error: true);
      return;
    }
    showSnack(
      context,
      'Preuve ${slot.shortLabel} envoyée — en vérification'
      '${media.remoteUrl.isEmpty ? '' : ' · photo synchronisée'}',
      success: true,
    );
  }

  ProofKind? _nextSlot(List<ProofKind> done) {
    for (final ProofKind k in ProofKind.values) {
      if (k.isPhysical && !done.contains(k)) return k;
    }
    return null;
  }

  Future<void> _openSlot(ProofKind slot, {MediaSource? preset}) async {
    MediaSource? source = preset;
    if (source == null) {
      source = await showModalBottomSheet<MediaSource>(
        context: context,
        showDragHandle: true,
        builder: (BuildContext ctx) {
          return SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Preuve ${slot.label}',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.photo_camera_rounded, color: AppColors.primary),
                  title: const Text('Prendre une photo', style: TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: const Text('Appareil photo natif · horodatage automatique'),
                  onTap: () => Navigator.of(ctx).pop(MediaSource.camera),
                ),
                ListTile(
                  leading: const Icon(Icons.photo_library_rounded, color: AppColors.orange),
                  title: const Text('Choisir une capture', style: TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: const Text('Depuis la galerie du téléphone'),
                  onTap: () => Navigator.of(ctx).pop(MediaSource.gallery),
                ),
                const SizedBox(height: 10),
              ],
            ),
          );
        },
      );
    }
    if (source == null) return;
    await _capture(slot, source: source);
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final AppDataProvider data = context.watch<AppDataProvider>();
    final List<ProofKind> done = data.physicalSlotsSubmitted(widget.poster);
    final int validated = done.length;

    return Scaffold(
      body: Column(
        children: [
          GradientHeader(
            title: 'Soumettre mes preuves du jour',
            subtitle: widget.poster.title,
            onBack: () => Navigator.of(context).pop(),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              children: [
                Text(
                  'Affiche physique collée sur ${data.currentMember?.support.shortLabel.toLowerCase() ?? 'véhicule'}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  height: 150,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    gradient: LinearGradient(
                      colors: [alpha(AppColors.primary, 0.85), alpha(AppColors.primaryDark, 0.95)],
                    ),
                  ),
                  child: Stack(
                    children: [
                      Positioned(
                        right: 16,
                        bottom: 14,
                        child: Icon(Icons.local_taxi_rounded, size: 86, color: alpha(Colors.white, 0.28)),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: alpha(Colors.white, 0.2),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Text(
                                'APERÇU PHOTO — AFFICHE SUR VÉHICULE',
                                style: TextStyle(color: Colors.white, fontSize: 8.5, fontWeight: FontWeight.w800),
                              ),
                            ),
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: const [
                                  Text(
                                    'Offre promo',
                                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: AppColors.orange),
                                  ),
                                  Text(
                                    '20%',
                                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.orange),
                                  ),
                                  Text(
                                    'SUR COURSE',
                                    style: TextStyle(fontSize: 7, fontWeight: FontWeight.w800, color: AppColors.textSecondary),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      Positioned(
                        right: 12,
                        top: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: alpha(Colors.white, 0.9),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'Photo prise • ${Fmt.time(DateTime.now())}',
                            style: const TextStyle(fontSize: 8.5, fontWeight: FontWeight.w800, color: AppColors.primary),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Preuves du jour — 3 créneaux',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                ...ProofKind.values.where((ProofKind k) => k.isPhysical).map((ProofKind slot) {
                  final bool validatedSlot = done.contains(slot);
                  return AppCard(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(12),
                    onTap: validatedSlot ? null : () => _openSlot(slot),
                    child: Row(
                      children: [
                        Container(
                          height: 38,
                          width: 38,
                          decoration: BoxDecoration(
                            color: validatedSlot ? alpha(AppColors.success, 0.14) : alpha(AppColors.orange, 0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            validatedSlot ? Icons.check_rounded : Icons.schedule_rounded,
                            size: 20,
                            color: validatedSlot ? AppColors.success : AppColors.orange,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                slot.label,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                validatedSlot
                                    ? 'Photo envoyée • en vérification'
                                    : 'En attente • à réaliser (${slot.window})',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                  color: validatedSlot ? AppColors.success : AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (!validatedSlot)
                          const Icon(Icons.add_a_photo_rounded, size: 18, color: AppColors.orange)
                        else
                          const StatusChip(label: 'Envoyée', color: AppColors.success),
                      ],
                    ),
                  );
                }),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Expanded(
                      child: PrimaryButton(
                        label: context.tr('Prendre photo'),
                        icon: Icons.photo_camera_rounded,
                        variant: ButtonVariant.ghost,
                        height: 46,
                        fontSize: 12.5,
                        onPressed: () {
                          final ProofKind? next = _nextSlot(done);
                          if (next == null) {
                            showSnack(context, 'Les 3 preuves du jour sont déjà envoyées', success: true);
                          } else {
                            _openSlot(next, preset: MediaSource.camera);
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: PrimaryButton(
                        label: context.tr('Choisir capture'),
                        icon: Icons.photo_library_rounded,
                        variant: ButtonVariant.orange,
                        height: 46,
                        fontSize: 12.5,
                        loading: _loading,
                        onPressed: () {
                          final ProofKind? next = _nextSlot(done);
                          if (next == null) {
                            showSnack(context, 'Les 3 preuves du jour sont déjà envoyées', success: true);
                          } else {
                            _openSlot(next);
                          }
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                AppCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Text(
                            context.tr('Progression'),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '$validated/3',
                            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: AppColors.primary),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: validated / 3,
                          minHeight: 9,
                          backgroundColor: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                AppCard(
                  padding: const EdgeInsets.all(14),
                  gradient: LinearGradient(
                    colors: [alpha(AppColors.orange, 0.14), alpha(AppColors.orange, 0.05)],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.payments_rounded, size: 18, color: AppColors.orange),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text.rich(
                              TextSpan(
                                text: 'Gain du jour : ',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                                ),
                                children: [
                                  TextSpan(
                                    text: '${data.settings.physicalDailyRate.round()} FCFA si 3 preuves validées',
                                    style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.orangeDark),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      const Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.warning_amber_rounded, size: 14, color: AppColors.orange),
                          SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Si 1 preuve manque : pas de paiement pour la journée.',
                              style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: AppColors.orangeDark),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                InfoBanner(
                  message: 'Bonus fidélité : +${data.settings.loyaltyBonus.round()} FCFA après ${data.settings.loyaltyDays} jours consécutifs sur la même affiche physique.',
                  color: AppColors.success,
                  icon: Icons.emoji_events_rounded,
                ),
                const SizedBox(height: 10),
                Center(
                  child: Text(
                    'Les preuves sont vérifiées manuellement pour validation',
                    style: TextStyle(fontSize: 9.5, color: alpha(AppColors.textSecondary, 0.85)),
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
