/// Validation des formulaires (téléphones Afrique de l'Ouest, email, mot de passe...).
class Validators {
  Validators._();

  static String? required(String? value, {String field = 'Ce champ'}) {
    if (value == null || value.trim().isEmpty) return '$field est obligatoire';
    return null;
  }

  static String? phone(String? value) {
    if (value == null || value.trim().isEmpty) return 'Numéro de téléphone obligatoire';
    final String digits = value.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length < 8) return 'Numéro invalide (8 chiffres minimum)';
    if (digits.length > 15) return 'Numéro trop long';
    return null;
  }

  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) return 'Email obligatoire';
    final RegExp re = RegExp(r'^[\w.+-]+@[\w-]+\.[\w.-]+$');
    if (!re.hasMatch(value.trim())) return 'Email invalide';
    return null;
  }

  static String? optionalEmail(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    return email(value);
  }

  static String? password(String? value) {
    if (value == null || value.isEmpty) return 'Mot de passe obligatoire';
    if (value.length < 6) return '6 caractères minimum';
    return null;
  }

  static String? confirmPassword(String? value, String original) {
    if (value != original) return 'Les mots de passe ne correspondent pas';
    return null;
  }

  static String? amount(String? value, {required double min, required double max}) {
    if (value == null || value.trim().isEmpty) return 'Montant obligatoire';
    final double? parsed = double.tryParse(value.replaceAll(' ', ''));
    if (parsed == null) return 'Montant invalide';
    if (parsed < min) return 'Minimum ${min.round()} FCFA';
    if (parsed > max) return 'Maximum ${max.round()} FCFA';
    return null;
  }

  static String? views(String? value, {required int min, required int max}) {
    if (value == null || value.trim().isEmpty) return 'Nombre de vues obligatoire';
    final int? parsed = int.tryParse(value.replaceAll(' ', ''));
    if (parsed == null) return 'Nombre invalide';
    if (parsed < min) return 'Minimum $min vues';
    if (parsed > max) return 'Maximum $max vues (quota)';
    return null;
  }
}
