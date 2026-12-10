/// Identité de l'éditeur de la plateforme EliP.
///
/// L'éditeur est **BSH — Best Services and House**. Toutes les coordonnées
/// officielles (mentions légales, support, factures PDF, écran « À propos »)
/// sont centralisées ici afin d'être modifiées en un seul endroit.
class EditorInfo {
  EditorInfo._();

  /// Marque de l'application.
  static const String brandName = 'EliP';
  static const String tagline = 'Gagnez en Publiant';

  /// Éditeur.
  static const String editorName = 'BSH';
  static const String editorLegalName = 'Best Services and House';
  static const String editorFullName = 'BSH — Best Services and House';
  static const String editorCity = 'Cotonou';
  static const String editorCountry = 'Bénin';
  static const String editorAddress = 'Cotonou, Bénin';

  /// Coordonnées officielles.
  static const String editorPhone = '+229 01 48 52 45 90';
  static const String editorEmail = 'contact@bestservicesandhouse.site';
  static const String editorWebsite = 'www.bestservicesandhouse.site';
  static const String editorWebsiteUrl = 'https://www.bestservicesandhouse.site';
  static const String supportHours = 'Lundi – Samedi · 8h00 – 20h00';

  /// Numéro au format international brut (utilisé pour wa.me / tel:).
  static String get editorPhoneRaw =>
      editorPhone.replaceAll(RegExp(r'[^0-9]'), '');

  /// Mentions de pied de page (PDF, reçus, factures).
  static const String pdfFooter =
      'Document généré par EliP — édité par BSH — Best Services and House · '
      '+229 01 48 52 45 90 · contact@bestservicesandhouse.site · '
      'www.bestservicesandhouse.site';

  /// Version applicative affichée dans les écrans « À propos ».
  static const String appVersion = '1.1.2';

  /// Année de première publication.
  static const int firstReleaseYear = 2026;

  static const String copyright =
      '© 2026 BSH — Best Services and House. Tous droits réservés.';

  /// Ligne compacte de contact, réutilisée dans les écrans.
  static String get contactLine => '$editorName · $editorPhone · $editorEmail';
}
