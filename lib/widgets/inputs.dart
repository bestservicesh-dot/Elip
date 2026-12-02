import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/ui_helpers.dart';
import '../models/wallet.dart';

class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    required this.label,
    this.controller,
    this.hint,
    this.icon,
    this.keyboardType,
    this.obscure = false,
    this.maxLines = 1,
    this.validator,
    this.onChanged,
    this.suffix,
    this.inputFormatters,
    this.textCapitalization = TextCapitalization.none,
    this.readOnly = false,
    this.initialValue,
    this.suffixIcon,
  });

  final String label;
  final TextEditingController? controller;
  final String? hint;
  final IconData? icon;
  final TextInputType? keyboardType;
  final bool obscure;
  final int maxLines;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;
  final Widget? suffix;
  final List<TextInputFormatter>? inputFormatters;
  final TextCapitalization textCapitalization;
  final bool readOnly;
  final String? initialValue;
  final Widget? suffixIcon;

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 7),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
            ),
          ),
        ),
        TextFormField(
          controller: controller,
          initialValue: controller == null ? initialValue : null,
          keyboardType: keyboardType,
          obscureText: obscure,
          maxLines: obscure ? 1 : maxLines,
          validator: validator,
          onChanged: onChanged,
          inputFormatters: inputFormatters,
          textCapitalization: textCapitalization,
          readOnly: readOnly,
          style: TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w600,
            color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
          ),
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: icon == null ? null : Icon(icon, size: 19, color: AppColors.primary),
            suffixIcon: suffixIcon ?? suffix,
            isDense: true,
          ),
        ),
      ],
    );
  }
}

class AppDropdown<T> extends StatelessWidget {
  const AppDropdown({
    super.key,
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
    this.icon,
    this.labelOf,
    this.hint,
  });

  final String label;
  final T value;
  final List<T> items;
  final ValueChanged<T> onChanged;
  final IconData? icon;
  final String Function(T)? labelOf;
  final String? hint;

  String _text(T item) => labelOf?.call(item) ?? item.toString();

  Future<void> _open(BuildContext context) async {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final T? picked = await showModalBottomSheet<T>(
      context: context,
      backgroundColor: isDark ? AppColors.darkCard : Colors.white,
      builder: (BuildContext ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
                child: Text(
                  label,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
              ),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: items.length,
                  itemBuilder: (BuildContext c, int i) {
                    final T item = items[i];
                    final bool selected = item == value;
                    return ListTile(
                      title: Text(
                        _text(item),
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                          color: selected ? AppColors.primary : null,
                        ),
                      ),
                      trailing: selected
                          ? const Icon(Icons.check_circle_rounded, color: AppColors.primary, size: 20)
                          : null,
                      onTap: () => Navigator.of(ctx).pop(item),
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
    if (picked != null) onChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 7),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
            ),
          ),
        ),
        GestureDetector(
          onTap: () => _open(context),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1B2444) : const Color(0xFFF2F5FC),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 19, color: AppColors.primary),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: Text(
                    _text(value),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                    ),
                  ),
                ),
                const Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.primary, size: 22),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Sélecteur de réseau de paiement (MTN, Moov, Celtis, Wave, Carte).
class NetworkPicker extends StatelessWidget {
  const NetworkPicker({
    super.key,
    required this.networks,
    required this.selected,
    required this.onChanged,
    this.columns = 3,
  });

  final List<PaymentNetwork> networks;
  final PaymentNetwork selected;
  final ValueChanged<PaymentNetwork> onChanged;
  final int columns;

  static String logoText(PaymentNetwork n) => switch (n) {
        PaymentNetwork.mtn => 'MTN',
        PaymentNetwork.moov => 'Moov',
        PaymentNetwork.celtis => 'Celtis',
        PaymentNetwork.wave => 'Wave',
        PaymentNetwork.card => 'Carte',
      };

  static Color brandColor(PaymentNetwork n) => switch (n) {
        PaymentNetwork.mtn => const Color(0xFFFFCC00),
        PaymentNetwork.moov => const Color(0xFF0066B3),
        PaymentNetwork.celtis => const Color(0xFF6D28D9),
        PaymentNetwork.wave => const Color(0xFF1DC3F3),
        PaymentNetwork.card => const Color(0xFF334155),
      };

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: networks.map((PaymentNetwork n) {
        final bool isSelected = n == selected;
        return GestureDetector(
          onTap: () => onChanged(n),
          child: Container(
            width: (MediaQuery.sizeOf(context).width - 40 - (columns - 1) * 10) / columns,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkCard : Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isSelected ? AppColors.orange : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
                width: isSelected ? 1.8 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      height: 26,
                      width: 26,
                      decoration: BoxDecoration(
                        color: alpha(brandColor(n), 0.16),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      alignment: Alignment.center,
                      child: n == PaymentNetwork.card
                          ? const Icon(Icons.credit_card_rounded, size: 15, color: Color(0xFF334155))
                          : Text(
                              logoText(n).substring(0, 1),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                                color: n == PaymentNetwork.mtn ? const Color(0xFF8A6A00) : brandColor(n),
                              ),
                            ),
                    ),
                    const Spacer(),
                    if (isSelected)
                      const Icon(Icons.check_circle_rounded, size: 16, color: AppColors.orange),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  logoText(n),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}

class SearchField extends StatelessWidget {
  const SearchField({super.key, required this.hint, this.onChanged, this.controller});

  final String hint;
  final ValueChanged<String>? onChanged;
  final TextEditingController? controller;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: const Icon(Icons.search_rounded, size: 20, color: AppColors.primary),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      ),
    );
  }
}
