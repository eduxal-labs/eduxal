// The pages for print: grade analysis, a class's mark list, subject analysis, a student's progress sheet for the parents' meeting, and the
// attention list. Made on the device from the same numbers as the page, set in the app's own fonts, and shown in the shared preview.

import 'dart:typed_data';

import 'package:eduxal_core/eduxal_core.dart' show gradePrintColours, swatch;
import 'package:flutter/painting.dart' show Color;
import 'package:flutter/services.dart' show rootBundle;
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'attention.dart';
import 'engine.dart';
import 'insights.dart';
import 'model.dart';
import 'series.dart';
import 'student.dart';
import 'ui/env.dart';
import 'value.dart';

class PrintJob {
  PrintJob(this.title, this.file, this.make);
  final String title;
  final String file;
  final Future<Uint8List> Function() make;
}

final _ink = PdfColor.fromInt(0xFF141A4A);
final _muted = PdfColor.fromInt(0xFF5B6075);
final _line = PdfColor.fromInt(0xFFE2E5EA);
final _blue = PdfColor.fromInt(0xFF0B5CAD);
final _orange = PdfColor.fromInt(0xFFB35400);
final _track = PdfColor.fromInt(0xFFE8EBEF);
/// A screen colour as a PDF colour.
PdfColor pdfColour(Color c) => PdfColor(c.r, c.g, c.b);

/// A grade on paper in its colour: a light tint with a line of the swatch and dark letters, so it reads in print and in grey. [swatchNumber] null gives a plain one.
pw.Widget pdfGradeChip(String label, int? swatchNumber, {double size = 8, bool bold = true}) {
  final p = swatchNumber == null ? null : gradePrintColours(swatchNumber);
  return pw.Container(
    padding: pw.EdgeInsets.symmetric(horizontal: size * 0.5, vertical: size * 0.15),
    decoration: pw.BoxDecoration(color: p == null ? null : pdfColour(p.fill), border: p == null ? null : pw.Border.all(color: pdfColour(p.edge), width: 0.7), borderRadius: pw.BorderRadius.circular(size * 0.4)),
    child: pw.Text(_t(label), maxLines: 1, style: pw.TextStyle(fontSize: size, fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal, color: _ink)),
  );
}

/// The colour of a grade on paper: its swatch, the same one the screen shows.
PdfColor _swatch(Scale scale, Band b) => pdfColour(swatch(scale.swatchOf(b)));

PdfColor _on(PdfColor c) => (0.299 * c.red + 0.587 * c.green + 0.114 * c.blue) > 0.62 ? _ink : PdfColors.white;

/// The app's own fonts for a document (null when they cannot be read: the built-in ones are used).
Future<pw.ThemeData?> pdfTheme() => _theme();

Future<pw.ThemeData?> _theme() async {
  try {
    final base = pw.Font.ttf(await rootBundle.load('packages/eduxal_core/fonts/Inter.ttf'));
    final bold = pw.Font.ttf(await rootBundle.load('packages/eduxal_core/fonts/PlusJakartaSans.ttf'));
    return pw.ThemeData.withFont(base: base, bold: bold);
  } catch (_) {
    return null;
  }
}

String _t(String s) => s.replaceAll('−', '-').replaceAll('▲', '+').replaceAll('▼', '-').replaceAll('◆', '').replaceAll('■', '');

/// The page for one document: a header with the school, the title and the day; the page number at the foot.
Future<pw.Document> _doc(String school, String title, String sub) async {
  final doc = pw.Document(theme: await _theme(), title: title, author: school, creator: 'Eduxal');
  return doc;
}

pw.Widget _head(String school, String title, String sub) => pw.Column(
  crossAxisAlignment: pw.CrossAxisAlignment.start,
  children: [
    pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(school, style: pw.TextStyle(fontSize: 10, color: PdfColor.fromInt(0xFF00695C), fontWeight: pw.FontWeight.bold)),
        pw.Text(DateFormat('d MMM y').format(DateTime.now()), style: pw.TextStyle(fontSize: 9, color: _muted)),
      ],
    ),
    pw.SizedBox(height: 4),
    pw.Text(title, style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold, color: _ink)),
    pw.Text(sub, style: pw.TextStyle(fontSize: 11, color: _muted)),
    pw.SizedBox(height: 8),
    pw.Divider(color: _line, height: 1),
    pw.SizedBox(height: 10),
  ],
);

pw.Widget _foot(pw.Context c, String note) => pw.Row(
  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
  children: [
    pw.Expanded(child: pw.Text(note, style: pw.TextStyle(fontSize: 7.5, color: _muted))),
    pw.SizedBox(width: 12),
    pw.Text('${c.pageNumber}/${c.pagesCount}', style: pw.TextStyle(fontSize: 7.5, color: _muted)),
  ],
);

pw.Widget _tile(String label, String value, String note) => pw.Expanded(
  child: pw.Container(
    margin: const pw.EdgeInsets.only(right: 8),
    padding: const pw.EdgeInsets.all(10),
    decoration: pw.BoxDecoration(border: pw.Border.all(color: _line), borderRadius: pw.BorderRadius.circular(8)),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(_t(label).toUpperCase(), style: pw.TextStyle(fontSize: 7.5, color: _muted, letterSpacing: 0.5)),
        pw.SizedBox(height: 3),
        pw.Text(_t(value), style: pw.TextStyle(fontSize: value.length > 9 ? 13 : 19, fontWeight: pw.FontWeight.bold, color: _ink)),
        pw.Text(_t(note), style: pw.TextStyle(fontSize: 8, color: _muted)),
      ],
    ),
  ),
);

pw.Widget _title(String s) => pw.Padding(padding: const pw.EdgeInsets.only(top: 14, bottom: 6), child: pw.Text(s, style: pw.TextStyle(fontSize: 12.5, fontWeight: pw.FontWeight.bold, color: _ink)));

/// A bar of a percent with its label and value; [mark] a line at another percent.
pw.Widget _bar(String label, double? pct, String value, {String? sub, double? mark, PdfColor? color}) => pw.Padding(
  padding: const pw.EdgeInsets.symmetric(vertical: 3),
  child: pw.Row(
    crossAxisAlignment: pw.CrossAxisAlignment.center,
    children: [
      pw.SizedBox(
        width: 120,
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(_t(label), style: pw.TextStyle(fontSize: 9.5, fontWeight: pw.FontWeight.bold, color: _ink)),
            if (sub != null) pw.Text(_t(sub), style: pw.TextStyle(fontSize: 7.5, color: _muted)),
          ],
        ),
      ),
      pw.Expanded(
        child: pw.LayoutBuilder(
          builder: (c, box) {
            final w = box!.maxWidth;
            return pw.Stack(
              children: [
                pw.Container(height: 10, width: w, decoration: pw.BoxDecoration(color: _track, borderRadius: pw.BorderRadius.circular(5))),
                if (pct != null) pw.Container(height: 10, width: (w * pct / 100).clamp(6, w).toDouble(), decoration: pw.BoxDecoration(color: color ?? _blue, borderRadius: pw.BorderRadius.circular(5))),
                if (mark != null) pw.Positioned(left: w * mark / 100, top: -2, child: pw.Container(width: 1.6, height: 14, color: _ink)),
              ],
            );
          },
        ),
      ),
      pw.SizedBox(width: 8),
      pw.SizedBox(width: 38, child: pw.Text(_t(value), textAlign: pw.TextAlign.right, style: pw.TextStyle(fontSize: 9.5, fontWeight: pw.FontWeight.bold, color: _ink))),
    ],
  ),
);

pw.Widget _stack(String label, Scale scale, Map<String, int> counts, {String? sub}) {
  final bands = scale.ordered();
  final total = counts.values.fold<int>(0, (a, b) => a + b);
  return pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 3),
    child: pw.Row(
      children: [
        pw.SizedBox(width: 120, child: pw.Text(_t(sub == null ? label : '$label ($sub)'), style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: _ink))),
        pw.Expanded(
          child: total == 0
              ? pw.Container(height: 16, color: _track)
              : pw.Row(
                  children: [
                    for (var i = 0; i < bands.length; i++)
                      if ((counts[bands[i].id] ?? 0) > 0)
                        pw.Expanded(
                          flex: (counts[bands[i].id]! * 1000 / total).round().clamp(1, 1000),
                          child: pw.Container(
                            height: 16,
                            color: _swatch(scale, bands[i]),
                            alignment: pw.Alignment.center,
                            child: pw.Text(counts[bands[i].id]! * 20 < total ? '${counts[bands[i].id]}' : '${bands[i].label} ${counts[bands[i].id]}', maxLines: 1, style: pw.TextStyle(fontSize: 7.5, fontWeight: pw.FontWeight.bold, color: _on(_swatch(scale, bands[i])))),
                          ),
                        ),
                  ],
                ),
        ),
      ],
    ),
  );
}

pw.Widget _bandKey(Scale s) {
  final bands = s.ordered();
  return pw.Wrap(spacing: 10, runSpacing: 3, children: [
    for (var i = 0; i < bands.length; i++)
      pw.Row(mainAxisSize: pw.MainAxisSize.min, children: [
        pw.Container(width: 8, height: 8, color: _swatch(s, bands[i])),
        pw.SizedBox(width: 3),
        pw.Text('${bands[i].label} ${(bands[i].min / (s.unit == 100 ? 1 : 100)).round()}-${(bands[i].max / (s.unit == 100 ? 1 : 100)).round()}%', style: pw.TextStyle(fontSize: 7.5, color: _muted)),
      ]),
  ]);
}

pw.Widget _sentences(List<Insight> list) => pw.Column(
  crossAxisAlignment: pw.CrossAxisAlignment.start,
  children: [
    for (final i in list)
      pw.Container(
        width: double.infinity,
        margin: const pw.EdgeInsets.only(bottom: 5),
        padding: const pw.EdgeInsets.all(8),
        decoration: pw.BoxDecoration(color: PdfColor.fromInt(0xFFF5F6F8), borderRadius: pw.BorderRadius.circular(6)),
        child: pw.Text(_t(i.text), style: pw.TextStyle(fontSize: 10, color: _ink, lineSpacing: 2)),
      ),
  ],
);

/// What the part on show prints, or null where nothing is made for it.
PrintJob? printJob(Env env, PageTab tab) {
  final c = env.c, sel = env.sel;
  final e = sel.exam, gid = sel.grade;
  if (e == null || gid == null) return null;
  final g = c.lens.grade(e, gid);
  if (g == null) return null;
  final ex = c.ds.exam(e)!;
  final exName = c.ds.examTitle(ex);
  final school = c.s.name;
  final beforeExam = c.lens.before(e, gid);
  final prev = beforeExam == null ? null : c.lens.grade(beforeExam.id, gid);
  String safe(String s) => s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-');
  switch (tab) {
    case PageTab.overview:
    case PageTab.grade:
      if (!c.reach.seesGrade(gid) && !c.reach.everything) return null;
      return PrintJob('Grade analysis', '${safe('${g.grade.name} $exName analysis')}.pdf', () => _gradePdf(env, g, prev, school, exName));
    case PageTab.klass:
      final cr = sel.cls == null ? null : g.classes[sel.cls];
      if (cr == null || !c.reach.seesClass(cr.cls.id)) return null;
      return PrintJob('Mark list', '${safe('${cr.cls.name} $exName mark list')}.pdf', () => _classPdf(env, g, cr, prev, school, exName));
    case PageTab.subject:
      final subs = c.subjects(e, gid, cls: sel.cls);
      if (subs.isEmpty) return null;
      final sid = subs.any((s) => s.id == sel.subject) ? sel.subject! : subs.first.id;
      return PrintJob('Subject analysis', '${safe('${c.name(sid)} $exName analysis')}.pdf', () => _subjectPdf(env, g, prev, sid, school, exName));
    case PageTab.student:
      final st = sel.student;
      if (st == null || c.ds.student(st) == null) return null;
      return PrintJob('Progress sheet', '${safe('${c.ds.student(st)!.name} progress')}.pdf', () => studentSheet(env, st, school));
    case PageTab.attention:
      return PrintJob('Attention list', '${safe('${g.grade.name} $exName attention')}.pdf', () => _attentionPdf(env, g, prev, school, exName));
    case PageTab.topics:
    case PageTab.compare:
      return null;
  }
}

Future<Uint8List> _gradePdf(Env env, GradeResult g, GradeResult? prev, String school, String exName) async {
  final c = env.c, sel = env.sel;
  final doc = await _doc(school, 'Grade analysis', exName);
  final sentences = c.sentences(Sel(exam: sel.exam, grade: sel.grade), limit: 6);
  final classes = [for (final k in g.classes.values) if (c.reach.seesClass(k.cls.id)) k]..sort((a, b) => b.stat.mean.compareTo(a.stat.mean));
  final subs = g.subjects.values.where((s) => s.grade.stat.n > 0).toList()..sort((a, b) => b.grade.stat.mean.compareTo(a.grade.stat.mean));
  final d = prev == null || prev.stat.n == 0 ? null : g.stat.mean - prev.stat.mean;
  final points = [for (final s in g.students) if (s.hasMarks) s.points];
  doc.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.fromLTRB(40, 34, 40, 34),
    footer: (x) => _foot(x, 'Made with Eduxal from the marks on this device. Absent is not counted as 0; missing marks are left out.'),
    build: (x) => [
      _head(school, '${g.grade.name}: analysis of ${_t(exName)}', '${g.stat.n} students with marks'),
      pw.Row(children: [
        _tile('Mean', pc(g.stat.mean, digits: 1), d == null ? (g.blend ? 'worked out from other exams' : 'First exam with marks') : '${signed(d, digits: 1)} points since the exam before'),
        _tile('Mean points', points.isEmpty ? '-' : (points.reduce((a, b) => a + b) / points.length).toStringAsFixed(1), 'over ${plural(g.subjects.length, 'subject')}'),
        _tile('Marks missing', '${g.missingMarks}', g.blend ? 'too little to work them out' : '${g.absentPapers} papers absent'),
        _tile('Spread', '${(g.stat.iqr / 100).toStringAsFixed(0)} pts', 'middle half ${pc(g.stat.q1)} to ${pc(g.stat.q3)}'),
      ]),
      _title('What matters'),
      if (sentences.isEmpty) pw.Text('Nothing stands out.', style: pw.TextStyle(fontSize: 10, color: _muted)) else _sentences(sentences),
      _title('How the grades are spread'),
      _stack('This exam', g.scale, g.bands, sub: '${g.stat.n}'),
      if (prev != null) _stack('The exam before', prev.scale, prev.bands, sub: '${prev.stat.n}'),
      pw.SizedBox(height: 4),
      _bandKey(g.scale),
      if (classes.length > 1) ...[
        _title('Classes side by side'),
        for (final k in classes) _bar(k.cls.name, k.stat.n == 0 ? null : k.stat.mean / 100, pc(k.stat.mean, digits: 1), sub: '${k.stat.n} students', mark: g.stat.mean / 100),
        pw.Text('Line: the mean of the grade.', style: pw.TextStyle(fontSize: 7.5, color: _muted)),
      ],
      _title('Subjects, strongest first'),
      for (final s in subs) _bar(s.subject.name, s.grade.stat.mean / 100, pc(s.grade.stat.mean, digits: 1), sub: '${s.grade.stat.n} students', mark: g.stat.mean / 100),
      _title('Girls and boys'),
      if (g.girls.n > 0) _bar('Girls', g.girls.mean / 100, pc(g.girls.mean, digits: 1), sub: '${g.girls.n} students'),
      if (g.boys.n > 0) _bar('Boys', g.boys.mean / 100, pc(g.boys.mean, digits: 1), sub: '${g.boys.n} students', color: _orange),
    ],
  ));
  return doc.save();
}

Future<Uint8List> _classPdf(Env env, GradeResult g, ClassResult cr, GradeResult? prev, String school, String exName) async {
  final c = env.c;
  final doc = await _doc(school, 'Mark list', exName);
  final subs = c.subjects(env.sel.exam!, g.grade.id, cls: cr.cls.id).where((s) => cr.subjects[s.id]?.taken != null && cr.subjects[s.id]!.taken > 0).toList();
  final change = prev == null ? const <String, int>{} : studentChange(g, prev, cls: cr.cls.id);
  final heads = ['#', 'Student', for (final s in subs) s.name, 'Total', 'Mean', 'Grade', 'Pts', if (g.scale.ranks) 'Pos', if (prev != null) 'Chg'];
  PdfColor? tint(Band? b) {
    if (b == null || g.scale.bands.every((x) => x.id != b.id)) return null;
    final col = _swatch(g.scale, b);
    return PdfColor(col.red + (1 - col.red) * 0.72, col.green + (1 - col.green) * 0.72, col.blue + (1 - col.blue) * 0.72);
  }
  pw.Widget cell(String s, {bool left = false, PdfColor? bg, bool bold = false}) => pw.Container(
    color: bg,
    padding: const pw.EdgeInsets.symmetric(horizontal: 3, vertical: 3.5),
    alignment: left ? pw.Alignment.centerLeft : pw.Alignment.center,
    child: pw.Text(_t(s), maxLines: 1, style: pw.TextStyle(fontSize: 8, fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal, color: _ink)),
  );
  final rows = <pw.TableRow>[
    pw.TableRow(decoration: pw.BoxDecoration(color: PdfColor.fromInt(0xFFF1F3F6)), children: [for (var i = 0; i < heads.length; i++) pw.Container(padding: const pw.EdgeInsets.all(3), alignment: i == 1 ? pw.Alignment.centerLeft : pw.Alignment.center, child: pw.Text(heads[i], maxLines: 2, style: pw.TextStyle(fontSize: 6.8, fontWeight: pw.FontWeight.bold, color: _muted)))]),
    for (var n = 0; n < cr.students.length; n++)
      () {
        final s = cr.students[n];
        return pw.TableRow(
          decoration: pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(color: _line, width: 0.5))),
          children: [
            cell('${n + 1}'),
            cell(s.student.name, left: true, bold: true),
            for (final sub in subs)
              s.lines[sub.id] == null
                  ? cell(s.misses.any((m) => m.subject == sub.id) ? (s.misses.where((m) => m.subject == sub.id).every((m) => m.absent) ? 'abs' : 'none') : '')
                  : cell('${(s.lines[sub.id]!.score / 100).round()} ${s.lines[sub.id]!.band?.label ?? ''}', bg: tint(s.lines[sub.id]!.band)),
            cell(s.hasMarks ? (s.total / 100).toStringAsFixed(0) : ''),
            cell(s.mean == null ? '' : pc(s.mean, digits: 1), bold: true),
            cell(s.band?.label ?? '', bg: tint(s.band), bold: true),
            cell(s.hasMarks ? '${s.points}' : ''),
            if (g.scale.ranks) cell(s.rank == null ? '' : '${s.rank}/${s.cohort}'),
            if (prev != null) cell(change[s.student.id] == null ? '' : signed(change[s.student.id], digits: 0)),
          ],
        );
      }(),
  ];
  doc.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4.landscape,
    margin: const pw.EdgeInsets.fromLTRB(30, 28, 30, 28),
    footer: (x) => _foot(x, 'Cells are shaded by grade and always show its letter. abs: absent (not counted as 0). none: ${g.blend ? 'too little to work a mark out' : 'no mark yet'}.${g.second ? ' Only the students on the list of this supplementary exam.' : ''}'),
    build: (x) => [
      _head(school, '${cr.cls.name}: mark list', '$exName · ${cr.stat.n} students · mean ${pc(cr.stat.mean, digits: 1)}'),
      pw.Table(
        columnWidths: {0: const pw.FixedColumnWidth(18), 1: const pw.FlexColumnWidth(3.2), for (var i = 2; i < heads.length; i++) i: const pw.FlexColumnWidth(1)},
        children: rows,
      ),
      pw.SizedBox(height: 8),
      _bandKey(g.scale),
    ],
  ));
  return doc.save();
}

Future<Uint8List> _subjectPdf(Env env, GradeResult g, GradeResult? prev, String sid, String school, String exName) async {
  final c = env.c, sel = env.sel;
  final sr = g.subjects[sid]!;
  final doc = await _doc(school, 'Subject analysis', exName);
  final visible = [for (final k in c.classes(g.grade.id)) if (c.reach.seesSubject(k.id, sid) && g.classes[k.id] != null) g.classes[k.id]!];
  final sentences = subjectInsights(c.lens, sel.exam!, g.grade.id, sid, cls: sel.cls, reach: c.reach).take(5).toList();
  final stat = c.reach.seesGrade(g.grade.id) && sel.cls == null ? sr.grade.stat : Stat.of([for (final k in visible) if (sel.cls == null || k.cls.id == sel.cls) ...?sr.byClass[k.cls.id]?.scores]);
  doc.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.fromLTRB(40, 34, 40, 34),
    footer: (x) => _foot(x, 'A class of fewer than $fewStudents students is not judged. Value added compares the same students across their subjects.'),
    build: (x) => [
      _head(school, '${sr.subject.name}: analysis of ${_t(exName)}', g.grade.name),
      pw.Row(children: [
        _tile('Mean', stat.n == 0 ? '-' : pc(stat.mean, digits: 1), '${stat.n} students'),
        _tile('Mean in marks', sr.meanMarks == null ? '-' : sr.meanMarks!.toStringAsFixed(1), g.blend ? 'nothing is sat' : sr.outOf == null ? 'papers differ' : 'of ${sr.outOf}'),
        _tile('Spread', stat.n == 0 ? '-' : '${(stat.iqr / 100).toStringAsFixed(0)} pts', stat.n == 0 ? '' : 'middle half ${pc(stat.q1)} to ${pc(stat.q3)}'),
      ]),
      if (sentences.isNotEmpty) ...[_title('What matters'), _sentences(sentences)],
      if (sr.byPaper.length > 1) ...[
        _title('Papers side by side'),
        for (final p in sr.byPaper.entries) _bar(sr.paperNames[p.key] ?? 'Paper', p.value.n == 0 ? null : p.value.mean / 100, pc(p.value.mean, digits: 1), sub: '${sr.paperMarks[p.key]} marks'),
      ],
      if (!g.second) _title('Classes side by side'),
      if (!g.second) for (final k in visible)
        if (sr.byClass[k.cls.id] case final st? when st.stat.n > 0) _bar(k.cls.name, st.stat.mean / 100, pc(st.stat.mean, digits: 1), sub: [ '${st.stat.n} students', ?c.teacher(k.cls.id, sid, g.grade.id)].join(' · '), mark: c.reach.seesGrade(g.grade.id) ? sr.grade.stat.mean / 100 : null),
      if (!g.second) _title('Value added'),
      if (!g.second) for (final k in visible)
        pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 5),
          child: () {
            final va = valueAdded(c.ds, g, sid, k.cls.id, before: prev);
            final say = va.n == 0 ? 'No marks in other subjects to compare with.' : va.few ? 'Only ${va.n} students: too few to judge.' : va.vsOthers == null ? 'Not enough other subjects to compare.' : !va.clearOthers || va.vsOthers!.abs() < 100 ? 'About the same as in their other subjects (${signed(va.vsOthers, digits: 1)}).' : '${(va.vsOthers!.abs() / 100).toStringAsFixed(1)} points ${va.vsOthers! > 0 ? 'better' : 'worse'} than in their other subjects, set against the whole grade.';
            return pw.Text('${k.cls.name}: $say', style: pw.TextStyle(fontSize: 9.5, color: _ink));
          }(),
        ),
      _title('How the grades are spread'),
      for (final k in visible)
        if (sr.byClass[k.cls.id] case final st?) _stack(k.cls.name, g.scale, st.bands, sub: '${st.stat.n}'),
      pw.SizedBox(height: 4),
      _bandKey(g.scale),
    ],
  ));
  return doc.save();
}

/// The progress sheet of one student for a meeting with their family: their line over the exams, subjects, topics, and the way ahead.
/// Staff print it with the class's mean beside; a family's copy never carries another student's number.
Future<Uint8List> studentSheet(Env env, String student, String school, {bool family = false}) async {
  final c = env.c;
  final st = c.ds.student(student)!;
  final history = family ? familyHistory(c.ds, student) : historyUpTo(staffHistory(c.lens, student), env.sel.exam == null ? null : c.ds.exam(env.sel.exam!));
  final p = profileOf(history);
  final first = st.name.split(' ').first;
  final doc = await _doc(school, 'Progress sheet', st.name);
  final last = p.latest;
  final sentences = studentInsights(history, first, staff: !family, title: c.ds.examTitle);
  final f = forecast([for (final x in p.points) if (x.mean != null) x.mean!]);
  doc.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.fromLTRB(40, 34, 40, 34),
    footer: (x) => _foot(x, 'Made with Eduxal. A forecast is a guide, not a promise.'),
    build: (x) => [
      _head(school, '${st.name}: progress', last == null ? 'No marks yet' : [c.ds.cls(c.ds.classOf(student, last.grade.id) ?? '')?.name ?? last.grade.name, c.ds.examTitle(last.exam)].join(' · ')),
      if (last == null) pw.Text('No marks yet.', style: pw.TextStyle(fontSize: 11, color: _muted)) else ...[
        pw.Row(children: [
          _tile('Mean', pc(last.mean, digits: 1), p.change == null ? '' : '${signed(p.change, digits: 1)} points since the exam before'),
          _tile('Grade', last.bandLabel ?? '-', last.rank == null ? '' : 'Position ${last.rank} of ${last.cohort}'),
          if (p.strongest != null) _tile('Strongest', p.strongest!.name, pc(p.strongest!.score)),
          if (p.weakest != null) _tile(family ? 'Needs practice' : 'Weakest', p.weakest!.name, pc(p.weakest!.score)),
        ]),
        if (sentences.isNotEmpty) ...[_title('In words'), _sentences(sentences.take(5).toList())],
        _title('All exams'),
        for (final x in p.points) _bar(c.ds.examTitle(x.exam), x.mean == null ? null : x.mean! / 100, pc(x.mean), sub: x.bandLabel, mark: family ? null : (x.classMean == null ? null : x.classMean! / 100)),
        if (!family) pw.Text('Line: the class mean.', style: pw.TextStyle(fontSize: 7.5, color: _muted)),
        if (f != null) pw.Padding(padding: const pw.EdgeInsets.only(top: 6), child: pw.Text('Next exam: between ${pc(f.low)} and ${pc(f.high)}, most likely about ${pc(f.expected)} (${f.sureWords}).', style: pw.TextStyle(fontSize: 10, color: _ink))),
        _title('Each subject now'),
        for (final s in p.subjects) _bar(s.name, s.score / 100, pc(s.score), sub: [?s.band, if (s.change != null) '${signed(s.change, digits: 1)} since the exam before'].join(' · '), mark: family ? null : (last.classSubjects[s.key] == null ? null : last.classSubjects[s.key]! / 100)),
        if (!family) pw.Text('Line: the class mean in the subject.', style: pw.TextStyle(fontSize: 7.5, color: _muted)),
      ],
    ],
  ));
  return doc.save();
}

Future<Uint8List> _attentionPdf(Env env, GradeResult g, GradeResult? prev, String school, String exName) async {
  final c = env.c, sel = env.sel;
  final doc = await _doc(school, 'Attention list', exName);
  final att = attentionFor(c.ds, g, before: prev);
  final classes = [for (final k in c.classes(g.grade.id)) if (c.reach.seesClass(k.id) && (sel.cls == null || k.id == sel.cls)) k];
  doc.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.fromLTRB(40, 34, 40, 34),
    footer: (x) => _foot(x, 'Lists come from fixed rules on the numbers: a fall or rise of 5 points, 3 points from the next grade, 20 points under the student\'s own mean, under 40%.'),
    build: (x) => [
      _head(school, '${g.grade.name}: who needs attention', exName),
      for (final k in classes) ...[
        pw.Text(k.name, style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: _ink)),
        for (final why in Why.values)
          if ((att.byClass[k.id]?[why] ?? const <Flag>[]).isNotEmpty) ...[
            _title('${why.titleIn(g)} (${att.byClass[k.id]![why]!.length})'),
            for (final f in att.byClass[k.id]![why]!)
              pw.Container(
                margin: const pw.EdgeInsets.only(bottom: 4),
                padding: const pw.EdgeInsets.only(bottom: 4),
                decoration: pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(color: _line, width: 0.5))),
                child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                  pw.Text(f.student.student.name, style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: _ink)),
                  pw.Text(_t(f.reason), style: pw.TextStyle(fontSize: 9, color: _ink)),
                  pw.Text('Next: ${_t(f.suggestion)}', style: pw.TextStyle(fontSize: 8.5, color: _muted)),
                ]),
              ),
          ],
        pw.SizedBox(height: 12),
      ],
    ],
  ));
  return doc.save();
}
