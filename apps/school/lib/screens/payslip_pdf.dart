// A payslip as a PDF, to keep or print. Built on the device from the synced payslip, so it works offline. Set in the app's own fonts; if they
// cannot be loaded the built-in Latin-1 fonts are used and text is cleaned of characters they cannot draw (the same as the report card).

import 'dart:io';
import 'dart:typed_data';

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare, monthName;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../ui/kit.dart';
import '../ui/scope.dart';
import 'finance.dart' show monthName;

String _clean(String s) => s.replaceAll('—', '-').replaceAll('–', '-').replaceAll('−', '-').replaceAll('’', "'").replaceAll('‘', "'").replaceAll('“', '"').replaceAll('”', '"').replaceAll('…', '...').replaceAll('·', '-').replaceAll(RegExp(r'[^\x00-\xFF]'), '');

Future<Uint8List> payslipPdf({
  required String school,
  required String name,
  required int month,
  required Map<String, Object?> slip,
  required List<({int kind, String name, int amount})> lines,
  required String Function(int?) cash,
  int? paid,
  String? how,
  String? reference,
  List<({String name, int amount})> employer = const [],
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
  pw.Widget row(String label, String value, {bool strong = false, PdfColor? color}) => pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 5),
    child: pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
      pw.Text(t(label), style: pw.TextStyle(fontSize: strong ? 12 : 10.5, fontWeight: strong ? pw.FontWeight.bold : pw.FontWeight.normal, color: color ?? ink)),
      pw.Text(t(value), style: pw.TextStyle(fontSize: strong ? 12 : 10.5, fontWeight: strong ? pw.FontWeight.bold : pw.FontWeight.normal, color: color ?? ink)),
    ]),
  );
  pw.Widget section(String title, List<pw.Widget> rows) => rows.isEmpty
      ? pw.SizedBox()
      : pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          pw.SizedBox(height: 14),
          pw.Text(t(title.toUpperCase()), style: pw.TextStyle(fontSize: 8, color: muted, letterSpacing: 0.6)),
          pw.Divider(color: line),
          ...rows,
        ]);
  List<pw.Widget> of(int kind, {bool minus = false}) => [for (final l in lines.where((l) => l.kind == kind)) row(l.name, '${minus ? '- ' : ''}${cash(l.amount)}')];
  final doc = pw.Document(theme: theme, title: t('Payslip - $name - ${monthName(month)}'), author: t(school), creator: 'Eduxal');
  doc.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.fromLTRB(48, 44, 48, 44),
      build: (c) => pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        pw.Text(t(school), style: pw.TextStyle(fontSize: 11, color: teal, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 4),
        pw.Text(t('Payslip for ${monthName(month)}'), style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold, color: ink)),
        pw.Text(t(name), style: pw.TextStyle(fontSize: 12, color: muted)),
        section('Pay', [row('Basic pay', cash(slip['basic'] as int?))]),
        section('Allowances', of(0)),
        section('Deductions', of(1, minus: true)),
        section('Statutory deductions', of(4, minus: true)),
        section('One-off charges', of(2, minus: true)),
        section('Advances taken back', of(3, minus: true)),
        section('The school also pays (not taken from the pay)', [for (final e in employer) row(e.name, cash(e.amount))]),
        pw.SizedBox(height: 14),
        pw.Divider(color: ink),
        row('Net pay', cash(slip['net'] as int?), strong: true, color: teal),
        pw.SizedBox(height: 14),
        if (paid != null) pw.Text(t('Paid on ${DateFormat('d MMM y').format(DateTime.fromMillisecondsSinceEpoch(paid))}${how == null ? '' : ' by $how'}${reference == null || reference.isEmpty ? '' : ', reference $reference'}.'), style: pw.TextStyle(fontSize: 10, color: muted)),
        pw.Spacer(),
        pw.Text(t('Made with Eduxal on ${DateFormat('d MMM y').format(DateTime.now())}. ${lines.any((l) => l.kind == 4) ? 'Statutory deductions were worked out from the rates the school entered; check them with your accountant or KRA.' : 'Eduxal records what the school paid; it works out no tax.'}'), style: pw.TextStyle(fontSize: 7.5, color: muted)),
      ]),
    ),
  );
  return doc.save();
}

/// Builds the PDF and asks where to save it.
Future<void> savePayslipPdf(
  BuildContext context, {
  required String school,
  required String name,
  required int month,
  required Map<String, Object?> slip,
  required List<({int kind, String name, int amount})> lines,
  int? paid,
  String? how,
  String? reference,
}) async {
  final s = School.of(context);
  try {
    final employer = [for (final e in s.db.select('SELECT code, employer FROM slip_stat WHERE run = ? AND user = ?', [slip['run'], slip['user']])) if ((e['employer'] as int? ?? 0) > 0) (name: '${e['code']}'.toUpperCase(), amount: e['employer'] as int)];
    final bytes = await payslipPdf(school: school, name: name, month: month, slip: slip, lines: lines, cash: s.cash, paid: paid, how: how, reference: reference, employer: employer);
    final file = 'payslip-${monthName(month)}-$name'.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-');
    final path = await FilePicker.platform.saveFile(dialogTitle: 'Save the payslip', fileName: '$file.pdf', type: FileType.custom, allowedExtensions: const ['pdf'], bytes: bytes);
    if (path == null) return;
    final f = File(path);
    if (!await f.exists() || await f.length() == 0) await f.writeAsBytes(bytes);
    done('Payslip saved as a PDF.');
  } catch (e) {
    toast('Could not save the PDF: $e', bad: true);
  }
}
