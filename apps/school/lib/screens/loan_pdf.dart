// The loan agreement as a PDF, to keep or print: the same terms the person accepts, the whole schedule, who agreed and when.
// Built on the device from the synced loan, in the app's own fonts (the same way as the payslip), so it works offline.

import 'dart:io';
import 'dart:typed_data';

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare, monthName;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../data/loan_math.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'finance.dart' show monthName;
import 'loan_data.dart';
import 'salary_data.dart' show plainCash;

String _clean(String s) => s.replaceAll('—', '-').replaceAll('–', '-').replaceAll('−', '-').replaceAll('’', "'").replaceAll('‘', "'").replaceAll('“', '"').replaceAll('”', '"').replaceAll('…', '...').replaceAll('·', '-').replaceAll(RegExp(r'[^\x00-\xFF]'), '');

Future<Uint8List> loanPdf({
  required String school,
  required String name,
  required Map<String, Object?> loan,
  required List<PlanRow> rows,
  required String Function(int?) cash,
  String? approver,
  String? payer,
}) async {
  final ink = PdfColor.fromInt(0xFF141A4A), muted = PdfColor.fromInt(0xFF6B7280), line = PdfColor.fromInt(0xFFE5E7EB), teal = PdfColor.fromInt(0xFF00897B);
  pw.ThemeData? theme;
  var unicode = false;
  try {
    final base = pw.Font.ttf(await rootBundle.load('packages/eduxal_core/fonts/Inter.ttf'));
    final bold = pw.Font.ttf(await rootBundle.load('packages/eduxal_core/fonts/PlusJakartaSans.ttf'));
    theme = pw.ThemeData.withFont(base: base, bold: bold);
    unicode = true;
  } catch (_) {}
  String t(String s) => unicode ? s : _clean(s);
  String d(int? ms) => ms == null ? '' : DateFormat('d MMM y').format(DateTime.fromMillisecondsSinceEpoch(ms));
  pw.Widget row(String label, String value, {bool strong = false, PdfColor? color}) => pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 4),
    child: pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
      pw.Text(t(label), style: pw.TextStyle(fontSize: strong ? 12 : 10.5, fontWeight: strong ? pw.FontWeight.bold : pw.FontWeight.normal, color: color ?? ink)),
      pw.Text(t(value), style: pw.TextStyle(fontSize: strong ? 12 : 10.5, fontWeight: strong ? pw.FontWeight.bold : pw.FontWeight.normal, color: color ?? ink)),
    ]),
  );
  final amount = loan['amount'] as int;
  final words = scheduleWords(loanSchedule(amount, loan['monthly'] as int, loan['first'] as int), (c) => plainCash(cash(c)));
  final doc = pw.Document(theme: theme, title: t('Loan agreement - $name'), author: t(school), creator: 'Eduxal');
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.fromLTRB(48, 44, 48, 44),
      build: (c) => [
        pw.Text(t(school), style: pw.TextStyle(fontSize: 11, color: teal, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 4),
        pw.Text(t('Loan agreement'), style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold, color: ink)),
        pw.Text(t(name), style: pw.TextStyle(fontSize: 12, color: muted)),
        pw.SizedBox(height: 14),
        pw.Divider(color: line),
        row('Loan', cash(amount), strong: true),
        row('Each month', cash(loan['monthly'] as int?)),
        row('Over', '${loan['months']} ${loan['months'] == 1 ? 'month' : 'months'}'),
        row('First month taken from pay', monthName(loan['first'] as int)),
        pw.SizedBox(height: 4),
        pw.Text(t('Paid back: $words.'), style: pw.TextStyle(fontSize: 10.5, color: ink)),
        pw.Text(t('Why: ${loan['reason']}'), style: pw.TextStyle(fontSize: 10.5, color: muted)),
        pw.SizedBox(height: 14),
        pw.Text(t('MONTH BY MONTH'), style: pw.TextStyle(fontSize: 8, color: muted, letterSpacing: 0.6)),
        pw.Divider(color: line),
        for (final r in rows) row(monthName(r.month), r.state == 'Skipped' ? 'skipped' : cash(r.amount)),
        pw.SizedBox(height: 14),
        pw.Divider(color: line),
        if (approver != null) pw.Text(t('Agreed by $approver on ${d(loan['approved'] as int?)}.'), style: pw.TextStyle(fontSize: 10, color: muted)),
        if (loan['accepted'] != null) pw.Text(t('Accepted by $name in the app on ${d(loan['accepted'] as int?)}.'), style: pw.TextStyle(fontSize: 10, color: muted)),
        if (payer != null && loan['paid'] != null) pw.Text(t('Paid out by $payer on ${d(loan['paid'] as int?)}.'), style: pw.TextStyle(fontSize: 10, color: muted)),
        pw.SizedBox(height: 10),
        pw.Text(t('Each month the pay takes the agreed amount, after any advance, and always leaves at least a third of the pay. If a month is short, less is taken and the loan runs a little longer. No interest is charged unless the school says so above.'), style: pw.TextStyle(fontSize: 9, color: muted)),
        pw.SizedBox(height: 14),
        pw.Text(t('Made with Eduxal on ${DateFormat('d MMM y').format(DateTime.now())}.'), style: pw.TextStyle(fontSize: 7.5, color: muted)),
      ],
    ),
  );
  return doc.save();
}

/// Builds the PDF and asks where to save it.
Future<void> saveLoanPdf(
  BuildContext context, {
  required String school,
  required String name,
  required Map<String, Object?> loan,
  required List<PlanRow> rows,
  String? approver,
  String? payer,
}) async {
  final s = School.of(context);
  try {
    final bytes = await loanPdf(school: school, name: name, loan: loan, rows: rows, cash: s.cash, approver: approver, payer: payer);
    final file = 'loan-agreement-$name'.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-');
    final path = await FilePicker.platform.saveFile(dialogTitle: 'Save the agreement', fileName: '$file.pdf', type: FileType.custom, allowedExtensions: const ['pdf'], bytes: bytes);
    if (path == null) return;
    final f = File(path);
    if (!await f.exists() || await f.length() == 0) await f.writeAsBytes(bytes);
    done('Agreement saved as a PDF.');
  } catch (e) {
    toast('Could not save the PDF: $e', bad: true);
  }
}
