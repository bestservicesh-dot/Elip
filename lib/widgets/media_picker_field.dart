import 'package:flutter/material.dart';

import '../core/l10n/app_l10n.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/ui_helpers.dart';
import '../core/utils/ui.dart';
import '../services/media_service.dart';
import 'app_card.dart';
import 'buttons.dart';

/// Champ de sélection de média (caméra native, galerie ou fichier PDF/vidéo).
///
/// Le fichier est envoyé sur Supabase Storage dès qu'il est choisi ; en mode
/// démonstration il reste local et un badge l'indique clairement.
class MediaPickerField extends StatefulWidget {
  const MediaPickerField({
    super.key,
    required this.label,
    required this.onChanged,
    this.hint = '',
    this.value,
    this.folder = 'proofs',
    this.bucket = 'proofs',
    this.ownerId,
    this.allowDocument = false,
    this.allowCamera = true,
    this.aspectRatio = 16 / 9,
    this.required = false,
    this.maxWidth = 1600,
  });

  final String label;
  final String hint;
  final PickedMedia? value;
  final ValueChanged<PickedMedia?> onChanged;
  final String folder;
  final String bucket;
  final String? ownerId;
  final bool allowDocument;
  final bool allowCamera;
  final double aspectRatio;
  final bool required;
  final int maxWidth;

  @override
  State<MediaPickerField> createState() => _MediaPickerFieldState();
}

class _MediaPickerFieldState extends State<MediaPickerField> {
  PickedMedia? _media;
  bool _uploading = false;

  @override
  void initState() {
    super.initState();
    _media = widget.value;
  }

  @override
  void didUpdateWidget(covariant MediaPickerField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != oldWidget.value) {
      _media = widget.value;
    }
  }

  Future<void> _chooseSource() async {
    final MediaSource? source = await showModalBottomSheet<MediaSource>(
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
                    widget.label,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              if (widget.allowCamera)
                ListTile(
                  leading: const Icon(Icons.camera_alt_rounded, color: AppColors.primary),
                  title: const Text('Prendre une photo', style: TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: const Text('Appareil photo natif du téléphone'),
                  onTap: () => Navigator.of(ctx).pop(MediaSource.camera),
                ),
              ListTile(
                leading: const Icon(Icons.photo_library_rounded, color: AppColors.orange),
                title: const Text('Choisir dans la galerie', style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: const Text('Photos et captures d’écran existantes'),
                onTap: () => Navigator.of(ctx).pop(MediaSource.gallery),
              ),
              if (widget.allowDocument)
                ListTile(
                  leading: const Icon(Icons.upload_file_rounded, color: AppColors.success),
                  title: const Text('Choisir un fichier', style: TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: const Text('PDF, JPG, PNG ou vidéo MP4'),
                  onTap: () => Navigator.of(ctx).pop(MediaSource.document),
                ),
              const SizedBox(height: 12),
            ],
          ),
        );
      },
    );
    if (source == null) return;
    await _pick(source);
  }

  Future<void> _pick(MediaSource source) async {
    final PickedMedia? media = source == MediaSource.document
        ? await MediaService.pickDocument()
        : await MediaService.pickImage(source: source, maxWidth: widget.maxWidth);
    if (media == null) {
      final String? error = MediaService.lastError;
      if (error != null && mounted) showSnack(context, error, error: true);
      return;
    }
    setState(() {
      _media = media;
      _uploading = true;
    });
    widget.onChanged(media);
    await MediaService.upload(
      media,
      bucket: widget.bucket,
      folder: widget.folder,
      ownerId: widget.ownerId,
    );
    if (!mounted) return;
    setState(() => _uploading = false);
    if (media.remoteUrl.isNotEmpty && mounted) {
      showSnack(context, 'Média envoyé sur Supabase Storage', success: true);
    }
  }

  void _clear() {
    setState(() {
      _media = null;
      _uploading = false;
    });
    widget.onChanged(null);
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final PickedMedia? media = _media;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Text(
              widget.label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
              ),
            ),
            if (widget.required)
              const Text(' *', style: TextStyle(color: AppColors.danger, fontSize: 11.5)),
            const Spacer(),
            if (media != null)
              TextButton.icon(
                onPressed: _clear,
                icon: const Icon(Icons.close_rounded, size: 16),
                label: Text(context.tr('Retirer'), style: const TextStyle(fontSize: 11.5)),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.danger,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: const Size(0, 28),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        AppCard(
          padding: EdgeInsets.zero,
          onTap: _chooseSource,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: media == null ? border : alpha(AppColors.success, 0.5),
                width: media == null ? 1 : 1.4,
              ),
            ),
            child: media == null
                ? _emptyState(isDark)
                : _preview(media),
          ),
        ),
        if (widget.hint.isNotEmpty) ...<Widget>[
          const SizedBox(height: 6),
          Text(
            widget.hint,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
            ),
          ),
        ],
      ],
    );
  }

  Widget _emptyState(bool isDark) {
    return AspectRatio(
      aspectRatio: widget.aspectRatio,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Container(
            height: 46,
            width: 46,
            decoration: BoxDecoration(
              color: alpha(AppColors.primary, 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.add_a_photo_rounded, color: AppColors.primary, size: 22),
          ),
          const SizedBox(height: 8),
          Text(
            widget.allowDocument ? 'Caméra, galerie ou fichier' : 'Caméra ou galerie',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Touchez pour sélectionner',
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _preview(PickedMedia media) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(13),
      child: Stack(
        children: <Widget>[
          if (media.isImage)
            AspectRatio(
              aspectRatio: widget.aspectRatio,
              child: Image.memory(
                media.bytes,
                fit: BoxFit.cover,
                gaplessPlayback: true,
                errorBuilder: (_, __, ___) => AspectRatio(
                  aspectRatio: widget.aspectRatio,
                  child: const ColoredBox(
                    color: AppColors.primary,
                    child: Center(
                      child: Icon(Icons.image_rounded, color: Colors.white, size: 30),
                    ),
                  ),
                ),
              ),
            )
          else
            AspectRatio(
              aspectRatio: widget.aspectRatio,
              child: ColoredBox(
                color: alpha(AppColors.primary, 0.08),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Icon(
                      media.isPdf ? Icons.picture_as_pdf_rounded : Icons.movie_rounded,
                      size: 34,
                      color: AppColors.primary,
                    ),
                    const SizedBox(height: 6),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        media.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Positioned(
            left: 8,
            bottom: 8,
            child: _badge(media),
          ),
          if (_uploading)
            const Positioned(
              right: 8,
              top: 8,
              child: SizedBox(
                height: 18,
                width: 18,
                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
              ),
            ),
        ],
      ),
    );
  }

  Widget _badge(PickedMedia media) {
    final bool uploaded = media.remoteUrl.isNotEmpty;
    final Color color = uploaded ? AppColors.success : AppColors.orange;
    final String text = uploaded ? 'Envoyé · ${media.sizeLabel}' : 'Local · ${media.sizeLabel}';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            uploaded ? Icons.cloud_done_rounded : Icons.phone_iphone_rounded,
            size: 12,
            color: Colors.white,
          ),
          const SizedBox(width: 4),
          Text(
            text,
            style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: Colors.white),
          ),
        ],
      ),
    );
  }
}

/// Petite rangée de raccourcis caméra / galerie réutilisable dans les formulaires.
class MediaQuickActions extends StatelessWidget {
  const MediaQuickActions({
    super.key,
    required this.onCamera,
    required this.onGallery,
    this.onFile,
  });

  final VoidCallback onCamera;
  final VoidCallback onGallery;
  final VoidCallback? onFile;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: PrimaryButton(
            label: 'Caméra',
            icon: Icons.photo_camera_rounded,
            height: 44,
            fontSize: 12,
            variant: ButtonVariant.ghost,
            onPressed: onCamera,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: PrimaryButton(
            label: 'Galerie',
            icon: Icons.photo_library_rounded,
            height: 44,
            fontSize: 12,
            variant: ButtonVariant.orange,
            onPressed: onGallery,
          ),
        ),
        if (onFile != null) ...<Widget>[
          const SizedBox(width: 10),
          Expanded(
            child: PrimaryButton(
              label: 'Fichier',
              icon: Icons.upload_file_rounded,
              height: 44,
              fontSize: 12,
              variant: ButtonVariant.ghost,
              onPressed: onFile!,
            ),
          ),
        ],
      ],
    );
  }
}
