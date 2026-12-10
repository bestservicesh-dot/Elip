import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../core/config/env.dart';
import 'backend/elip_backend.dart';

/// Origine d'un média choisi par l'utilisateur.
enum MediaSource { camera, gallery, document }

extension MediaSourceX on MediaSource {
  String get label => switch (this) {
        MediaSource.camera => 'Prendre une photo',
        MediaSource.gallery => 'Choisir dans la galerie',
        MediaSource.document => 'Choisir un fichier (PDF, image, vidéo)',
      };

  IconData get icon => switch (this) {
        MediaSource.camera => Icons.camera_alt_rounded,
        MediaSource.gallery => Icons.photo_library_rounded,
        MediaSource.document => Icons.upload_file_rounded,
      };
}

/// Média sélectionné (photo caméra, galerie ou fichier PDF/vidéo).
class PickedMedia {
  PickedMedia({
    required this.name,
    required this.bytes,
    this.path = '',
    this.mimeType = '',
    this.source = MediaSource.gallery,
  });

  final String name;
  final Uint8List bytes;
  final String path;
  final String mimeType;
  final MediaSource source;

  /// URL Storage une fois envoyée (vide tant que l'envoi n'a pas abouti).
  String remoteUrl = '';

  bool get isEmpty => bytes.isEmpty;

  bool get isImage =>
      mimeType.startsWith('image/') ||
      <String>['jpg', 'jpeg', 'png', 'webp', 'heic'].contains(extension);

  bool get isPdf => extension == 'pdf';

  bool get isVideo =>
      mimeType.startsWith('video/') ||
      <String>['mp4', 'mov', 'webm', 'mkv'].contains(extension);

  String get extension {
    final int dot = name.lastIndexOf('.');
    return dot == -1 ? '' : name.substring(dot + 1).toLowerCase();
  }

  String get sizeLabel {
    final double kb = bytes.length / 1024;
    if (kb < 1024) return '${kb.toStringAsFixed(0)} Ko';
    return '${(kb / 1024).toStringAsFixed(1)} Mo';
  }

  /// Aperçu mémoire (aucun accès réseau nécessaire).
  ImageProvider? get imageProvider => isImage ? MemoryImage(bytes) : null;

  /// Extrait simplifié pour l'anti-doublon (premiers 4 Ko + taille).
  String get fingerprint =>
      '${bytes.length}:${bytes.take(64).fold<int>(7, (int a, int b) => (a * 31 + b) & 0x7fffffff)}';
}

/// Service de capture / sélection de médias + envoi Supabase Storage.
class MediaService {
  MediaService._();

  static final ImagePicker _picker = ImagePicker();

  static String? lastError;

  /// Sélectionne une image depuis la caméra ou la galerie native.
  static Future<PickedMedia?> pickImage({
    MediaSource source = MediaSource.gallery,
    int maxWidth = 1600,
    int imageQuality = 82,
  }) async {
    lastError = null;
    try {
      final XFile? file = await _picker.pickImage(
        source: source == MediaSource.camera ? ImageSource.camera : ImageSource.gallery,
        maxWidth: maxWidth.toDouble(),
        imageQuality: imageQuality,
        preferredCameraDevice: CameraDevice.rear,
      );
      if (file == null) return null;
      final Uint8List bytes = await file.readAsBytes();
      return PickedMedia(
        name: file.name.isEmpty ? 'photo_${DateTime.now().millisecondsSinceEpoch}.jpg' : file.name,
        bytes: bytes,
        path: file.path,
        mimeType: file.mimeType ?? _mimeForPath(file.path, 'image/jpeg'),
        source: source,
      );
    } catch (error) {
      lastError = 'Caméra / galerie indisponible sur cet appareil : $error';
      return null;
    }
  }

  /// Sélectionne un fichier (PDF, image ou vidéo) pour un visuel de campagne.
  static Future<PickedMedia?> pickDocument() async {
    lastError = null;
    try {
      final FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: <String>['pdf', 'jpg', 'jpeg', 'png', 'webp', 'mp4', 'mov'],
        withData: true,
      );
      if (result == null || result.files.isEmpty) return null;
      final PlatformFile file = result.files.first;
      final Uint8List? bytes = file.bytes;
      if (bytes == null) {
        lastError = 'Lecture du fichier impossible.';
        return null;
      }
      return PickedMedia(
        name: file.name,
        bytes: bytes,
        path: file.path ?? '',
        mimeType: _mimeForPath(file.name, 'application/octet-stream'),
        source: MediaSource.document,
      );
    } catch (error) {
      lastError = 'Sélection de fichier indisponible : $error';
      return null;
    }
  }

  static String _mimeForPath(String path, String fallback) {
    final String ext = path.contains('.') ? path.split('.').last.toLowerCase() : '';
    return switch (ext) {
      'pdf' => 'application/pdf',
      'png' => 'image/png',
      'webp' => 'image/webp',
      'jpg' || 'jpeg' => 'image/jpeg',
      'mp4' => 'video/mp4',
      'mov' => 'video/quicktime',
      _ => fallback,
    };
  }

  /// Envoie le média sur Supabase Storage.
  ///
  /// En mode démonstration, aucun envoi n'a lieu : la méthode renvoie une chaîne
  /// vide et le fichier reste référencé localement (`PickedMedia.path`).
  static Future<String> upload(
    PickedMedia media, {
    required String bucket,
    required String folder,
    String? ownerId,
  }) async {
    if (media.bytes.isEmpty) return '';
    if (media.bytes.length > Env.maxUploadBytes) {
      lastError = 'Fichier trop lourd (8 Mo maximum).';
      return '';
    }
    final String path = storagePath(
      folder: folder,
      fileName: media.name,
      ownerId: ownerId,
    );
    final String? url = await ElipBackend.instance.uploadMedia(
      bucket: bucket,
      path: path,
      bytes: media.bytes,
      contentType: media.mimeType.isEmpty ? 'image/jpeg' : media.mimeType,
    );
    media.remoteUrl = url ?? '';
    return media.remoteUrl;
  }

  /// Chemin Storage normalisé : `dossier/uid/1699999999-nom.jpg`.
  static String storagePath({
    required String folder,
    required String fileName,
    String? ownerId,
    DateTime? at,
  }) {
    final DateTime stamp = at ?? DateTime.now();
    final String safeName =
        fileName.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_').toLowerCase();
    final String owner = (ownerId == null || ownerId.isEmpty) ? 'anonyme' : ownerId;
    final String normalizedOwner = owner.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '');
    return '$folder/$normalizedOwner/${stamp.millisecondsSinceEpoch}-$safeName';
  }
}
