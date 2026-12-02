import 'dart:io';

import 'package:flutter/material.dart';

import '../../core/config/editor_info.dart';
import '../../core/l10n/app_l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/ui_helpers.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/ui.dart';
import '../../services/pdf_service.dart';
import '../../widgets/app_card.dart';
import '../../widgets/buttons.dart';
import '../../widgets/gradient_header.dart';

/// Aperçu du reçu + génération du PDF (retraits, recharges, campagnes).
class ReceiptScreen extends StatefulWidget {
  const ReceiptScreen({
    super.key,
    required this.title,
    required this.reference,
    required this.rows,
    required this.totalLabel,
    required this.totalValue,
  });

  final String title;
  final String reference;
  final List<List<String>> rows;
  final String totalLabel;
  final String totalValue;

  @override
  State<ReceiptScreen> createState() => _ReceiptScreenState();
}

class _ReceiptScreenState extends State<ReceiptScreen> {
  bool _generating = false;

  Future<void> _generate() async {
    setState(() => _generating = true);
    final File? file = await PdfService.buildDocument(
      title: widget.title,
      reference: widget.reference,
      rows: widget.rows,
      totalLabel: widget.totalLabel,
      totalValue: widget.totalValue,
    );
    if (!mounted) return;
    setState(() => _generating = false);
    if (file == null) {
      showSnack(context, 'Impossible de générer le PDF sur cet appareil', error: true);
    } else {
      showSnack(context, 'PDF enregistré : ${file.path}', success: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      body: Column(
        children: [
          GradientHeader(
            title: 'Reçu / Facture',
            subtitle: widget.reference,
            onBack: () => Navigator.of(context).pop(),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              children: [
                AppCard(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            height: 42,
                            width: 42,
                            decoration: BoxDecoration(
                              gradient: AppColors.brandGradient,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            alignment: Alignment.center,
                            child: const Text(
                              'E',
                              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 20),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  EditorInfo.editorFullName,
                                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900),
                                ),
                                Text(
                                  'Gagnez en Publiant • Cotonou, Bénin',
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          StatusChip(label: widget.title.toUpperCase(), color: AppColors.primary),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Divider(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
                      const SizedBox(height: 8),
                      Text(
                        widget.title,
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Référence : ${widget.reference}',
                        style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary, fontWeight: FontWeight.w600),
                      ),
                      Text(
                        'Émis le ${Fmt.dateTime(DateTime.now())}',
                        style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 12),
                      ...widget.rows.map(
                        (List<String> row) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 5),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  row[0],
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                                  ),
                                ),
                              ),
                              Text(
                                row[1],
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Divider(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              widget.totalLabel,
                              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w900),
                            ),
                          ),
                          Text(
                            widget.totalValue,
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.orange),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: alpha(AppColors.primary, 0.06),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.verified_rounded, size: 16, color: AppColors.primary),
                            const SizedBox(width: 8),
                            const Expanded(
                              child: Text(
                                'Document généré automatiquement par la plateforme EliP. Conservez-le comme preuve de paiement.',
                                style: TextStyle(fontSize: 9.5, height: 1.4, color: AppColors.primary, fontWeight: FontWeight.w600),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                PrimaryButton(
                  label: context.tr('Reçu PDF'),
                  icon: Icons.picture_as_pdf_rounded,
                  loading: _generating,
                  onPressed: _generate,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
