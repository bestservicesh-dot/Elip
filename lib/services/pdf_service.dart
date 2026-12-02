import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../core/config/editor_info.dart';
import '../models/company_user.dart';
import '../models/invoice.dart';
import '../models/user.dart';

/// Génération des reçus, factures et relevés PDF (retraits, recharges,
/// campagnes, **facturation multi-utilisateurs** entreprise).
///
/// Tous les documents portent l'identité de l'éditeur **BSH — Best Services and
/// House** (téléphone, e-mail, site) dans l'en-tête et le pied de page.
class PdfService {
  PdfService._();

  static const PdfColor _blue = PdfColor.fromInt(0xFF1233C4);
  static const PdfColor _blueDark = PdfColor.fromInt(0xFF0A1E7A);
  static const PdfColor _orange = PdfColor.fromInt(0xFFF97316);
  static const PdfColor _soft = PdfColor.fromInt(0xFFF2F5FC);
  static const PdfColor _grey = PdfColors.grey600;

  // ---------------------------------------------------------------------------
  // Reçu / document simple (compatibilité écran « Reçu »)
  // ---------------------------------------------------------------------------

  static Future<File?> buildDocument({
    required String title,
    required String reference,
    required List<List<String>> rows,
    required String totalLabel,
    required String totalValue,
    String footer = 'Merci d’utiliser EliP — Gagnez en Publiant.',
  }) async {
    try {
      final pw.Document doc = pw.Document();
      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a5,
          margin: const pw.EdgeInsets.all(28),
          build: (pw.Context context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: <pw.Widget>[
                _brandHeader(title: title, reference: reference),
                pw.SizedBox(height: 18),
                pw.Text(
                  title.toUpperCase(),
                  style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  _issuedLine(),
                  style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
                ),
                pw.SizedBox(height: 14),
                pw.Divider(thickness: 0.8, color: PdfColors.grey400),
                ...rows.map(
                  (List<String> row) => pw.Padding(
                    padding: const pw.EdgeInsets.symmetric(vertical: 5),
                    child: pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: <pw.Widget>[
                        pw.Text(row[0], style: const pw.TextStyle(fontSize: 10)),
                        pw.Text(
                          row.length > 1 ? row[1] : '',
                          style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ),
                pw.Divider(thickness: 0.8, color: PdfColors.grey400),
                pw.SizedBox(height: 8),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: <pw.Widget>[
                    pw.Text(
                      totalLabel,
                      style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
                    ),
                    pw.Text(
                      totalValue,
                      style: pw.TextStyle(
                        fontSize: 15,
                        color: _orange,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                pw.Spacer(),
                _footerBox(footer),
              ],
            );
          },
        ),
      );
      return _save(doc, reference);
    } catch (_) {
      return null;
    }
  }

  // ---------------------------------------------------------------------------
  // Facture de diffusion (une entreprise, un utilisateur)
  // ---------------------------------------------------------------------------

  static Future<File?> buildInvoicePdf({
    required CompanyInvoice invoice,
    required CompanyProfile company,
    CompanyUser? user,
  }) async {
    try {
      final pw.Document doc = pw.Document();
      doc.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(32),
          header: (pw.Context ctx) => _brandHeader(
            title: 'FACTURE',
            reference: invoice.number,
          ),
          footer: (pw.Context ctx) => _pageFooter(ctx),
          build: (pw.Context ctx) => <pw.Widget>[
            _partiesBlock(company: company, invoice: invoice, user: user),
            pw.SizedBox(height: 16),
            _linesTable(invoice),
            pw.SizedBox(height: 12),
            _totalsBlock(invoice),
            pw.SizedBox(height: 16),
            _paymentInfo(company),
            pw.SizedBox(height: 10),
            _footerBox(
              'Facture émise par ${EditorInfo.editorFullName}, éditeur de la plateforme EliP. '
              'Paiement à réception — mode de règlement : recharges Mobile Money / carte bancaire. '
              'TVA non applicable (FCFA).',
            ),
          ],
        ),
      );
      return _save(doc, invoice.number);
    } catch (_) {
      return null;
    }
  }

  // ---------------------------------------------------------------------------
  // Relevé consolidé multi-utilisateurs (document multi-pages)
  // ---------------------------------------------------------------------------

  /// Génère un PDF multi-pages :
  /// 1. Page de garde : récapitulatif par utilisateur (sous-totaux, statuts) ;
  /// 2. Une page par utilisateur : détail des campagnes facturées ;
  /// 3. Page finale : synthèse financière + coordonnées éditeur.
  static Future<File?> buildInvoiceBundlePdf({
    required CompanyProfile company,
    required List<CompanyInvoice> invoices,
    required String periodLabel,
    List<CompanyUser> users = const <CompanyUser>[],
    CompanyInvoice? consolidated,
  }) async {
    try {
      final pw.Document doc = pw.Document();
      final double grandTotal =
          invoices.fold<double>(0, (double s, CompanyInvoice i) => s + i.total);
      final int grandViews =
          invoices.fold<int>(0, (int s, CompanyInvoice i) => s + i.viewsTotal);

      // 1. Page de garde
      doc.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(32),
          header: (pw.Context ctx) =>
              _brandHeader(title: 'RELEVÉ MULTI-UTILISATEURS', reference: periodLabel),
          footer: (pw.Context ctx) => _pageFooter(ctx),
          build: (pw.Context ctx) => <pw.Widget>[
            pw.Text(
              'Relevé consolidé de diffusion',
              style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 4),
            pw.Text(
              '${company.name} · ${company.rccm} · IFU ${company.ifu}',
              style: const pw.TextStyle(fontSize: 10, color: _grey),
            ),
            pw.Text('Période : $periodLabel', style: const pw.TextStyle(fontSize: 10)),
            pw.SizedBox(height: 16),
            pw.Container(
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(color: _soft, borderRadius: pw.BorderRadius.circular(8)),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: <pw.Widget>[
                  _kpi('Utilisateurs facturés', '${invoices.length}'),
                  _kpi('Vues facturées', '$grandViews'),
                  _kpi('Total période', _money(grandTotal)),
                ],
              ),
            ),
            pw.SizedBox(height: 18),
            pw.Text(
              'Récapitulatif par utilisateur',
              style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 8),
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.6),
              columnWidths: const <int, pw.TableColumnWidth>{
                0: pw.FlexColumnWidth(2.6),
                1: pw.FlexColumnWidth(2.4),
                2: pw.FlexColumnWidth(1.1),
                3: pw.FlexColumnWidth(1.2),
                4: pw.FlexColumnWidth(1.5),
                5: pw.FlexColumnWidth(2),
              },
              children: <pw.TableRow>[
                _headRow(<String>['Utilisateur', 'E-mail', 'Rôle', 'Campagnes', 'Vues', 'Total']),
                ...invoices.map((CompanyInvoice i) {
                  final CompanyUser? u = _userById(users, i.userId);
                  return _dataRow(<String>[
                    i.userName,
                    u?.email ?? '—',
                    i.userRole,
                    '${i.campaignCount}',
                    '${i.viewsTotal}',
                    _money(i.total),
                  ]);
                }),
                _dataRow(<String>[
                  'TOTAL',
                  '',
                  '',
                  '${invoices.fold<int>(0, (int s, CompanyInvoice i) => s + i.campaignCount)}',
                  '$grandViews',
                  _money(grandTotal),
                ], bold: true),
              ],
            ),
            if (consolidated != null) ...<pw.Widget>[
              pw.SizedBox(height: 14),
              pw.Container(
                padding: const pw.EdgeInsets.all(10),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: _orange, width: 0.8),
                  borderRadius: pw.BorderRadius.circular(8),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: <pw.Widget>[
                    pw.Text(
                      'Total facturé (référence consolidée ${consolidated.number})',
                      style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
                    ),
                    pw.Text(
                      _money(consolidated.total),
                      style: pw.TextStyle(
                        fontSize: 12,
                        color: _orange,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            pw.SizedBox(height: 16),
            _footerBox(
              'Ce relevé regroupe les factures individuelles émises pour chaque utilisateur '
              'du compte entreprise. Chaque page suivante détaille une facture.',
            ),
          ],
        ),
      );

      // 2. Une page par facture utilisateur
      for (final CompanyInvoice invoice in invoices) {
        final CompanyUser? user = _userById(users, invoice.userId);
        doc.addPage(
          pw.MultiPage(
            pageFormat: PdfPageFormat.a4,
            margin: const pw.EdgeInsets.all(32),
            header: (pw.Context ctx) =>
                _brandHeader(title: 'FACTURE UTILISATEUR', reference: invoice.number),
            footer: (pw.Context ctx) => _pageFooter(ctx),
            build: (pw.Context ctx) => <pw.Widget>[
              _partiesBlock(company: company, invoice: invoice, user: user),
              pw.SizedBox(height: 14),
              _linesTable(invoice),
              pw.SizedBox(height: 12),
              _totalsBlock(invoice),
            ],
          ),
        );
      }

      // 3. Synthèse
      doc.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(32),
          header: (pw.Context ctx) =>
              _brandHeader(title: 'SYNTHÈSE', reference: periodLabel),
          footer: (pw.Context ctx) => _pageFooter(ctx),
          build: (pw.Context ctx) => <pw.Widget>[
            pw.Text(
              'Synthèse financière',
              style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 12),
            _kv('Total des vues facturées', '$grandViews vues'),
            _kv('Total HT', _money(grandTotal)),
            _kv('TVA', 'Non applicable (FCFA)'),
            _kv('Total à payer', _money(grandTotal)),
            _kv(
              'Acomptes de la période',
              _money(consolidated?.paid ?? 0),
            ),
            _kv(
              'Solde restant dû',
              _money(
                (grandTotal - (consolidated?.paid ?? 0)) < 0
                    ? 0
                    : grandTotal - (consolidated?.paid ?? 0),
              ),
              strong: true,
            ),
            pw.SizedBox(height: 18),
            _footerBox(
              'Éditeur : ${EditorInfo.editorFullName} · ${EditorInfo.editorPhone} · '
              '${EditorInfo.editorEmail} · ${EditorInfo.editorWebsite}. '
              'Document généré automatiquement le ${_dateStamp()}.',
            ),
          ],
        ),
      );

      return _save(doc, 'RELEVE_${company.id}_$periodLabel');
    } catch (_) {
      return null;
    }
  }

  /// Alias sémantique utilisé par l'écran Factures.
  static Future<File?> buildStatementPdf({
    required CompanyProfile company,
    required List<CompanyInvoice> invoices,
    required String periodLabel,
    List<CompanyUser> users = const <CompanyUser>[],
    CompanyInvoice? consolidated,
  }) =>
      buildInvoiceBundlePdf(
        company: company,
        invoices: invoices,
        periodLabel: periodLabel,
        users: users,
        consolidated: consolidated,
      );

  // ---------------------------------------------------------------------------
  // Briques de mise en page
  // ---------------------------------------------------------------------------

  static pw.Widget _brandHeader({required String title, required String reference}) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(14),
      decoration: pw.BoxDecoration(
        gradient: const pw.LinearGradient(
          colors: <PdfColor>[_blue, _blueDark],
          begin: pw.Alignment.topLeft,
          end: pw.Alignment.bottomRight,
        ),
        borderRadius: pw.BorderRadius.circular(10),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: <pw.Widget>[
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: <pw.Widget>[
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: <pw.Widget>[
                  pw.Text(
                    'EliP',
                    style: pw.TextStyle(
                      color: PdfColors.white,
                      fontSize: 22,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.Text(
                    'Gagnez en Publiant',
                    style: const pw.TextStyle(color: PdfColors.white, fontSize: 9),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    'Éditeur : ${EditorInfo.editorFullName}',
                    style: const pw.TextStyle(color: PdfColors.white, fontSize: 7.5),
                  ),
                ],
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: <pw.Widget>[
                  pw.Text(
                    title,
                    style: pw.TextStyle(
                      color: PdfColors.white,
                      fontSize: 11,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.Text(
                    reference,
                    style: const pw.TextStyle(color: PdfColors.white, fontSize: 9),
                  ),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 6),
          pw.Text(
            '${EditorInfo.editorPhone} · ${EditorInfo.editorEmail} · ${EditorInfo.editorWebsite}',
            style: const pw.TextStyle(color: PdfColors.white, fontSize: 7.5),
          ),
        ],
      ),
    );
  }

  static pw.Widget _pageFooter(pw.Context ctx) {
    return pw.Container(
      margin: const pw.EdgeInsets.only(top: 10),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: <pw.Widget>[
          pw.Text(
            '${EditorInfo.editorName} — ${EditorInfo.editorEmail} · ${EditorInfo.editorWebsite}',
            style: const pw.TextStyle(fontSize: 7, color: _grey),
          ),
          pw.Text(
            'Page ${ctx.pageNumber} / ${ctx.pagesCount}',
            style: const pw.TextStyle(fontSize: 7, color: _grey),
          ),
        ],
      ),
    );
  }

  static pw.Widget _partiesBlock({
    required CompanyProfile company,
    required CompanyInvoice invoice,
    CompanyUser? user,
  }) {
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: <pw.Widget>[
        pw.Expanded(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: <pw.Widget>[
              pw.Text('CLIENT', style: pw.TextStyle(fontSize: 8, color: _grey, fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 3),
              pw.Text(
                company.name,
                style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
              ),
              pw.Text('RCCM ${company.rccm} · IFU ${company.ifu}', style: const pw.TextStyle(fontSize: 8)),
              pw.Text('${company.manager} — ${company.phone}', style: const pw.TextStyle(fontSize: 8)),
              pw.Text(company.email, style: const pw.TextStyle(fontSize: 8)),
              pw.Text(company.city, style: const pw.TextStyle(fontSize: 8)),
            ],
          ),
        ),
        pw.SizedBox(width: 16),
        pw.Expanded(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: <pw.Widget>[
              pw.Text(
                'UTILISATEUR FACTURÉ',
                style: pw.TextStyle(fontSize: 8, color: _grey, fontWeight: pw.FontWeight.bold),
              ),
              pw.SizedBox(height: 3),
              pw.Text(
                invoice.userName,
                style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
              ),
              pw.Text(invoice.userRole, style: const pw.TextStyle(fontSize: 8)),
              if (user != null) ...<pw.Widget>[
                pw.Text(user.email, style: const pw.TextStyle(fontSize: 8)),
                pw.Text(user.phone, style: const pw.TextStyle(fontSize: 8)),
              ],
              pw.SizedBox(height: 6),
              pw.Text('Facture n° ${invoice.number}', style: const pw.TextStyle(fontSize: 8)),
              pw.Text(
                'Période : ${_shortDate(invoice.periodStart)} → ${_shortDate(invoice.periodEnd)}',
                style: const pw.TextStyle(fontSize: 8),
              ),
              pw.Text('Échéance : ${_shortDate(invoice.dueAt)}', style: const pw.TextStyle(fontSize: 8)),
              pw.Text(
                'Statut : ${invoice.computedStatus.label}',
                style: pw.TextStyle(fontSize: 8, color: _orange, fontWeight: pw.FontWeight.bold),
              ),
            ],
          ),
        ),
      ],
    );
  }

  static pw.Widget _linesTable(CompanyInvoice invoice) {
    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
      columnWidths: const <int, pw.TableColumnWidth>{
        0: pw.FlexColumnWidth(3.4),
        1: pw.FlexColumnWidth(1.3),
        2: pw.FlexColumnWidth(1.3),
        3: pw.FlexColumnWidth(1.6),
      },
      children: <pw.TableRow>[
        _headRow(<String>['Campagne', 'Vues', 'P.U. (FCFA)', 'Montant (FCFA)']),
        ...invoice.lines.map(
          (InvoiceLine line) => _dataRow(<String>[
            line.detail.isEmpty ? line.label : '${line.label}\n${line.detail}',
            '${line.quantity}',
            _money(line.unitPrice),
            _money(line.total),
          ]),
        ),
      ],
    );
  }

  static pw.Widget _totalsBlock(CompanyInvoice invoice) {
    return pw.Align(
      alignment: pw.Alignment.centerRight,
      child: pw.Container(
        width: 250,
        padding: const pw.EdgeInsets.all(10),
        decoration: pw.BoxDecoration(color: _soft, borderRadius: pw.BorderRadius.circular(8)),
        child: pw.Column(
          children: <pw.Widget>[
            _kv('Total HT', _money(invoice.subtotal)),
            _kv('TVA', invoice.taxRate <= 0 ? 'Non applicable' : _money(invoice.tax)),
            _kv('Total', _money(invoice.total), strong: true),
            _kv('Acomptes reçus', _money(invoice.paid)),
            _kv('Solde dû', _money(invoice.balanceDue), strong: true, orange: true),
          ],
        ),
      ),
    );
  }

  static pw.Widget _paymentInfo(CompanyProfile company) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300, width: 0.6),
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: <pw.Widget>[
          pw.Text(
            'Règlement',
            style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 3),
          pw.Text(
            'Recharges acceptées : MTN MoMo, Moov Money, Celtis, Wave, carte bancaire. '
            'Solde publicitaire actuel : ${_money(company.balance)}.',
            style: const pw.TextStyle(fontSize: 8, color: _grey),
          ),
          pw.Text(
            'Toute question : ${EditorInfo.editorEmail} · ${EditorInfo.editorPhone}.',
            style: const pw.TextStyle(fontSize: 8, color: _grey),
          ),
        ],
      ),
    );
  }

  static pw.Widget _kv(
    String label,
    String value, {
    bool strong = false,
    bool orange = false,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: <pw.Widget>[
          pw.Text(label, style: pw.TextStyle(fontSize: 8.5, color: _grey)),
          pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: strong ? 10 : 8.5,
              color: orange ? _orange : PdfColors.black,
              fontWeight: strong ? pw.FontWeight.bold : pw.FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _kpi(String label, String value) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: <pw.Widget>[
        pw.Text(label, style: const pw.TextStyle(fontSize: 8, color: _grey)),
        pw.Text(value, style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold)),
      ],
    );
  }

  static pw.TableRow _headRow(List<String> cells) {
    return pw.TableRow(
      decoration: const pw.BoxDecoration(color: _blue),
      children: cells
          .map(
            (String c) => pw.Padding(
              padding: const pw.EdgeInsets.all(5),
              child: pw.Text(
                c,
                style: pw.TextStyle(
                  fontSize: 8,
                  color: PdfColors.white,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ),
          )
          .toList(),
    );
  }

  static pw.TableRow _dataRow(List<String> cells, {bool bold = false}) {
    return pw.TableRow(
      children: cells
          .map(
            (String c) => pw.Padding(
              padding: const pw.EdgeInsets.all(5),
              child: pw.Text(
                c,
                style: pw.TextStyle(
                  fontSize: 8,
                  fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
                ),
              ),
            ),
          )
          .toList(),
    );
  }

  static pw.Widget _footerBox(String text) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(color: _soft, borderRadius: pw.BorderRadius.circular(8)),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: <pw.Widget>[
          pw.Text(text, style: const pw.TextStyle(fontSize: 7.5, color: _grey)),
          pw.SizedBox(height: 3),
          pw.Text(
            '${EditorInfo.copyright} · ${EditorInfo.editorPhone} · ${EditorInfo.editorEmail}',
            style: const pw.TextStyle(fontSize: 7.5, color: _grey),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Utilitaires
  // ---------------------------------------------------------------------------

  static CompanyUser? _userById(List<CompanyUser> users, String id) {
    for (final CompanyUser u in users) {
      if (u.id == id) return u;
    }
    return null;
  }

  static String _money(double value) {
    final String raw = value.round().toString();
    final StringBuffer buffer = StringBuffer();
    for (int i = 0; i < raw.length; i++) {
      if (i > 0 && (raw.length - i) % 3 == 0) buffer.write(' ');
      buffer.write(raw[i]);
    }
    return '${buffer.toString()} F';
  }

  static String _shortDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  static String _dateStamp() {
    final DateTime now = DateTime.now();
    return '${_shortDate(now)} à ${now.hour.toString().padLeft(2, '0')}:'
        '${now.minute.toString().padLeft(2, '0')}';
  }

  static String _issuedLine() => 'Émis le ${_dateStamp()}';

  static Future<File?> _save(pw.Document doc, String reference) async {
    try {
      final Directory dir = await getApplicationDocumentsDirectory();
      final String safeName =
          reference.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
      final File file = File('${dir.path}/ELiP_$safeName.pdf');
      await file.writeAsBytes(await doc.save());
      return file;
    } catch (_) {
      return null;
    }
  }
}
