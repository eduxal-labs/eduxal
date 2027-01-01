// The printed sheets of a timetable, planned as plain boxes and texts before anything is drawn, so that what a sheet looks like can be checked
// (and is, in the tests): every box, line and piece of text has its place in points, a text never leaves its box, no two texts touch, a code is
// never broken inside a word (only after a slash) and the table fills the page to its margins.
//
// Three sheets, after the school's own printed examples:
//   class sheet   - the class's name large on top, its class teacher at the top right, the days down the left (Mo, Tu ...), the code of the subject large
//                   in the middle of each box and the teacher's code small at the lower right.
//   teacher sheet - the teacher's name large on top, the days down the left, the CLASS large in the middle of a box and the subject's code small at the
//                   upper left; the date it was made small under the table.
//   poster        - one page for each day: the day's name in a band across the top of the table, every class down the left with a large short name, its
//                   lessons across. With so many classes that the text would be too small to read from a wall, a day goes on to a second page, broken
//                   between grades, with the head again.
// A subject's sheet is the teacher sheet's cousin (the classes in the middle, the teachers at the lower right).
// A table has a thick frame, a thick line under the head and a thick line after the names; thin lines between the lessons; the head of a lesson has its
// number large and its start and end under it; a break or lunch is a narrower column with its name and times in the head and one empty column below.

import 'dart:math' as math;
import 'dart:ui' show Rect;

import '../data/days.dart';
import '../ui/swatches.dart';
import 'tt_codes.dart';
import 'tt_data.dart';
import 'tt_views.dart';

/// How wide a text is at size 1.
typedef Measure = double Function(String text, bool bold);

enum SheetKind { classSheet, teacherSheet, subjectSheet, poster }

/// A piece of text: its [lines] (a line is a whole code or several joined with a slash; a code is never cut inside), drawn at [size] to fill [rect].
class SheetText {
  SheetText(this.lines, this.rect, this.size, {this.bold = false, this.align = SheetAlign.center, this.rotated = false, this.role = ''});
  final List<String> lines;
  final Rect rect;
  final double size;
  final bool bold;
  final SheetAlign align;

  /// Turned a quarter, reading upwards (the name of a break in its narrow head).
  final bool rotated;

  /// What it is: 'code', 'corner', 'name', 'title', 'school', 'number', 'time', 'key', 'band', 'date', 'teacher', 'break'.
  final String role;
}

enum SheetAlign { left, center, right }

class SheetCell {
  const SheetCell(this.rect, {this.fill, this.kind = 'lesson'});
  final Rect rect;

  /// 0xAARRGGBB, or null for the paper.
  final int? fill;

  /// 'lesson' (a box that may hold a lesson), 'free', 'away' (another class's bell times), 'head', 'name', 'band'.
  final String kind;
}

class SheetLine {
  const SheetLine(this.x1, this.y1, this.x2, this.y2, this.width);
  final double x1, y1, x2, y2, width;
}

class SheetPage {
  SheetPage({required this.width, required this.height, required this.margin, required this.table, required this.kind});
  final double width, height, margin;

  /// The table, frame included.
  final Rect table;
  final SheetKind kind;
  final cells = <SheetCell>[];
  final lines = <SheetLine>[];
  final texts = <SheetText>[];

  /// The boxes that hold lessons, with the columns they cover (a double lesson is one).
  final boxes = <SheetBox>[];

  /// The whole of what is drawn, for the test of "fills the page": the lowest point of anything.
  double bottom = 0;

  /// The columns: x of the left edge and width, and whether a lesson column.
  final columns = <({double x, double w, bool lesson})>[];
  final rowRects = <Rect>[];
  String? note;
}

/// A box with lessons in it (the lessons at one time of one row, a double being one box over its columns).
class SheetBox {
  SheetBox(this.rect, this.first, this.last, this.lessons, this.row);
  final Rect rect;
  final int first, last;
  final List<TtLesson> lessons;
  final int row;
}

// ---------------------------------------------------------------------------------------------------------------------------------

/// The parts of a lesson (class, subject, teacher), made from its lists when it has none of its own.
List<TtPart> partsOf(TtLesson l) {
  if (l.parts.isNotEmpty) return l.parts;
  return [
    for (final s in l.streams) (stream: s, subject: l.subjects.isEmpty ? '' : l.subjects.first, teacher: l.teachers.isEmpty ? '' : l.teachers.first),
  ];
}

List<String> _uniq(Iterable<String> x) => {for (final s in x) if (s.isNotEmpty) s}.toList();

/// What a box says, for each kind of sheet: the large code in the middle, and the small one in its corner.
({List<String> centre, List<String> corner, List<String> subjects}) boxWords(TtBook b, TtCodes c, SheetKind kind, List<TtLesson> lessons, {String? ref}) {
  final parts = [for (final l in lessons) ...partsOf(l)];
  Iterable<TtPart> mine = parts;
  switch (kind) {
    case SheetKind.classSheet:
      if (ref != null) mine = parts.where((p) => p.stream == ref);
      if (mine.isEmpty) mine = parts;
      return (centre: c.subjects(_uniq(mine.map((p) => p.subject))), corner: c.teachers(_uniq(mine.map((p) => p.teacher))), subjects: _uniq(mine.map((p) => p.subject)));
    case SheetKind.poster:
      if (ref != null) mine = parts.where((p) => p.stream == ref);
      if (mine.isEmpty) mine = parts;
      return (centre: c.subjects(_uniq(mine.map((p) => p.subject))), corner: c.teachers(_uniq(mine.map((p) => p.teacher))), subjects: _uniq(mine.map((p) => p.subject)));
    case SheetKind.teacherSheet:
      if (ref != null) mine = parts.where((p) => p.teacher == ref);
      if (mine.isEmpty) mine = parts;
      return (centre: c.streams(_uniq(mine.map((p) => p.stream))), corner: c.subjects(_uniq(mine.map((p) => p.subject))), subjects: _uniq(mine.map((p) => p.subject)));
    case SheetKind.subjectSheet:
      if (ref != null) mine = parts.where((p) => p.subject == ref);
      if (mine.isEmpty) mine = parts;
      return (centre: c.streams(_uniq(mine.map((p) => p.stream))), corner: c.teachers(_uniq(mine.map((p) => p.teacher))), subjects: _uniq(mine.map((p) => p.subject)));
  }
}

/// A line of codes laid out: one line, or after a slash on two or three, whichever lets the letters be largest.
class TtFit {
  TtFit(this.lines, this.size, this.w, this.h);
  final List<String> lines;
  final double size;
  final double w, h;
}

const _lineH = 1.06;

/// Codes joined by [sep] ('/' for the middle, ' / ' for the corner), as large as [maxSize] allows inside [w] x [h]. Lines break only after a slash.
TtFit fitCodes(List<String> codes, Measure m, bool bold, double w, double h, double maxSize, {String sep = '/', double minSize = 3.5}) {
  if (codes.isEmpty) return TtFit(const [], 0, 0, 0);
  TtFit? best;
  final shown = sep.trim();
  for (var n = 1; n <= math.min(codes.length, 4); n++) {
    // n lines; as even as the codes allow
    final per = (codes.length / n).ceil();
    final lines = <String>[];
    for (var i = 0; i < codes.length; i += per) {
      final part = codes.sublist(i, math.min(codes.length, i + per));
      lines.add(part.join(sep) + (i + per < codes.length ? shown : ''));
    }
    final widest = lines.fold<double>(0, (a, s) => math.max(a, m(s, bold)));
    if (widest <= 0) continue;
    final size = math.min(maxSize, math.min(w / widest, h / (lines.length * _lineH)));
    if (best == null || size > best.size + 0.01) best = TtFit(lines, size, widest * size, lines.length * _lineH * size);
  }
  final f = best!;
  return f.size < minSize ? TtFit(f.lines, math.max(f.size, 1.5), f.w, f.h) : f;
}

// ---------------------------------------------------------------------------------------------------------------------------------

class _Row {
  _Row(this.label, this.lessons, this.has, this.ref, {this.gradeBreak = false});
  final String label;
  final List<TtLesson> lessons;
  final Set<(int, int)>? has;
  final String? ref;

  /// A heavier line above it (the first class of a grade).
  final bool gradeBreak;
}

class SheetOptions {
  const SheetOptions({required this.width, required this.height, required this.colour, required this.measure, required this.school, required this.made, this.day = 0});
  final double width, height;
  final bool colour;
  final Measure measure;
  final String school;

  /// The date it was made, as it is printed.
  final String made;

  /// For a poster: 0 every day, else the weekday.
  final int day;
}

String _hm(int m) => '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';

/// The pages of a class, teacher or subject sheet or of a poster. [layout] is the view's own (days down the left for the first three).
List<SheetPage> planSheet(TtBook b, SheetKind kind, TtLayout layout, SheetOptions o, {String? ref, String? title, required int? Function(String) subjectColour}) {
  final codes = TtCodes.of(b);
  if (kind == SheetKind.poster) return _poster(b, codes, layout, o, subjectColour);
  final rows = [
    for (final r in layout.rows) _Row(TtCodes.day(r.day), r.lessons, r.has, ref),
  ];
  final name = title ?? '';
  return [_page(b, codes, kind, layout, rows, o, ref: ref, title: name, subjectColour: subjectColour)];
}

// --- the poster: a page (or more) for each day -------------------------------------------------------------------------------------

List<SheetPage> _poster(TtBook b, TtCodes codes, TtLayout layout, SheetOptions o, int? Function(String) colourOf) {
  final k = _k(o);
  final days = <int>[];
  for (final r in layout.rows) {
    if (!days.contains(r.day) && (o.day == 0 || o.day == r.day)) days.add(r.day);
  }
  final pages = <SheetPage>[];
  final margin = 22.0 * k;
  // the least a class row may be: so that its large letters can still be read from a wall
  final minRow = 0.036 * o.height;
  for (final d in days) {
    final dayRows = [for (final r in layout.rows) if (r.day == d) r];
    // the lessons of that day only decide the times that show
    final cols = b.columns([for (final r in dayRows) ...r.lessons], [for (final r in dayRows) if (r.stream != null) r.stream!]);
    final lay = TtLayout(cols: cols, rows: dayRows, leftTitles: const ['Class']);
    final foot = _footer(b, codes, SheetKind.poster, o, k, [for (final r in dayRows) ...r.lessons], [for (final r in dayRows) r.stream!], dayRows.length);
    final head = 11.0 * k + 3 * k;
    final headRow = _headHeight(o, k);
    final band = _bandHeight(o, k);
    final avail = o.height - 2 * margin - head - foot.height - headRow - band;
    final capacity = math.max(1, (avail / minRow).floor());
    final groups = _grades(dayRows);
    final chunks = _balance(groups, capacity);
    for (var i = 0; i < chunks.length; i++) {
      final rows = [
        for (final r in chunks[i])
          _Row(codes.stream(r.stream ?? ''), r.lessons, r.has, r.stream, gradeBreak: r.firstOfGroup && r != chunks[i].first),
      ];
      final label = chunks.length > 1 ? '${dayNames[d - 1]}  ${i + 1}/${chunks.length}' : dayNames[d - 1];
      pages.add(_page(b, codes, SheetKind.poster, lay, rows, o, title: label, subjectColour: colourOf, footer: foot, streamIds: [for (final r in chunks[i]) r.stream!]));
    }
  }
  return pages;
}

List<List<TtRow>> _grades(List<TtRow> rows) {
  final out = <List<TtRow>>[];
  for (final r in rows) {
    if (r.firstOfGroup || out.isEmpty) out.add([]);
    out.last.add(r);
  }
  return out;
}

/// The pages of a day: as few as the capacity allows, broken between grades (inside a grade only if one grade alone is too many), evenly.
List<List<TtRow>> _balance(List<List<TtRow>> grades, int capacity) {
  final total = grades.fold<int>(0, (a, g) => a + g.length);
  if (total <= capacity) return [for (final g in [grades.expand((g) => g).toList()]) g];
  // a grade too large for a page is cut evenly first
  final units = <List<TtRow>>[];
  for (final g in grades) {
    if (g.length <= capacity) {
      units.add(g);
    } else {
      final n = (g.length / capacity).ceil();
      final each = (g.length / n).ceil();
      for (var i = 0; i < g.length; i += each) {
        units.add(g.sublist(i, math.min(g.length, i + each)));
      }
    }
  }
  List<List<TtRow>> pack(int cap) {
    final pages = <List<TtRow>>[];
    var cur = <TtRow>[];
    for (final u in units) {
      if (cur.isNotEmpty && cur.length + u.length > cap) {
        pages.add(cur);
        cur = [];
      }
      cur.addAll(u);
    }
    if (cur.isNotEmpty) pages.add(cur);
    return pages;
  }

  final first = pack(capacity);
  // the same number of pages, with the rows shared as evenly as the grades allow
  final widest = units.fold<int>(0, (a, u) => math.max(a, u.length));
  for (var cap = math.max(widest, (total / first.length).ceil()); cap < capacity; cap++) {
    final p = pack(cap);
    if (p.length <= first.length) return p;
  }
  return first;
}

// --- sizes shared by the sheets ---------------------------------------------------------------------------------------------------

double _k(SheetOptions o) => math.max(o.width, o.height) / 841.89;

double _headHeight(SheetOptions o, double k) => 40.0 * k;
double _bandHeight(SheetOptions o, double k) => 26.0 * k;

class _Foot {
  _Foot(this.height, this.texts, this.size);
  final double height;

  /// Lines as (text, role, align, x offset in a row) ...
  final List<({String text, bool bold, SheetAlign align, double x, double y, double w})> texts;
  final double size;
}

/// The key of codes under a table (and the date, for a teacher's sheet), as large as it fits in about a seventh of the page; none if it cannot be read.
_Foot _footer(TtBook b, TtCodes codes, SheetKind kind, SheetOptions o, double k, List<TtLesson> lessons, List<String> streamIds, int rows, {String? ref}) {
  final margin = 22.0 * k;
  final width = o.width - 2 * margin;
  final parts = [for (final l in lessons) ...partsOf(l)];
  final subjects = _uniq(parts.map((p) => p.subject));
  final teachers = _uniq(parts.map((p) => p.teacher));
  final classes = _uniq(parts.map((p) => p.stream));
  final date = kind == SheetKind.teacherSheet || kind == SheetKind.subjectSheet;
  // which keys to try, the fullest first
  final tries = switch (kind) {
    SheetKind.classSheet => [
      [codes.keyOfSubjects(subjects), codes.keyOfTeachers(teachers)],
      [codes.keyOfSubjects(subjects)],
    ],
    SheetKind.poster => [
      [codes.keyOfStreams(classes), codes.keyOfSubjects(subjects), codes.keyOfTeachers(teachers)],
      [codes.keyOfStreams(classes), codes.keyOfSubjects(subjects)],
      [codes.keyOfStreams(classes)],
    ],
    SheetKind.teacherSheet => [
      [codes.keyOfStreams(classes), codes.keyOfSubjects(subjects)],
      [codes.keyOfStreams(classes)],
    ],
    SheetKind.subjectSheet => [
      [codes.keyOfStreams(classes), codes.keyOfTeachers(teachers)],
      [codes.keyOfStreams(classes)],
    ],
  };
  final maxH = (kind == SheetKind.poster ? 0.115 : 0.17) * o.height;
  final dateSize = 6.4 * k;
  final dateH = date ? dateSize * 1.35 : 0.0;
  for (final key in tries) {
    final items = [for (final list in key) ...list];
    if (items.isEmpty) continue;
    for (var s = 7.2 * k; s >= 5.2 * k - 0.001; s -= 0.4 * k) {
      final gap = 9 * s / 7;
      final widths = [for (final (c, n) in items) o.measure(c, true) * s + 0.45 * s + o.measure(n, false) * s];
      // flow the items into lines, a line breaks only between two items
      final lines = <List<int>>[[]];
      var run = 0.0;
      for (var i = 0; i < items.length; i++) {
        if (widths[i] > width) {
          run = -1;
          break;
        }
        if (lines.last.isNotEmpty && run + gap + widths[i] > width) {
          lines.add([]);
          run = 0;
        }
        run += (lines.last.isEmpty ? 0 : gap) + widths[i];
        lines.last.add(i);
      }
      if (run < 0) continue;
      final h = (lines.length - 1) * s * 1.3 + s * _lineH + 3 * k + dateH;
      if (h > maxH) continue;
      final out = <({String text, bool bold, SheetAlign align, double x, double y, double w})>[];
      var y = 0.0;
      for (final line in lines) {
        // the items of a line spread evenly across the width, so the key is a tidy block
        final used = line.fold<double>(0, (a, i) => a + widths[i]);
        final space = line.length > 1 ? math.min((width - used) / (line.length - 1), gap * 2.6) : 0.0;
        var x = 0.0;
        for (final i in line) {
          out.add((text: items[i].$1, bold: true, align: SheetAlign.left, x: x, y: y, w: o.measure(items[i].$1, true) * s));
          final cw = o.measure(items[i].$1, true) * s + 0.45 * s;
          out.add((text: items[i].$2, bold: false, align: SheetAlign.left, x: x + cw, y: y, w: o.measure(items[i].$2, false) * s));
          x += widths[i] + space;
        }
        y += s * 1.3;
      }
      return _Foot(h, out, s);
    }
  }
  return _Foot(date ? dateH + 3 * k : 0, const [], 0);
}

/// One page of a sheet.
SheetPage _page(
  TtBook b,
  TtCodes codes,
  SheetKind kind,
  TtLayout layout,
  List<_Row> rows,
  SheetOptions o, {
  String? ref,
  required String title,
  required int? Function(String) subjectColour,
  _Foot? footer,
  List<String>? streamIds,
}) {
  final k = _k(o), m = o.measure;
  final margin = 22.0 * k;
  final poster = kind == SheetKind.poster;
  final topH = poster ? 11.0 * k : 38.0 * k;
  final cols = layout.cols;
  final shownLessons = [for (final r in rows) ...r.lessons];
  final foot = footer ?? _footer(b, codes, kind, o, k, shownLessons, streamIds ?? [for (final r in layout.rows) ?r.stream], rows.length, ref: ref);
  final tableTop = margin + topH + 3 * k;
  var tableBottom = o.height - margin - foot.height;
  // a sheet of one day or two (a week narrowed to a day) is not stretched over the whole page: no row is taller than a quarter of the body
  if (!poster && rows.isNotEmpty && rows.length < 4) {
    final body0 = tableBottom - (tableTop + _headHeight(o, k));
    tableBottom = tableTop + _headHeight(o, k) + body0 / 4 * rows.length;
  }
  final tableW = o.width - 2 * margin;
  final table = Rect.fromLTRB(margin, tableTop, margin + tableW, tableBottom);
  final page = SheetPage(width: o.width, height: o.height, margin: margin, table: table, kind: kind);
  final frame = 1.9 * k, thick = 1.9 * k, thin = 0.5 * k;
  final bandH = poster ? _bandHeight(o, k) : 0.0;
  final headH = _headHeight(o, k);
  final bodyTop = tableTop + bandH + headH;
  final bodyH = tableBottom - bodyTop;
  final rowH = bodyH / math.max(1, rows.length);

  // --- the names at the left: as large as the rows allow ---
  var nameSize = math.min(rowH * 0.42, (poster ? 26.0 : 32.0) * k);
  final nameTexts = [for (final r in rows) r.label];
  var widest = nameTexts.fold<double>(0, (a, s) => math.max(a, m(s, true)));
  final nameCap = tableW * (poster ? 0.115 : 0.085);
  final padN = 5.0 * k;
  if (widest * nameSize + 2 * padN > nameCap) nameSize = (nameCap - 2 * padN) / widest;
  final nameW = math.max(widest * nameSize + 2 * padN, 22.0 * k);

  // --- the columns: lessons share the rest, a break is narrower ---
  final timeSize0 = 7.4 * k;
  final minBreak = m('00:00', true) * timeSize0 + 4 * k;
  final nLessons = cols.where((c) => c.lesson).length;
  final nBreaks = cols.length - nLessons;
  var lessonW = nLessons == 0 ? 0.0 : (tableW - nameW - nBreaks * minBreak) / (nLessons + 0.42 * nBreaks);
  var breakW = math.max(minBreak, lessonW * 0.42);
  lessonW = nLessons == 0 ? 0 : (tableW - nameW - nBreaks * breakW) / nLessons;
  if (nLessons > 0 && lessonW < breakW) {
    breakW = lessonW * 0.8;
    lessonW = (tableW - nameW - nBreaks * breakW) / nLessons;
  }
  final colX = <double>[];
  final colW = <double>[];
  var x = table.left + nameW;
  for (final c in cols) {
    colX.add(x);
    final w = c.lesson ? lessonW : breakW;
    colW.add(w);
    page.columns.add((x: x, w: w, lesson: c.lesson));
    x += w;
  }
  // the last column ends exactly on the frame
  if (cols.isNotEmpty) {
    final err = table.right - x;
    colW[colW.length - 1] += err;
    page.columns[page.columns.length - 1] = (x: colX.last, w: colW.last, lesson: cols.last.lesson);
  }

  // --- top: school, title, class teacher ---
  final schoolSize = 6.8 * k;
  var sw = m(o.school, false) * schoolSize;
  final schoolMax = tableW * 0.3;
  var schoolS = schoolSize;
  if (sw > schoolMax) {
    schoolS = schoolSize * schoolMax / sw;
    sw = schoolMax;
  }
  if (o.school.isNotEmpty) {
    page.texts.add(SheetText([o.school], Rect.fromLTWH(margin, margin, sw, schoolS * _lineH), schoolS, align: SheetAlign.left, role: 'school'));
  }
  double rightW = 0;
  final side = <String>[];
  String sideLabel = '';
  if (kind == SheetKind.classSheet && ref != null) {
    final t = b.classTeachers[ref];
    if (t != null && t.isNotEmpty) {
      sideLabel = t.length > 1 ? 'Class teachers' : 'Class teacher';
      side.addAll(t);
    }
  } else if (!poster && b.name.isNotEmpty) {
    sideLabel = b.termName ?? '';
    side.add(b.name);
  }
  if (side.isNotEmpty) {
    final lab = 6.4 * k;
    var nm = 10.0 * k;
    final text = side.join(', ');
    final cap = tableW * 0.3;
    if (m(text, true) * nm > cap) nm = cap / m(text, true);
    final w = math.max(m(sideLabel, false) * lab, m(text, true) * nm);
    rightW = w;
    final right = margin + tableW;
    page.texts.add(SheetText([sideLabel], Rect.fromLTWH(right - m(sideLabel, false) * lab, margin, m(sideLabel, false) * lab, lab * _lineH), lab, align: SheetAlign.right, role: 'teacher'));
    page.texts.add(SheetText([text], Rect.fromLTWH(right - m(text, true) * nm, margin + lab * _lineH + 1 * k, m(text, true) * nm, nm * _lineH), nm, bold: true, align: SheetAlign.right, role: 'teacher'));
  }
  if (!poster) {
    final room = tableW - 2 * (math.max(sw, rightW) + 10 * k);
    final maxT = topH * 0.66;
    final tw = m(title, true);
    var ts = math.min(maxT, tw == 0 ? maxT : room / tw);
    ts = math.max(ts, 4 * k);
    final w = tw * ts;
    page.texts.add(SheetText([title], Rect.fromLTWH(margin + (tableW - w) / 2, margin + (topH - ts * _lineH) / 2 + 1.5 * k, w, ts * _lineH), ts, bold: true, role: 'title'));
  }

  // --- the head row: the numbers and the times ---
  final headTop = tableTop + bandH;
  var numSize = math.min(headH * 0.46, 20.0 * k);
  var timeSize = timeSize0;
  for (var i = 0; i < cols.length; i++) {
    if (cols[i].lesson) {
      final num = cols[i].number;
      if (num.isNotEmpty) numSize = math.min(numSize, (colW[i] - 4 * k) / m(num, true));
      timeSize = math.min(timeSize, (colW[i] - 4 * k) / math.max(m(_hm(cols[i].starts), true), m(_hm(cols[i].ends), true)));
    } else {
      timeSize = math.min(timeSize, (colW[i] - 3 * k) / m('00:00', true));
    }
  }
  numSize = math.max(numSize, 5 * k);
  timeSize = math.max(timeSize, 3.4 * k);
  page.cells.add(SheetCell(Rect.fromLTWH(table.left, headTop, nameW, headH), kind: 'name'));
  for (var i = 0; i < cols.length; i++) {
    final c = cols[i];
    final r = Rect.fromLTWH(colX[i], headTop, colW[i], headH);
    page.cells.add(SheetCell(r, kind: 'head'));
    final tH = timeSize * _lineH;
    if (c.lesson) {
      final numH = numSize * _lineH;
      final total = (c.number.isEmpty ? 0 : numH) + 2 * tH;
      var y = r.top + (headH - total) / 2;
      if (c.number.isNotEmpty) {
        final w = m(c.number, true) * numSize;
        page.texts.add(SheetText([c.number], Rect.fromLTWH(r.left + (r.width - w) / 2, y, w, numH), numSize, bold: true, role: 'number'));
        y += numH;
      }
      for (final t in [_hm(c.starts), _hm(c.ends)]) {
        final w = m(t, true) * timeSize;
        page.texts.add(SheetText([t], Rect.fromLTWH(r.left + (r.width - w) / 2, y, w, tH), timeSize, bold: true, role: 'time'));
        y += tH;
      }
    } else {
      // a break: its name above (turned if it does not fit across), the times under it
      final name = c.name ?? 'Break';
      final timesTop = r.bottom - 2 * tH - 2.5 * k;
      for (final (j, t) in [_hm(c.starts), _hm(c.ends)].indexed) {
        final w = m(t, true) * timeSize;
        page.texts.add(SheetText([t], Rect.fromLTWH(r.left + (r.width - w) / 2, timesTop + j * tH, w, tH), timeSize, bold: true, role: 'time'));
      }
      final room = timesTop - r.top - 3 * k;
      final cap = timeSize * 1.05;
      // across on one line, or on two after the space (never inside a word), or turned up the head: whichever is largest
      final one = math.min(cap, (r.width - 3 * k) / m(name, true));
      var best = (lines: [name], size: math.min(one, room / _lineH), rotated: false);
      final words = name.split(' ');
      if (words.length > 1) {
        final half = (words.length / 2).ceil();
        final two = [words.take(half).join(' '), words.skip(half).join(' ')];
        final widest = math.max(m(two[0], true), m(two[1], true));
        final size = math.min(cap, math.min((r.width - 3 * k) / widest, room / (2 * _lineH)));
        if (size > best.size) best = (lines: two, size: size, rotated: false);
      }
      final turned = math.min(cap, room / m(name, true));
      if (turned > best.size * 1.25) best = (lines: [name], size: turned, rotated: true);
      final ns = math.max(best.size, 2.5);
      if (best.rotated) {
        final tw = ns * _lineH;
        final len = m(name, true) * ns;
        page.texts.add(SheetText([name], Rect.fromLTWH(r.left + (r.width - tw) / 2, r.top + 2.5 * k + (room - len) / 2, tw, len), ns, bold: true, rotated: true, role: 'break'));
      } else {
        final h = best.lines.length * ns * _lineH;
        final top = r.top + 2.5 * k + math.max(0.0, (room - h) / 2);
        for (final (j, line) in best.lines.indexed) {
          final w = m(line, true) * ns;
          page.texts.add(SheetText([line], Rect.fromLTWH(r.left + (r.width - w) / 2, top + j * ns * _lineH, w, ns * _lineH), ns, bold: true, role: 'break'));
        }
      }
    }
  }

  // --- the day's band (the poster) ---
  if (poster) {
    page.cells.add(SheetCell(Rect.fromLTWH(table.left, tableTop, tableW, bandH), kind: 'band'));
    final bs = math.min(bandH * 0.58, 20 * k);
    final w = m(title, true) * bs;
    page.texts.add(SheetText([title], Rect.fromLTWH(table.left + padN * 1.4, tableTop + (bandH - bs * _lineH) / 2, w, bs * _lineH), bs, bold: true, align: SheetAlign.left, role: 'band'));
  }

  // --- the rows ---
  // boxes: the lessons of a row that share a time are one box; a double lesson is one box over its columns
  final groupsOf = <List<({int first, int last, List<TtLesson> lessons})>>[];
  for (final r in rows) {
    final spans = <({int first, int last, TtLesson l})>[];
    for (final l in r.lessons) {
      final s = columnsOf(cols, l);
      if (s != null) spans.add((first: s.$1, last: s.$2, l: l));
    }
    spans.sort((a, c) => a.first != c.first ? a.first.compareTo(c.first) : a.last.compareTo(c.last));
    final groups = <({int first, int last, List<TtLesson> lessons})>[];
    for (final s in spans) {
      if (groups.isNotEmpty && s.first <= groups.last.last) {
        final g = groups.removeLast();
        groups.add((first: g.first, last: math.max(g.last, s.last), lessons: [...g.lessons, s.l]));
      } else {
        groups.add((first: s.first, last: s.last, lessons: [s.l]));
      }
    }
    groupsOf.add(groups);
  }
  // sizes of the words: one for the large ones, one for the small ones, over the whole sheet as far as they can be
  final pad = 2.2 * k;
  final entries = <({Rect rect, ({List<String> centre, List<String> corner, List<String> subjects}) words, int row, int first, int last, List<TtLesson> lessons})>[];
  for (var ri = 0; ri < rows.length; ri++) {
    final top = bodyTop + ri * rowH, bottom = ri == rows.length - 1 ? tableBottom : bodyTop + (ri + 1) * rowH;
    for (final g in groupsOf[ri]) {
      final rect = Rect.fromLTRB(colX[g.first], top, colX[g.last] + colW[g.last], bottom);
      entries.add((rect: rect, words: boxWords(b, codes, kind, g.lessons, ref: rows[ri].ref), row: ri, first: g.first, last: g.last, lessons: g.lessons));
    }
  }
  final cap = rowH * 0.4;
  final fits = <double>[];
  for (final e in entries) {
    if (e.words.centre.isEmpty) continue;
    final f = fitCodes(e.words.centre, m, true, e.rect.width - 2 * pad - 2 * k, e.rect.height * 0.5, 999);
    fits.add(f.size);
  }
  fits.sort();
  final big = fits.isEmpty ? cap : math.min(cap, fits[(fits.length * 0.1).floor().clamp(0, fits.length - 1)]);
  final small = math.min(big * 0.42, 11.0 * k);

  // the lines and the boxes
  for (var ri = 0; ri < rows.length; ri++) {
    final top = bodyTop + ri * rowH, bottom = ri == rows.length - 1 ? tableBottom : bodyTop + (ri + 1) * rowH;
    page.rowRects.add(Rect.fromLTRB(table.left, top, table.right, bottom));
    final r = rows[ri];
    page.cells.add(SheetCell(Rect.fromLTRB(table.left, top, table.left + nameW, bottom), kind: 'name'));
    final lw = m(r.label, true) * nameSize;
    page.texts.add(SheetText([r.label], Rect.fromLTWH(table.left + (nameW - lw) / 2, top + (bottom - top - nameSize * _lineH) / 2, lw, nameSize * _lineH), nameSize, bold: true, role: 'name'));
    final covered = <int>{};
    for (final g in groupsOf[ri]) {
      for (var c = g.first; c <= g.last; c++) {
        covered.add(c);
      }
    }
    for (var c = 0; c < cols.length; c++) {
      if (!cols[c].lesson || covered.contains(c)) continue;
      final away = r.has != null && !r.has!.contains((cols[c].starts, cols[c].ends));
      page.cells.add(SheetCell(Rect.fromLTRB(colX[c], top, colX[c] + colW[c], bottom), kind: away ? 'away' : 'free', fill: away ? 0xFFEDEDED : null));
    }
  }
  for (final e in entries) {
    final fillColour = o.colour && e.lessons.isNotEmpty ? _tint(e.words.subjects, e.lessons.first, subjectColour) : null;
    page.cells.add(SheetCell(e.rect, fill: fillColour, kind: 'lesson'));
    page.boxes.add(SheetBox(e.rect, e.first, e.last, e.lessons, e.row));
    _words(page, e.rect, e.words, big, small, pad, m, kind == SheetKind.teacherSheet);
  }

  // --- lines: thin ones between the boxes (they are the edges of the boxes, drawn by the renderer), thick ones last ---
  page.lines.add(SheetLine(table.left, headTop + headH, table.right, headTop + headH, thick));
  page.lines.add(SheetLine(table.left + nameW, headTop, table.left + nameW, tableBottom, thick));
  if (poster) page.lines.add(SheetLine(table.left, tableTop + bandH, table.right, tableTop + bandH, thin * 2));
  for (var ri = 1; ri < rows.length; ri++) {
    if (rows[ri].gradeBreak) {
      final y = bodyTop + ri * rowH;
      // across the names and the lessons, but not across a break's column
      var from = table.left;
      for (var c = 0; c <= cols.length; c++) {
        final stop = c == cols.length || !cols[c].lesson;
        if (!stop) continue;
        final to = c == cols.length ? table.right : colX[c];
        if (to > from + 0.01) page.lines.add(SheetLine(from, y, to, y, thin * 2.4));
        if (c < cols.length) from = colX[c] + colW[c];
      }
    }
  }
  // the break columns: no lines across, only the edges, from the head to the foot
  for (var i = 0; i < cols.length; i++) {
    if (cols[i].lesson) continue;
    page.lines.add(SheetLine(colX[i], headTop, colX[i], tableBottom, thin));
    page.lines.add(SheetLine(colX[i] + colW[i], headTop, colX[i] + colW[i], tableBottom, thin));
  }
  page.lines.add(SheetLine(table.left, table.top, table.right, table.top, frame));
  page.lines.add(SheetLine(table.left, table.bottom, table.right, table.bottom, frame));
  page.lines.add(SheetLine(table.left, table.top, table.left, table.bottom, frame));
  page.lines.add(SheetLine(table.right, table.top, table.right, table.bottom, frame));
  page.note = null;

  // --- under the table ---
  final foot0 = tableBottom + 3 * k;
  for (final t in foot.texts) {
    final h = foot.size * _lineH;
    page.texts.add(SheetText([t.text], Rect.fromLTWH(margin + t.x, foot0 + t.y, t.w, h), foot.size, bold: t.bold, align: SheetAlign.left, role: 'key'));
  }
  if (kind == SheetKind.teacherSheet || kind == SheetKind.subjectSheet) {
    final ds = 6.4 * k;
    final text = 'Made ${o.made}';
    final w = m(text, false) * ds;
    page.texts.add(SheetText([text], Rect.fromLTWH(margin + tableW - w, o.height - margin - ds * _lineH, w, ds * _lineH), ds, align: SheetAlign.right, role: 'date'));
  }
  page.bottom = math.max(tableBottom, page.texts.fold<double>(0, (a, t) => math.max(a, t.rect.bottom)));
  return page;
}

int? _tint(List<String> subjects, TtLesson first, int? Function(String) colourOf) {
  final subject = subjects.isEmpty ? (first.subjects.isEmpty ? '' : first.subjects.first) : subjects.first;
  final c = colourOf(subject);
  return c == null ? null : swatchTint(c, 0.22).toARGB32();
}

/// Puts the large and the small words into a box so that they neither leave it nor touch each other.
void _words(SheetPage page, Rect r, ({List<String> centre, List<String> corner, List<String> subjects}) w, double big, double small, double pad, Measure m, bool cornerAtTop) {
  final innerW = r.width - 2 * pad, innerH = r.height - 2 * pad;
  // the small words: lower right (upper left on a teacher's sheet)
  TtFit? corner;
  if (w.corner.isNotEmpty) {
    corner = fitCodes(w.corner, m, true, innerW * 0.7, innerH * 0.4, small, sep: ' / ');
  }
  Rect? cornerRect;
  if (corner != null) {
    cornerRect = cornerAtTop ? Rect.fromLTWH(r.left + pad, r.top + pad, corner.w, corner.h) : Rect.fromLTWH(r.right - pad - corner.w, r.bottom - pad - corner.h, corner.w, corner.h);
  }
  if (w.centre.isNotEmpty) {
    var f = fitCodes(w.centre, m, true, innerW, innerH * (corner == null ? 1.0 : 0.62), big);
    Rect place(TtFit f, double dy) => Rect.fromLTWH(r.left + (r.width - f.w) / 2, r.top + (r.height - f.h) / 2 + dy, f.w, f.h);
    var dy = 0.0;
    var rect = place(f, dy);
    // a text that touches the corner's moves away from it, then shrinks
    for (var i = 0; i < 40 && cornerRect != null && rect.inflate(0.6).overlaps(cornerRect); i++) {
      final shift = cornerAtTop ? cornerRect.bottom + 0.8 - rect.top : -(rect.bottom - cornerRect.top + 0.8);
      final moved = place(f, dy + shift);
      if (moved.top >= r.top + pad - 0.01 && moved.bottom <= r.bottom - pad + 0.01) {
        dy += shift;
        rect = moved;
        break;
      }
      f = TtFit(f.lines, f.size * 0.93, f.w * 0.93, f.h * 0.93);
      rect = place(f, dy);
    }
    page.texts.add(SheetText(f.lines, rect, f.size, bold: true, role: 'code'));
  }
  if (corner != null && cornerRect != null) {
    page.texts.add(SheetText(corner.lines, cornerRect, corner.size, bold: true, align: cornerAtTop ? SheetAlign.left : SheetAlign.right, role: 'corner'));
  }
}
