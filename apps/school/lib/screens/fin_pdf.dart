// The documents of Finance as PDFs, built on the device from the school's rows, so they work offline: receipts (A4, A5 and the 80 mm roll), payment
// vouchers with signature lines, purchase orders, fee statements, and any table (reports, trial balance, hand-in lists, reconciliations).
// Set in the app's own fonts; if they cannot be loaded the built-in Latin-1 fonts are used and text is cleaned of characters they cannot draw.

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../api.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';

final _ink = PdfColor.fromInt(0xFF141A4A), _muted = PdfColor.fromInt(0xFF6B7280), _line = PdfColor.fromInt(0xFFE5E7EB), _teal = PdfColor.fromInt(0xFF00897B), _red = PdfColor.fromInt(0xFFB42318);

/// The head of a document: the school's name, its logo and how to reach it.
class Letterhead {
  const Letterhead(this.name, {this.contact, this.logo});
  final String name;
  final String? contact;
  final Uint8List? logo;
}

/// The school's name, contacts (the line set for its ID cards) and logo, as far as this device has them.
Future<Letterhead> letterhead(BuildContext context) async {
  final s = School.of(context);
  Uint8List? logo;
  try {
    logo = await api.logo(s.id);
    if (logo.isEmpty) logo = null;
  } catch (_) {}
  final contact = s.db.first('SELECT contact FROM idcard LIMIT 1')?['contact'] as String?;
  return Letterhead(s.name, contact: contact != null && contact.trim().isNotEmpty ? contact.trim() : null, logo: logo);
}

String clean(String s) => s.replaceAll('—', '-').replaceAll('–', '-').replaceAll('−', '-').replaceAll('’', "'").replaceAll('‘', "'").replaceAll('“', '"').replaceAll('”', '"').replaceAll('…', '...').replaceAll('·', '-').replaceAll(RegExp(r'[^\x00-\xFF]'), '');

class _Fonts {
  _Fonts(this.theme, this.unicode);
  final pw.ThemeData? theme;
  final bool unicode;
  String t(String s) => unicode ? s : clean(s);
}

Future<_Fonts> _fonts() async {
  try {
    final base = pw.Font.ttf(await rootBundle.load('packages/eduxal_core/fonts/Inter.ttf'));
    final bold = pw.Font.ttf(await rootBundle.load('packages/eduxal_core/fonts/PlusJakartaSans.ttf'));
    return _Fonts(pw.ThemeData.withFont(base: base, bold: bold), true);
  } catch (_) {
    return _Fonts(null, false);
  }
}

// ---- amounts in words ----

const _ones = ['zero', 'one', 'two', 'three', 'four', 'five', 'six', 'seven', 'eight', 'nine', 'ten', 'eleven', 'twelve', 'thirteen', 'fourteen', 'fifteen', 'sixteen', 'seventeen', 'eighteen', 'nineteen'];
const _tens = ['', '', 'twenty', 'thirty', 'forty', 'fifty', 'sixty', 'seventy', 'eighty', 'ninety'];

String _below1000(int n) {
  final out = <String>[];
  if (n >= 100) {
    out.add('${_ones[n ~/ 100]} hundred');
    n %= 100;
    if (n > 0) out.add('and');
  }
  if (n >= 20) {
    out.add(n % 10 == 0 ? _tens[n ~/ 10] : '${_tens[n ~/ 10]}-${_ones[n % 10]}');
  } else if (n > 0 || out.isEmpty) {
    out.add(_ones[n]);
  }
  return out.join(' ');
}

/// A whole number in words: 12350 -> twelve thousand three hundred and fifty.
String numberInWords(int n) {
  if (n < 0) return 'minus ${numberInWords(-n)}';
  if (n < 1000) return _below1000(n);
  const units = [(1000000000000, 'trillion'), (1000000000, 'billion'), (1000000, 'million'), (1000, 'thousand')];
  final parts = <String>[];
  var rest = n;
  for (final (size, name) in units) {
    if (rest >= size) {
      parts.add('${_below1000(rest ~/ size)} $name');
      rest %= size;
    }
  }
  if (rest > 0) parts.add(rest < 100 ? 'and ${_below1000(rest)}' : _below1000(rest));
  return parts.join(' ');
}

/// An amount in cents in words, with the school's currency: "KES twelve thousand three hundred and fifty, and fifty cents only". The comma keeps the whole part apart from the cents.
String amountInWords(int cents, String currency) {
  final whole = cents ~/ 100, rest = cents % 100;
  final w = numberInWords(whole);
  final text = rest == 0 ? w : (whole == 0 ? '${numberInWords(rest)} cents' : '$w, and ${numberInWords(rest)} cents');
  final out = '$currency $text only';
  return out[0].toUpperCase() + out.substring(1);
}

// ---- pieces ----

pw.Widget _head(_Fonts f, Letterhead l, {double size = 12, bool center = false}) => pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, mainAxisAlignment: center ? pw.MainAxisAlignment.center : pw.MainAxisAlignment.start, children: [
  if (l.logo != null) ...[pw.Container(width: size * 3, height: size * 3, child: pw.Image(pw.MemoryImage(l.logo!), fit: pw.BoxFit.contain)), pw.SizedBox(width: 10)],
  pw.Column(crossAxisAlignment: center ? pw.CrossAxisAlignment.center : pw.CrossAxisAlignment.start, children: [
    pw.Text(f.t(l.name), style: pw.TextStyle(fontSize: size + 3, fontWeight: pw.FontWeight.bold, color: _ink)),
    if (l.contact != null) pw.Text(f.t(l.contact!), style: pw.TextStyle(fontSize: size - 3, color: _muted)),
  ]),
]);

pw.Widget _kv(_Fonts f, String k, String v, {double size = 10.5, bool bold = false, PdfColor? color}) => pw.Padding(
  padding: const pw.EdgeInsets.symmetric(vertical: 3),
  child: pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
    pw.SizedBox(width: size * 11, child: pw.Text(f.t(k), style: pw.TextStyle(fontSize: size - 1, color: _muted))),
    pw.Expanded(child: pw.Text(f.t(v), style: pw.TextStyle(fontSize: size, fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal, color: color ?? _ink))),
  ]),
);

String _date(int ms) => DateFormat('d MMM y').format(DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true));

// ---- receipt ----

/// The paper a receipt is printed on.
enum ReceiptSize { a4, a5, roll }

/// A receipt. A reversed one says so across it, a copy says Copy.
Future<Uint8List> receiptPdf({
  required Letterhead head,
  required ReceiptSize size,
  required String number,
  required String student,
  String? admission,
  String? className,
  required int amount,
  required String currency,
  required String Function(int?) cash,
  required String method,
  String? reference,
  String? payer,
  required int paid,
  String? receivedBy,
  int? balanceAfter,
  String? account,
  bool reversed = false,
  String? reversedWhy,
  bool copy = false,
  bool pending = false,
}) async {
  final f = await _fonts();
  final roll = size == ReceiptSize.roll;
  final format = switch (size) {
    ReceiptSize.a4 => PdfPageFormat.a4,
    ReceiptSize.a5 => PdfPageFormat.a5,
    ReceiptSize.roll => const PdfPageFormat(80 * PdfPageFormat.mm, 220 * PdfPageFormat.mm, marginAll: 4 * PdfPageFormat.mm),
  };
  final fs = roll ? 8.5 : size == ReceiptSize.a5 ? 10.0 : 11.0;
  final doc = pw.Document(theme: f.theme, title: f.t('Receipt $number'), author: f.t(head.name), creator: 'Eduxal');
  final stamp = reversed ? 'REVERSED' : pending ? 'NOT CONFIRMED YET' : copy ? 'COPY' : null;
  final body = pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.stretch, children: [
    _head(f, head, size: roll ? 9 : 12, center: roll),
    pw.SizedBox(height: roll ? 8 : 16),
    pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
      pw.Text(f.t('RECEIPT'), style: pw.TextStyle(fontSize: fs + 6, fontWeight: pw.FontWeight.bold, color: _ink)),
      pw.Text(f.t(number), style: pw.TextStyle(fontSize: fs + 3, fontWeight: pw.FontWeight.bold, color: _teal)),
    ]),
    if (stamp != null)
      pw.Container(
        margin: const pw.EdgeInsets.only(top: 6),
        padding: const pw.EdgeInsets.symmetric(vertical: 3, horizontal: 8),
        decoration: pw.BoxDecoration(border: pw.Border.all(color: reversed ? _red : _muted, width: 1.4), borderRadius: pw.BorderRadius.circular(4)),
        child: pw.Text(f.t(stamp), textAlign: pw.TextAlign.center, style: pw.TextStyle(fontSize: fs + 2, fontWeight: pw.FontWeight.bold, color: reversed ? _red : _muted)),
      ),
    pw.Divider(color: _line),
    _kv(f, 'Date', _date(paid), size: fs),
    _kv(f, 'Received from', payer != null && payer.isNotEmpty ? payer : student, size: fs),
    _kv(f, 'For the fees of', '$student${admission != null ? ' (no. $admission)' : ''}${className != null ? ', $className' : ''}', size: fs),
    _kv(f, 'Paid by', method, size: fs),
    if (reference != null && reference.isNotEmpty) _kv(f, 'Reference', reference, size: fs),
    if (account != null) _kv(f, 'Into', account, size: fs),
    pw.Divider(color: _line),
    pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
      pw.Text(f.t('Amount'), style: pw.TextStyle(fontSize: fs, color: _muted)),
      pw.Text(f.t(cash(amount)), style: pw.TextStyle(fontSize: fs + 6, fontWeight: pw.FontWeight.bold, color: reversed ? _red : _ink, decoration: reversed ? pw.TextDecoration.lineThrough : null)),
    ]),
    pw.SizedBox(height: 3),
    pw.Text(f.t(amountInWords(amount, currency)), style: pw.TextStyle(fontSize: fs - 1, color: _muted, fontStyle: pw.FontStyle.italic)),
    if (balanceAfter != null) ...[
      pw.SizedBox(height: 8),
      _kv(f, balanceAfter > 0 ? 'Still owed' : balanceAfter < 0 ? 'In credit' : 'Balance', balanceAfter == 0 ? 'Nothing owed' : cash(balanceAfter.abs()), size: fs, bold: true, color: balanceAfter > 0 ? _red : _teal),
    ],
    if (reversed) ...[
      pw.SizedBox(height: 6),
      pw.Text(f.t('This payment was reversed${reversedWhy != null && reversedWhy.isNotEmpty ? ': $reversedWhy' : ''}. It is not counted.'), style: pw.TextStyle(fontSize: fs - 1, color: _red)),
    ],
    pw.SizedBox(height: roll ? 10 : 22),
    if (receivedBy != null) pw.Text(f.t('Received by ${receivedBy.trim()}'), style: pw.TextStyle(fontSize: fs - 1, color: _muted)),
    pw.SizedBox(height: roll ? 14 : 26),
    pw.Container(height: 0.6, width: roll ? 120 : 180, color: _ink),
    pw.Text(f.t('Signature'), style: pw.TextStyle(fontSize: fs - 2, color: _muted)),
    pw.SizedBox(height: roll ? 8 : 18),
    pw.Text(f.t('Thank you. Keep this receipt. Made with Eduxal on ${_date(DateTime.now().millisecondsSinceEpoch)}.'), style: pw.TextStyle(fontSize: fs - 3, color: _muted)),
  ]);
  doc.addPage(pw.Page(pageFormat: format, margin: roll ? const pw.EdgeInsets.all(8) : pw.EdgeInsets.all(size == ReceiptSize.a5 ? 28 : 44), build: (c) => body));
  return doc.save();
}

// ---- payment voucher ----

/// The voucher of an expense: what was paid, to whom, from which account, with lines to sign.
Future<Uint8List> voucherPdf({
  required Letterhead head,
  required String number,
  required int day,
  required String payee,
  required String category,
  String? department,
  required int amount,
  required String currency,
  required String Function(int?) cash,
  required String method,
  String? reference,
  String? account,
  String? note,
  String? preparedBy,
  String? approvedBy,
  bool reversed = false,
  String? reversedWhy,
}) async {
  final f = await _fonts();
  final doc = pw.Document(theme: f.theme, title: f.t('Payment voucher $number'), author: f.t(head.name), creator: 'Eduxal');
  pw.Widget sign(String who, String? name) => pw.Expanded(
    child: pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 8),
      child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        pw.SizedBox(height: 40),
        pw.Container(height: 0.6, color: _ink),
        pw.Text(f.t(who), style: pw.TextStyle(fontSize: 9, color: _muted)),
        if (name != null) pw.Text(f.t(name), style: pw.TextStyle(fontSize: 9.5, color: _ink)),
      ]),
    ),
  );
  doc.addPage(pw.Page(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.all(44),
    build: (c) => pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.stretch, children: [
      _head(f, head),
      pw.SizedBox(height: 18),
      pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
        pw.Text(f.t('PAYMENT VOUCHER'), style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold, color: _ink)),
        pw.Text(f.t(number), style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: _teal)),
      ]),
      if (reversed) pw.Padding(padding: const pw.EdgeInsets.only(top: 6), child: pw.Text(f.t('REVERSED${reversedWhy != null ? ': $reversedWhy' : ''}'), style: pw.TextStyle(fontSize: 11, color: _red, fontWeight: pw.FontWeight.bold))),
      pw.Divider(color: _line),
      _kv(f, 'Date', _date(day)),
      _kv(f, 'Paid to', payee),
      _kv(f, 'For', category),
      if (department != null) _kv(f, 'Department', department),
      _kv(f, 'Paid by', method),
      if (account != null) _kv(f, 'From account', account),
      if (reference != null && reference.isNotEmpty) _kv(f, 'Reference', reference),
      if (note != null && note.isNotEmpty) _kv(f, 'Note', note),
      pw.Divider(color: _line),
      pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
        pw.Text(f.t('Amount'), style: pw.TextStyle(fontSize: 11, color: _muted)),
        pw.Text(f.t(cash(amount)), style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold, color: _ink)),
      ]),
      pw.SizedBox(height: 3),
      pw.Text(f.t(amountInWords(amount, currency)), style: pw.TextStyle(fontSize: 10, color: _muted, fontStyle: pw.FontStyle.italic)),
      pw.SizedBox(height: 30),
      pw.Row(children: [sign('Prepared by', preparedBy), sign('Approved by', approvedBy), sign('Received by (payee)', null)]),
      pw.Spacer(),
      pw.Text(f.t('Made with Eduxal on ${_date(DateTime.now().millisecondsSinceEpoch)}. Eduxal records what the school paid; it sends no money.'), style: pw.TextStyle(fontSize: 7.5, color: _muted)),
    ]),
  ));
  return doc.save();
}

// ---- tables: statements, reports, lists ----

/// Any table as a PDF: a title, a line under it, columns (the first is words, the others numbers on the right), rows and a row of sums. Sections are
/// rows drawn as headings. Long tables run over pages with the heading repeated.
Future<Uint8List> tablePdf({
  required Letterhead head,
  required String title,
  String? subtitle,
  List<String> notes = const [],
  required List<String> heads,
  required List<List<String>> rows,
  List<String>? sums,
  Set<int> strong = const {},
  bool landscape = false,
  List<String> footer = const [],
}) async {
  final f = await _fonts();
  final doc = pw.Document(theme: f.theme, title: f.t(title), author: f.t(head.name), creator: 'Eduxal');
  final cols = heads.length;
  pw.Widget cell(String t, int c, {bool bold = false, bool header = false}) => pw.Expanded(
    flex: c == 0 ? 4 : 2,
    child: pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 4, horizontal: 4),
      child: pw.Text(f.t(header ? t.toUpperCase() : t), textAlign: c == 0 ? pw.TextAlign.left : pw.TextAlign.right, style: pw.TextStyle(fontSize: header ? 7.5 : 9.5, color: header ? _muted : _ink, fontWeight: bold || header ? pw.FontWeight.bold : pw.FontWeight.normal)),
    ),
  );
  pw.Widget line(List<String> cells, {bool bold = false, bool header = false, bool total = false}) => pw.Container(
    decoration: pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(color: header || total ? _ink : _line, width: header || total ? 0.8 : 0.4))),
    child: pw.Row(children: [for (var c = 0; c < cols; c++) cell(c < cells.length ? cells[c] : '', c, bold: bold || total, header: header)]),
  );
  doc.addPage(pw.MultiPage(
    pageFormat: landscape ? PdfPageFormat.a4.landscape : PdfPageFormat.a4,
    margin: const pw.EdgeInsets.fromLTRB(36, 32, 36, 36),
    footer: (c) => pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
      pw.Text(f.t('Made with Eduxal on ${_date(DateTime.now().millisecondsSinceEpoch)}'), style: pw.TextStyle(fontSize: 7.5, color: _muted)),
      pw.Text(f.t('Page ${c.pageNumber} of ${c.pagesCount}'), style: pw.TextStyle(fontSize: 7.5, color: _muted)),
    ]),
    build: (c) => [
      _head(f, head, size: 11),
      pw.SizedBox(height: 14),
      pw.Text(f.t(title), style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold, color: _ink)),
      if (subtitle != null) pw.Text(f.t(subtitle), style: pw.TextStyle(fontSize: 10.5, color: _muted)),
      for (final n in notes) pw.Padding(padding: const pw.EdgeInsets.only(top: 3), child: pw.Text(f.t(n), style: pw.TextStyle(fontSize: 9.5, color: _ink))),
      pw.SizedBox(height: 10),
      line(heads, header: true),
      for (var i = 0; i < rows.length; i++) line(rows[i], bold: strong.contains(i)),
      if (sums != null) line(sums, total: true),
      if (footer.isNotEmpty) pw.SizedBox(height: 16),
      for (final t in footer) pw.Text(f.t(t), style: pw.TextStyle(fontSize: 9, color: _muted)),
    ],
  ));
  return doc.save();
}

/// Fee statements, one page for each student: what was charged and paid, in date order, with the balance after each line.
Future<Uint8List> statementsPdf({
  required Letterhead head,
  required String title,
  required List<({String name, String? number, String? className, int opening, int closing, List<List<String>> rows})> students,
  required String Function(int?) cash,
}) async {
  final f = await _fonts();
  final doc = pw.Document(theme: f.theme, title: f.t(title), author: f.t(head.name), creator: 'Eduxal');
  pw.Widget cell(String t, int c, {bool bold = false, bool header = false}) => pw.Expanded(
    flex: c == 1 ? 5 : c == 0 ? 3 : 3,
    child: pw.Padding(padding: const pw.EdgeInsets.symmetric(vertical: 4, horizontal: 4), child: pw.Text(f.t(header ? t.toUpperCase() : t), textAlign: c >= 2 ? pw.TextAlign.right : pw.TextAlign.left, style: pw.TextStyle(fontSize: header ? 7.5 : 9.5, fontWeight: bold || header ? pw.FontWeight.bold : pw.FontWeight.normal, color: header ? _muted : _ink))),
  );
  pw.Widget row(List<String> cells, {bool header = false, bool bold = false}) => pw.Container(
    decoration: pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(color: header || bold ? _ink : _line, width: header || bold ? 0.8 : 0.4))),
    child: pw.Row(children: [for (var c = 0; c < 5; c++) cell(c < cells.length ? cells[c] : '', c, header: header, bold: bold)]),
  );
  for (final st in students) {
    doc.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.fromLTRB(40, 36, 40, 36),
      footer: (c) => pw.Text(f.t('Made with Eduxal on ${_date(DateTime.now().millisecondsSinceEpoch)}. Page ${c.pageNumber} of ${c.pagesCount}'), style: pw.TextStyle(fontSize: 7.5, color: _muted)),
      build: (c) => [
        _head(f, head, size: 11),
        pw.SizedBox(height: 14),
        pw.Text(f.t('FEE STATEMENT'), style: pw.TextStyle(fontSize: 17, fontWeight: pw.FontWeight.bold, color: _ink)),
        pw.Text(f.t('${st.name}${st.number != null ? ' (no. ${st.number})' : ''}${st.className != null ? ', ${st.className}' : ''}'), style: pw.TextStyle(fontSize: 11, color: _muted)),
        pw.SizedBox(height: 10),
        row(['Date', 'Entry', 'Charged', 'Paid', 'Balance'], header: true),
        if (st.opening != 0) row(['', 'Brought forward', '', '', cash(st.opening)]),
        for (final r in st.rows) row(r),
        row(['', st.closing > 0 ? 'Owed now' : st.closing < 0 ? 'In credit' : 'Nothing owed', '', '', cash(st.closing.abs())], bold: true),
      ],
    ));
  }
  if (students.isEmpty) doc.addPage(pw.Page(build: (c) => pw.Text(f.t('No students.'))));
  return doc.save();
}

/// A purchase order: who it is for, the lines with prices and the total.
Future<Uint8List> orderPdf({
  required Letterhead head,
  required String number,
  required int day,
  required String supplier,
  String? supplierContact,
  required String title,
  required List<List<String>> lines,
  required int total,
  required String Function(int?) cash,
  String? note,
  String? orderedBy,
  bool cancelled = false,
}) async {
  final f = await _fonts();
  final doc = pw.Document(theme: f.theme, title: f.t('Order $number'), author: f.t(head.name), creator: 'Eduxal');
  pw.Widget cell(String t, int c, {bool bold = false, bool header = false}) => pw.Expanded(
    flex: c == 0 ? 5 : 2,
    child: pw.Padding(padding: const pw.EdgeInsets.symmetric(vertical: 4, horizontal: 4), child: pw.Text(f.t(header ? t.toUpperCase() : t), textAlign: c == 0 ? pw.TextAlign.left : pw.TextAlign.right, style: pw.TextStyle(fontSize: header ? 7.5 : 9.5, fontWeight: bold || header ? pw.FontWeight.bold : pw.FontWeight.normal, color: header ? _muted : _ink))),
  );
  pw.Widget row(List<String> cells, {bool header = false, bool bold = false}) => pw.Container(
    decoration: pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(color: header ? _ink : _line, width: header ? 0.8 : 0.4))),
    child: pw.Row(children: [for (var c = 0; c < 4; c++) cell(c < cells.length ? cells[c] : '', c, header: header, bold: bold)]),
  );
  doc.addPage(pw.Page(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.all(44),
    build: (c) => pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.stretch, children: [
      _head(f, head),
      pw.SizedBox(height: 18),
      pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
        pw.Text(f.t('PURCHASE ORDER'), style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold, color: _ink)),
        pw.Text(f.t(number), style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: _teal)),
      ]),
      if (cancelled) pw.Text(f.t('CANCELLED'), style: pw.TextStyle(fontSize: 12, color: _red, fontWeight: pw.FontWeight.bold)),
      pw.Divider(color: _line),
      _kv(f, 'Date', _date(day)),
      _kv(f, 'To', supplier),
      if (supplierContact != null) _kv(f, 'Contact', supplierContact),
      _kv(f, 'For', title),
      pw.SizedBox(height: 10),
      row(['Item', 'Quantity', 'Price', 'Amount'], header: true),
      for (final l in lines) row(l),
      row(['Total', '', '', cash(total)], bold: true),
      if (note != null && note.isNotEmpty) pw.Padding(padding: const pw.EdgeInsets.only(top: 10), child: pw.Text(f.t(note), style: pw.TextStyle(fontSize: 10, color: _ink))),
      pw.SizedBox(height: 40),
      pw.Row(children: [
        pw.Expanded(child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [pw.Container(height: 0.6, width: 170, color: _ink), pw.Text(f.t('Ordered by${orderedBy != null ? ' $orderedBy' : ''}'), style: pw.TextStyle(fontSize: 9, color: _muted))])),
        pw.Expanded(child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [pw.Container(height: 0.6, width: 170, color: _ink), pw.Text(f.t('Received for the supplier'), style: pw.TextStyle(fontSize: 9, color: _muted))])),
      ]),
    ]),
  ));
  return doc.save();
}

// ---- saving ----

/// Asks where to save the PDF (or any file) and writes it.
Future<void> saveFile(BuildContext context, {required String title, required String name, required Uint8List bytes, List<String> extensions = const ['pdf'], String said = 'Saved.'}) async {
  try {
    final file = name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9.]+'), '-').replaceAll(RegExp(r'-+'), '-');
    final path = await FilePicker.platform.saveFile(dialogTitle: title, fileName: file, type: FileType.custom, allowedExtensions: extensions, bytes: bytes);
    if (path == null) return;
    final f = File(path);
    if (!await f.exists() || await f.length() == 0) await f.writeAsBytes(bytes);
    done(said);
  } catch (e) {
    toast('Could not save: $e', bad: true);
  }
}

/// CSV text of a table: quotes where needed, numbers as plain decimals.
String csvOf(List<String> heads, List<List<String>> rows, [List<String>? sums]) {
  String q(String v) => v.contains(RegExp(r'[",\n]')) ? '"${v.replaceAll('"', '""')}"' : v;
  return [heads, ...rows, if (sums != null) sums].map((r) => r.map(q).join(',')).join('\r\n');
}

/// A table as an Excel (.xlsx) file: one sheet, text cells (numbers as numbers where they are plain). Built by hand so nothing leaves the device.
Uint8List xlsxOf(String sheet, List<String> heads, List<List<String>> rows, [List<String>? sums]) {
  String esc(String v) => v.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;').replaceAll('"', '&quot;');
  String colName(int i) => String.fromCharCode(65 + i % 26);
  final all = [heads, ...rows, if (sums != null) sums];
  final xml = StringBuffer('<?xml version="1.0" encoding="UTF-8" standalone="yes"?><worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main"><sheetData>');
  for (var r = 0; r < all.length; r++) {
    xml.write('<row r="${r + 1}">');
    for (var c = 0; c < all[r].length; c++) {
      final v = all[r][c], n = double.tryParse(v);
      final ref = '${colName(c)}${r + 1}';
      final number = n != null && r > 0 && c > 0 && RegExp(r'^-?(0|[1-9]\d*)(\.\d+)?$').hasMatch(v);
      xml.write(number ? '<c r="$ref"><v>$v</v></c>' : '<c r="$ref" t="inlineStr"><is><t>${esc(v)}</t></is></c>');
    }
    xml.write('</row>');
  }
  xml.write('</sheetData></worksheet>');
  return _zip({
    '[Content_Types].xml': '<?xml version="1.0" encoding="UTF-8"?><Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types"><Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/><Default Extension="xml" ContentType="application/xml"/><Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/><Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/></Types>',
    '_rels/.rels': '<?xml version="1.0" encoding="UTF-8"?><Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/></Relationships>',
    'xl/workbook.xml': '<?xml version="1.0" encoding="UTF-8"?><workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships"><sheets><sheet name="${esc(sheet.length > 30 ? sheet.substring(0, 30) : sheet)}" sheetId="1" r:id="rId1"/></sheets></workbook>',
    'xl/_rels/workbook.xml.rels': '<?xml version="1.0" encoding="UTF-8"?><Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet1.xml"/></Relationships>',
    'xl/worksheets/sheet1.xml': xml.toString(),
  });
}

Uint8List _zip(Map<String, String> files) {
  // A zip with stored (not compressed) entries: simple, and every spreadsheet program reads it.
  final out = BytesBuilder();
  final central = BytesBuilder();
  var count = 0;
  int crc(List<int> data) {
    var c = 0xFFFFFFFF;
    for (final b in data) {
      c ^= b;
      for (var k = 0; k < 8; k++) {
        c = (c & 1) != 0 ? (c >> 1) ^ 0xEDB88320 : c >> 1;
      }
    }
    return c ^ 0xFFFFFFFF;
  }

  void u16(BytesBuilder b, int v) => b.add([v & 0xFF, (v >> 8) & 0xFF]);
  void u32(BytesBuilder b, int v) => b.add([v & 0xFF, (v >> 8) & 0xFF, (v >> 16) & 0xFF, (v >> 24) & 0xFF]);
  for (final e in files.entries) {
    final name = utf8.encode(e.key), data = Uint8List.fromList(utf8.encode(e.value)), sum = crc(data), at = out.length;
    out.add([0x50, 0x4B, 3, 4]);
    u16(out, 20); u16(out, 0); u16(out, 0); u16(out, 0); u16(out, 0x21);
    u32(out, sum); u32(out, data.length); u32(out, data.length); u16(out, name.length); u16(out, 0);
    out.add(name);
    out.add(data);
    central.add([0x50, 0x4B, 1, 2]);
    u16(central, 20); u16(central, 20); u16(central, 0); u16(central, 0); u16(central, 0); u16(central, 0x21);
    u32(central, sum); u32(central, data.length); u32(central, data.length); u16(central, name.length); u16(central, 0); u16(central, 0); u16(central, 0); u16(central, 0); u32(central, 0); u32(central, at);
    central.add(name);
    count++;
  }
  final start = out.length, size = central.length;
  out.add(central.toBytes());
  out.add([0x50, 0x4B, 5, 6]);
  u16(out, 0); u16(out, 0); u16(out, count); u16(out, count); u32(out, size); u32(out, start); u16(out, 0);
  return out.toBytes();
}
