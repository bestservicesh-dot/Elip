/// Configuration d'exécution d'EliP.
///
/// L'application démarre par défaut en **mode démonstration** (aucune clé
/// fournie, données locales). Dès que les deux variables de compilation
/// `SUPABASE_URL` et `SUPABASE_ANON_KEY` sont fournies, l'application bascule
/// automatiquement sur le **backend Supabase réel** (Auth + Postgres + Storage).
///
/// Exemple :
/// ```bash
/// flutter run --dart-define=SUPABASE_URL=https://xxxx.supabase.co \
///             --dart-define=SUPABASE_ANON_KEY=eyJhbGciOi...
/// ```
enum BackendMode { demo, supabase }

class Env {
  Env._();

  static const String supabaseUrl =
      String.fromEnvironment('SUPABASE_URL', defaultValue: '');
  static const String supabaseAnonKey =
      String.fromEnvironment('SUPABASE_ANON_KEY', defaultValue: '');

  /// Force le mode démonstration même si des clés sont présentes
  /// (`--dart-define=ELIP_DEMO=true`).
  static const bool forceDemo =
      bool.fromEnvironment('ELIP_DEMO', defaultValue: false);

  static bool get hasSupabaseCredentials =>
      !forceDemo && supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;

  static BackendMode get mode =>
      hasSupabaseCredentials ? BackendMode.supabase : BackendMode.demo;

  static bool get isSupabase => mode == BackendMode.supabase;

  static String get modeLabel =>
      isSupabase ? 'Supabase connecté' : 'Mode démonstration';

  // Buckets Storage attendus côté Supabase.
  static const String bucketProofs = 'proofs';
  static const String bucketAvatars = 'avatars';
  static const String bucketPosters = 'posters';
  static const String bucketKyc = 'kyc';

  // Nombre maximum d'opérations rejouées à la reconnexion.
  static const int maxQueuedOps = 200;

  /// Taille maximale d'un média envoyé au Storage (8 Mo).
  static const int maxUploadBytes = 8 * 1024 * 1024;
}
