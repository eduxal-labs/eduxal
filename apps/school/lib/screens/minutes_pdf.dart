// The minutes of a meeting as a PDF: who was invited and how they answered, then what each person said (decisions and tasks marked), the decisions and the
// tasks. Minutes written before as one text print as that text.

import 'dart:io';
import 'dart:typed_data';

import 'package:eduxal_core/content.dart' as rich;
import 'package:eduxal_core/eduxal_core.dart' show toast;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../ui/kit.dart';
import '../ui/scope.dart';
import 'meeting_people.dart' show attendanceWords;
import 'minutes_model.dart';

/// An entry as the PDF prints it.
typedef PdfEntry = ({String person, int kind, String said, String? who, int? due, bool done, int at});

// ---------- printing the minutes ----------

bool _unicode = false;
String _latin(String s) => _unicode
    ? s
    : s
          .replaceAll('—', '-')
          .replaceAll('–', '-')
          .replaceAll('’', "'")
          .replaceAll('‘', "'")
          .replaceAll('“', '"')
          .replaceAll('”', '"')
          .replaceAll('…', '...')
          .replaceAll(RegExp(r'[^\x00-\xFF]'), '');

/// The minutes of a meeting as a PDF: who was invited and how they answered, the minutes, the decisions and the tasks.
Future<Uint8List> minutesPdf({
  required String school,
  required String department,
  required String title,
  required int starts,
  String? place,
  required int version,
  int? published,
  required String body,
  String? decisions,
  List<PdfEntry> entries = const [],
  required List<({String name, int state})> people,
  required List<({String what, String who, int? due, bool done})> tasks,
  bool useFonts = true,
}) async {
  pw.ThemeData? theme;
  _unicode = false;
  if (useFonts) {
    try {
      theme = pw.ThemeData.withFont(
        base: pw.Font.ttf(await rootBundle.load('packages/eduxal_core/fonts/Inter.ttf')),
        bold: pw.Font.ttf(await rootBundle.load('packages/eduxal_core/fonts/PlusJakartaSans.ttf')),
      );
      _unicode = true;
    } catch (_) {
      _unicode = false;
    }
  }
  final ink = PdfColors.black, muted = PdfColor.fromInt(0xFF4A4F63);
  pw.Widget para(rich.Para p) => switch (p) {
    rich.TextPara t => pw.Padding(padding: const pw.EdgeInsets.only(bottom: 6), child: _runs(t.inlines, 10.5)),
    rich.ListPara l => pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 6, left: 8),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < l.items.length; i++)
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.SizedBox(width: 16, child: pw.Text(l.ordered ? '${l.start + i}.' : '-', style: const pw.TextStyle(fontSize: 10.5))),
                pw.Expanded(child: _runs(l.items[i], 10.5)),
              ],
            ),
        ],
      ),
    ),
    rich.TablePara t => pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 6),
      child: pw.TableHelper.fromTextArray(
        data: [
          [for (final h in t.head) _latin(rich.plainOf(h))],
          for (final r in t.rows) [for (final c in r) _latin(rich.plainOf(c))],
        ],
        cellStyle: const pw.TextStyle(fontSize: 9.5),
        headerStyle: pw.TextStyle(fontSize: 9.5, fontWeight: pw.FontWeight.bold),
      ),
    ),
    rich.MathPara m => pw.Text(_latin(m.tex), style: const pw.TextStyle(fontSize: 10.5)),
  };
  final doc = pw.Document(theme: theme, title: _latin('$title - minutes'), author: _latin(school), creator: 'Eduxal');
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.fromLTRB(44, 40, 44, 40),
      footer: (c) => pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            _latin(
              'Version $version${published == null ? ' (draft)' : ', published ${DateFormat('d MMM y').format(DateTime.fromMillisecondsSinceEpoch(published))}'}',
            ),
            style: pw.TextStyle(fontSize: 8, color: muted),
          ),
          pw.Text('${c.pageNumber}/${c.pagesCount}', style: pw.TextStyle(fontSize: 8, color: muted)),
        ],
      ),
      build: (c) => [
        pw.Text(
          _latin(school),
          style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: muted),
        ),
        pw.SizedBox(height: 4),
        pw.Text(
          _latin(title),
          style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold, color: ink),
        ),
        pw.Text(
          _latin(
            'Minutes · $department · ${DateFormat('EEEE d MMMM y, HH:mm').format(DateTime.fromMillisecondsSinceEpoch(starts))}${place == null ? '' : ' · $place'}',
          ),
          style: pw.TextStyle(fontSize: 10.5, color: muted),
        ),
        pw.SizedBox(height: 14),
        pw.Text('Attendance', style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 4),
        pw.Wrap(
          spacing: 14,
          runSpacing: 2,
          children: [for (final p in people) pw.Text(_latin('${p.name}: ${attendanceWords[p.state].toLowerCase()}'), style: const pw.TextStyle(fontSize: 9.5))],
        ),
        pw.SizedBox(height: 14),
        if (entries.isEmpty)
          for (final p in rich.parseRich(body)) para(p)
        else
          ..._byPerson(entries),
        if (entries.isEmpty && (decisions ?? '').trim().isNotEmpty) ...[
          pw.SizedBox(height: 8),
          pw.Text('Decisions', style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 4),
          for (final p in rich.parseRich(decisions!)) para(p),
        ],
        if (tasks.isNotEmpty) ...[
          pw.SizedBox(height: 8),
          pw.Text('Tasks', style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 4),
          for (final t in tasks)
            pw.Text(
              _latin(
                '${t.done ? '[x]' : '[ ]'} ${t.what} - ${t.who}${t.due == null ? '' : ', by ${DateFormat('d MMM y').format(DateTime.fromMillisecondsSinceEpoch(t.due!))}'}',
              ),
              style: const pw.TextStyle(fontSize: 10),
            ),
        ],
      ],
    ),
  );
  return doc.save();
}

pw.Widget _runs(List<rich.Inline> xs, double size) => pw.RichText(
  text: pw.TextSpan(
    children: [
      for (final x in xs)
        switch (x) {
          rich.Words w => pw.TextSpan(
            text: _latin(w.text),
            style: pw.TextStyle(
              fontSize: size,
              fontWeight: w.bold ? pw.FontWeight.bold : pw.FontWeight.normal,
              fontStyle: w.italic ? pw.FontStyle.italic : pw.FontStyle.normal,
            ),
          ),
          rich.Maths m => pw.TextSpan(
            text: _latin(m.tex),
            style: pw.TextStyle(fontSize: size),
          ),
        },
    ],
  ),
);

Future<void> printMinutes(
  BuildContext context,
  SchoolCtx s,
  Map<String, Object?> m,
  String department,
  MinutesVersion v,
  List<Map<String, Object?>> invites,
  List<TaskRow> tasks, {
  List<PdfEntry> entries = const [],
}) async {
  try {
    final bytes = await minutesPdf(
      school: s.name,
      department: department,
      title: (m['title'] as String?) ?? '',
      starts: (m['starts'] as int?) ?? 0,
      place: m['place'] as String?,
      version: v.version,
      published: v.published,
      body: v.body,
      decisions: v.decisions,
      entries: entries,
      people: [for (final i in invites) (name: (i['name'] as String?) ?? '', state: (i['attendance'] as int?) ?? 0)],
      tasks: [for (final t in tasks) (what: t.what, who: t.whoName, due: t.due, done: t.done != null)],
    );
    final name = '${m['title']}-minutes'.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-');
    final path = await FilePicker.platform.saveFile(
      dialogTitle: 'Save the minutes',
      fileName: '$name.pdf',
      type: FileType.custom,
      allowedExtensions: const ['pdf'],
      bytes: bytes,
    );
    if (path == null) return;
    final f = File(path);
    if (!await f.exists() || await f.length() == 0) await f.writeAsBytes(bytes);
    done('Minutes saved as a PDF.');
  } catch (e) {
    toast('Could not save the PDF: $e', bad: true);
  }
}

/// What each person said, one person after another (the whole meeting first, then in the order they first spoke), decisions and tasks marked.
List<pw.Widget> _byPerson(List<PdfEntry> entries) {
  final order = <String>[];
  for (final e in entries) {
    if (!order.contains(e.person)) order.add(e.person);
  }
  order.sort((a, b) => a.isEmpty ? (b.isEmpty ? 0 : -1) : (b.isEmpty ? 1 : 0));
  return [
    pw.Text('What was said', style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
    pw.SizedBox(height: 6),
    for (final who in order) ...[
      pw.Text(_latin(who.isEmpty ? 'The whole meeting' : who), style: pw.TextStyle(fontSize: 10.5, fontWeight: pw.FontWeight.bold)),
      pw.SizedBox(height: 2),
      for (final e in entries.where((e) => e.person == who))
        pw.Padding(
          padding: const pw.EdgeInsets.only(left: 8, bottom: 4),
          child: pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.SizedBox(width: 52, child: pw.Text(e.kind == 1 ? 'DECISION' : e.kind == 2 ? 'TASK' : '', style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold))),
              pw.Expanded(
                child: pw.Text(
                  _latin('${e.said}${e.kind == 2 && e.who != null ? ' (${e.who}${e.due == null ? '' : ', by ${DateFormat('d MMM y').format(DateTime.fromMillisecondsSinceEpoch(e.due!))}'})' : ''}'),
                  style: const pw.TextStyle(fontSize: 10.5),
                ),
              ),
            ],
          ),
        ),
      pw.SizedBox(height: 6),
    ],
    pw.SizedBox(height: 2),
    ...[
      if (entries.any((e) => e.kind == 1)) ...[
        pw.Text('Decisions', style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 4),
        for (final e in entries.where((e) => e.kind == 1)) pw.Text(_latin('- ${e.said}'), style: const pw.TextStyle(fontSize: 10.5)),
      ],
    ],
  ];
}
