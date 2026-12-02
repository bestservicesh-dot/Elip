/// Créneau de la triple justification physique.
enum ProofKind { digital, morning, midday, evening }

extension ProofKindX on ProofKind {
  String get label => switch (this) {
        ProofKind.digital => 'Preuve numérique',
        ProofKind.morning => 'Matin 07h–10h',
        ProofKind.midday => 'Midi 12h–14h',
        ProofKind.evening => 'Soir 17h–20h',
      };

  String get shortLabel => switch (this) {
        ProofKind.digital => 'Numérique',
        ProofKind.morning => 'Matin',
        ProofKind.midday => 'Midi',
        ProofKind.evening => 'Soir',
      };

  String get window => switch (this) {
        ProofKind.digital => 'Toute la journée',
        ProofKind.morning => '07:00 – 10:00',
        ProofKind.midday => '12:00 – 14:00',
        ProofKind.evening => '17:00 – 20:00',
      };

  bool get isPhysical => this != ProofKind.digital;
}

enum ProofStatus { pending, approved, rejected }

extension ProofStatusX on ProofStatus {
  String get label => switch (this) {
        ProofStatus.pending => 'En vérification',
        ProofStatus.approved => 'Validée',
        ProofStatus.rejected => 'Rejetée',
      };
}

/// Preuve soumise par un membre (capture d'écran ou photo terrain).
class Proof {
  Proof({
    required this.id,
    required this.posterId,
    required this.posterTitle,
    required this.memberId,
    required this.memberName,
    required this.kind,
    required this.submittedAt,
    this.views = 0,
    this.network = 'WhatsApp',
    this.captureName = 'capture.png',
    this.status = ProofStatus.pending,
    this.gain = 0,
    this.note = '',
    this.geoTag = '',
    this.hash = '',
    this.captureUrl = '',
    this.storagePath = '',
  });

  final String id;
  final String posterId;
  final String posterTitle;
  final String memberId;
  final String memberName;
  final ProofKind kind;
  DateTime submittedAt;
  int views;
  String network;
  String captureName;
  ProofStatus status;
  double gain;
  String note;
  String geoTag;

  /// URL publique Supabase Storage de la capture (vide en mode démo).
  String captureUrl;

  /// Chemin Storage du fichier (bucket/chapitre) pour suppression éventuelle.
  String storagePath;

  /// Empreinte anti-doublon (simulation du contrôle anti-fraude).
  final String hash;

  bool get isApproved => status == ProofStatus.approved;
  bool get isPending => status == ProofStatus.pending;
}
