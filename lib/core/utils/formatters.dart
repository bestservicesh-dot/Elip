/// Utilitaires de formatage (FCFA, dates, vues, pourcentages).
class Fmt {
  Fmt._();

  static const List<String> _months = [
    'janv.', 'févr.', 'mars', 'avr.', 'mai', 'juin',
    'juil.', 'août', 'sept.', 'oct.', 'nov.', 'déc.'
  ];

  static const List<String> _days = [
    'lundi', 'mardi', 'mercredi', 'jeudi', 'vendredi', 'samedi', 'dimanche'
  ];

  /// 12500 -> "12 500"
  static String group(num value) {
    final bool negative = value < 0;
    final String digits = value.abs().round().toString();
    final StringBuffer buffer = StringBuffer();
    for (int i = 0; i < digits.length; i++) {
      final int fromEnd = digits.length - i;
      buffer.write(digits[i]);
      if (fromEnd > 1 && fromEnd % 3 == 1) buffer.write(' ');
    }
    return '${negative ? '-' : ''}$buffer';
  }

  /// 12500 -> "12 500 FCFA"
  static String money(num value) => '${group(value)} FCFA';

  /// 12500 -> "12 500 F"
  static String moneyShort(num value) => '${group(value)} F';

  /// 1.5 -> "1,5" ; 3.0 -> "3"
  static String decimal(num value) {
    String raw = value.toStringAsFixed(2);
    raw = raw.replaceAll(RegExp(r'0+$'), '');
    raw = raw.replaceAll(RegExp(r'\.$'), '');
    return raw.replaceAll('.', ',');
  }

  /// 342 -> "342"
  static String views(num value) => group(value);

  static String percentExpanded(double ratio) => '${(ratio * 100).round()}%';

  /// 2024-09-15 -> "15 sept. 2024"
  static String date(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';

  static String shortDate(DateTime d) => '${d.day} ${_months[d.month - 1]}';

  /// 2024-09-15 08:30 -> "15 sept. 2024 • 08:30"
  static String dateTime(DateTime d) => '${date(d)} • ${time(d)}';

  static String time(DateTime d) =>
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  static String dayName(DateTime d) => _days[d.weekday - 1];

  static String relative(DateTime d) {
    final Duration diff = DateTime.now().difference(d);
    if (diff.inMinutes < 1) return "à l'instant";
    if (diff.inMinutes < 60) return 'il y a ${diff.inMinutes} min';
    if (diff.inHours < 24) return 'il y a ${diff.inHours} h';
    if (diff.inDays == 1) return 'hier';
    if (diff.inDays < 7) return 'il y a ${diff.inDays} j';
    return date(d);
  }

  static String phone(String raw) {
    final String digits = raw.replaceAll(RegExp(r'[^0-9+]'), '');
    if (digits.startsWith('+229') && digits.length >= 12) {
      final String rest = digits.substring(4);
      final List<String> parts = [];
      for (int i = 0; i < rest.length; i += 2) {
        parts.add(rest.substring(i, i + 2 > rest.length ? rest.length : i + 2));
      }
      return '+229 ${parts.join(' ')}';
    }
    return raw;
  }

  static String initials(String fullName) {
    final List<String> parts = fullName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1)).toUpperCase();
  }
}
