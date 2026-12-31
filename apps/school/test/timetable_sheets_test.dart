// The printed sheets (class, teacher, subject, poster by day), checked on schools made in memory, with the real fonts: a code is never broken inside a word,
// a text never leaves its box or touches another, a double lesson is one box, a break is one empty column without lines across, the page is filled to its
// margins, and the pages come out as many as they should.
import 'dart:math' as math;
import 'dart:ui' show Rect;

import 'package:eduxal_school/timetable/tt_codes.dart';
import 'package:eduxal_school/timetable/tt_data.dart';
import 'package:eduxal_school/timetable/tt_pdf.dart';
import 'package:eduxal_school/timetable/tt_sheet.dart';
import 'package:eduxal_school/timetable/tt_views.dart';
import 'package:eduxal_school/ui/pdf_preview.dart' show pdfPages;
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/pdf.dart';

import 'support/synth_tt.dart';

Future<List<SheetPage>> plan(WidgetTester t, SynthTt s, List<TtSection> secs, {PdfPageFormat f = PdfPageFormat.a4, bool landscape = true, bool colour = false}) async {
  final pages = await t.runAsync(() => planSections(s.book, school: 'Eduxal Demo School', sections: secs, colour: colour, format: f, landscape: landscape, printed: DateTime(2026, 12, 31)));
  return pages!;
}

bool touches(Rect a, Rect b) => a.deflate(0.05).overlaps(b.deflate(0.05));

/// Every rule that holds for every sheet.
void checkPage(SheetPage p, TtCodes codes, TtBook b, {String reason = ''}) {
  final page = Rect.fromLTWH(0, 0, p.width, p.height);
  final allCodes = <String>{for (final i in b.subjectNames.keys) codes.subject(i), for (final i in b.streams.keys) codes.stream(i), for (final i in b.teacherNames.keys) codes.teacher(i)};
  for (final t in p.texts) {
    expect(page.contains(t.rect.topLeft) && page.contains(t.rect.bottomRight), isTrue, reason: '$reason text ${t.lines} on the page');
    if (t.role == 'code' || t.role == 'corner') {
      // never broken inside a word: a line ends after a slash or is the last, and each piece is a whole code
      for (var i = 0; i < t.lines.length; i++) {
        final line = t.lines[i];
        if (i < t.lines.length - 1) expect(line.trimRight().endsWith('/'), isTrue, reason: '$reason ${t.lines} breaks only after a slash');
        for (final piece in line.split('/').map((x) => x.trim()).where((x) => x.isNotEmpty)) {
          expect(allCodes.contains(piece), isTrue, reason: '$reason "$piece" of ${t.lines} is a whole code');
        }
      }
      final box = p.boxes.where((x) => x.rect.contains(t.rect.center)).toList();
      expect(box, hasLength(1), reason: '$reason ${t.lines} sits in one box');
      expect(box.first.rect.contains(t.rect.topLeft) && box.first.rect.contains(t.rect.bottomRight), isTrue, reason: '$reason ${t.lines} stays in its box ${box.first.rect} (${t.rect})');
    }
    if (t.role != 'break') expect(t.rect.width, greaterThan(0));
  }
  // no two texts touch
  for (var i = 0; i < p.texts.length; i++) {
    for (var j = i + 1; j < p.texts.length; j++) {
      expect(touches(p.texts[i].rect, p.texts[j].rect), isFalse, reason: '$reason ${p.texts[i].lines} ${p.texts[i].rect} touches ${p.texts[j].lines} ${p.texts[j].rect}');
    }
  }
  // the table is inside the page and fills the width
  expect(p.table.left, closeTo(p.margin, 0.01));
  expect(p.table.right, closeTo(p.width - p.margin, 0.01));
  expect(p.table.top, greaterThanOrEqualTo(p.margin));
  expect(p.bottom, lessThanOrEqualTo(p.height - p.margin + 0.5), reason: '$reason nothing below the margin');
  // boxes do not overlap each other
  for (var i = 0; i < p.boxes.length; i++) {
    for (var j = i + 1; j < p.boxes.length; j++) {
      expect(touches(p.boxes[i].rect, p.boxes[j].rect), isFalse, reason: '$reason boxes ${p.boxes[i].rect} and ${p.boxes[j].rect}');
    }
  }
  // a break is one empty column: nothing in its body, no line across it
  final thick = p.lines.map((x) => x.width).reduce(math.max);
  final headY = p.lines.firstWhere((l) => (l.y2 - l.y1).abs() < 0.001 && (l.width - thick).abs() < 0.001 && l.y1 > p.table.top + 1 && l.y1 < p.table.bottom - 1).y1;
  final body = p.cells.where((c) => c.kind == 'lesson' || c.kind == 'free' || c.kind == 'away');
  for (final col in p.columns.where((c) => !c.lesson)) {
    final strip = Rect.fromLTWH(col.x + 0.2, p.table.top, col.w - 0.4, p.table.height);
    for (final c in body) {
      expect(touches(c.rect, strip), isFalse, reason: '$reason a box over a break column');
    }
    for (final l in p.lines) {
      final horizontal = (l.y2 - l.y1).abs() < 0.001;
      if (!horizontal) continue;
      final across = l.x1 < col.x + 0.2 && l.x2 > col.x + col.w - 0.2;
      final inBody = l.y1 > headY + 1 && l.y1 < p.table.bottom - 1;
      if (across && inBody) fail('$reason a line across a break column at y=${l.y1}');
    }
  }
}

void main() {
  for (final (name, make) in <(String, SynthTt Function())>[
    ('2 classes, 8 lessons', () => synthBook(classes: 2, perGrade: 2, lessons: 8)),
    ('12 classes, 8 lessons', () => synthBook(classes: 12, perGrade: 4, lessons: 8)),
    ('12 classes, 12 lessons, long names', () => synthBook(classes: 12, perGrade: 4, lessons: 12, long: true)),
    ('30 classes, 12 lessons, 6 days, long names', () => synthBook(classes: 30, perGrade: 6, lessons: 12, long: true, days: 6)),
    ('30 classes, 8 lessons', () => synthBook(classes: 30, perGrade: 5, lessons: 8)),
  ]) {
    for (final (fname, f) in [('A4', PdfPageFormat.a4), ('A3', PdfPageFormat.a3)]) {
      for (final landscape in [true, false]) {
        testWidgets('all sheets hold their rules: $name, $fname${landscape ? '' : ' upright'}', (t) async {
          final s = make();
          final b = s.book;
          final codes = TtCodes.of(b);
          final secs = [
            ...sectionsToPrint(b, kind: TtViewKind.classes, all: true),
            ...sectionsToPrint(b, kind: TtViewKind.teacher, all: true).take(6),
            ...sectionsToPrint(b, kind: TtViewKind.subject, subject: s.subjects.first),
            ...sectionsToPrint(b, kind: TtViewKind.full, poster: true),
          ];
          for (final colour in [false, true]) {
            final pages = await plan(t, s, secs, f: f, landscape: landscape, colour: colour);
            for (final p in pages) {
              checkPage(p, codes, b, reason: '$name $fname ${p.kind}');
            }
          }
        });
      }
    }
  }

  test('codes: every subject, class and teacher has a code of its own, the same on every sheet', () {
    for (final s in [synthBook(classes: 2, perGrade: 2), synthBook(classes: 30, perGrade: 6, long: true), synthBook(classes: 12, perGrade: 4)]) {
      final c = TtCodes.of(s.book);
      final names = {for (final n in s.book.subjectNames.values) n};
      final subjectCodes = {for (final e in s.book.subjectNames.entries) e.key: c.subject(e.key)};
      expect(subjectCodes.values.toSet().length, names.length, reason: 'one code for each subject name, no two names share one');
      // the same name has the same code in every grade
      for (final a in s.book.subjectNames.entries) {
        for (final b in s.book.subjectNames.entries) {
          expect(a.value == b.value, subjectCodes[a.key] == subjectCodes[b.key]);
        }
      }
      expect({for (final i in s.book.streams.keys) c.stream(i)}.length, s.book.streams.length);
      expect({for (final i in s.book.teacherNames.keys) c.teacher(i)}.length, s.book.teacherNames.length);
      for (final code in [...subjectCodes.values, for (final i in s.book.streams.keys) c.stream(i), for (final i in s.book.teacherNames.keys) c.teacher(i)]) {
        expect(code, matches(RegExp(r'^[A-Z0-9]{1,6}$')), reason: code);
      }
    }
    final c = TtCodes.of(synthBook(classes: 2, perGrade: 2).book);
    expect([for (final n in ['Mathematics', 'Kiswahili', 'English', 'Biology']) n].length, 4);
    expect(TtCodes.day(1), 'Mo');
    expect(TtCodes.day(5), 'Fr');
    expect(TtCodes.day(6), 'Sa');
    expect(c.stream('c0'), 'F1B');
  });

  testWidgets('a double lesson is one box over its columns, a joint lesson one box, lessons at one time share one box with both codes', (t) async {
    final s = synthBook(classes: 12, perGrade: 4, lessons: 8);
    final b = s.book;
    final codes = TtCodes.of(b);
    final pages = await plan(t, s, sectionsToPrint(b, kind: TtViewKind.classes, all: true));
    var doubles = 0, shared = 0, joints = 0;
    for (final p in pages) {
      for (final box in p.boxes) {
        for (final l in box.lessons) {
          if (l.span == 2) {
            doubles++;
            expect(box.last, greaterThan(box.first), reason: 'a double lesson covers more than one column');
            // no other box or empty cell shares its space
            for (final c in p.cells.where((c) => c.kind == 'free' || c.kind == 'away' || c.kind == 'lesson')) {
              if (c.rect != box.rect) expect(touches(c.rect, box.rect), isFalse);
            }
          }
          if (l.isJoint) joints++;
        }
        if (box.lessons.length > 1) {
          shared++;
          final text = p.texts.firstWhere((x) => x.role == 'code' && box.rect.contains(x.rect.center));
          expect(text.lines.join(), contains('/'), reason: 'two lessons at one time show both codes');
        }
      }
      // each lesson of the class is in exactly one box
      final lessons = [for (final box in p.boxes) ...box.lessons];
      expect(lessons.toSet().length, lessons.length);
    }
    expect(doubles, greaterThan(0));
    expect(shared, greaterThan(0));
    expect(joints, greaterThan(0));
    expect(codes.subject('s0-0'), 'MATH');
  });

  testWidgets('the words of each sheet: class sheet has the subject large and the teacher small at the lower right; teacher sheet the class large and the subject small at the upper left', (t) async {
    final s = synthBook(classes: 12, perGrade: 4, lessons: 8);
    final b = s.book;
    final codes = TtCodes.of(b);
    final subjectCodes = {for (final i in b.subjectNames.keys) codes.subject(i)};
    final teacherCodes = {for (final i in b.teacherNames.keys) codes.teacher(i)};
    final classCodes = {for (final i in b.streams.keys) codes.stream(i)};
    Set<String> tokens(SheetText x) => {for (final l in x.lines) ...l.split('/').map((y) => y.trim()).where((y) => y.isNotEmpty)};
    final cls = (await plan(t, s, sectionsToPrint(b, kind: TtViewKind.classes, stream: 'c1'))).single;
    for (final x in cls.texts.where((x) => x.role == 'code')) {
      expect(subjectCodes.containsAll(tokens(x)), isTrue);
    }
    for (final x in cls.texts.where((x) => x.role == 'corner')) {
      expect(teacherCodes.containsAll(tokens(x)), isTrue);
      final box = cls.boxes.firstWhere((y) => y.rect.contains(x.rect.center));
      expect(x.rect.center.dx, greaterThan(box.rect.center.dx), reason: 'right');
      expect(x.rect.center.dy, greaterThan(box.rect.center.dy), reason: 'lower');
    }
    expect(cls.texts.where((x) => x.role == 'title').single.lines.single, b.streamLabel('c1'));
    final teacher = cls.texts.where((x) => x.role == 'teacher').map((x) => x.lines.single).toList();
    expect(teacher, contains('Class teacher'));
    expect(teacher.any((x) => b.classTeachers['c1']!.contains(x)), isTrue, reason: 'the class teacher at the top right');
    expect(cls.texts.firstWhere((x) => x.role == 'teacher').rect.right, closeTo(cls.table.right, 0.5));
    // the days down the left as two letters
    expect({for (final x in cls.texts.where((x) => x.role == 'name')) x.lines.single}, {'Mo', 'Tu', 'We', 'Th', 'Fr'});
    // the school small at the top left above the table
    final school = cls.texts.firstWhere((x) => x.role == 'school');
    expect(school.rect.left, closeTo(cls.table.left, 0.01));
    expect(school.rect.bottom, lessThan(cls.table.top));

    final tp = (await plan(t, s, sectionsToPrint(b, kind: TtViewKind.teacher, teacher: 't3'))).single;
    for (final x in tp.texts.where((x) => x.role == 'code')) {
      expect(classCodes.containsAll(tokens(x)), isTrue);
    }
    for (final x in tp.texts.where((x) => x.role == 'corner')) {
      expect(subjectCodes.containsAll(tokens(x)), isTrue);
      final box = tp.boxes.firstWhere((y) => y.rect.contains(x.rect.center));
      expect(x.rect.center.dx, lessThan(box.rect.center.dx), reason: 'left');
      expect(x.rect.center.dy, lessThan(box.rect.center.dy), reason: 'upper');
    }
    expect(tp.texts.where((x) => x.role == 'title').single.lines.single, b.teacherName('t3'));
    final date = tp.texts.firstWhere((x) => x.role == 'date');
    expect(date.lines.single, contains('31 Dec 2026'));
    expect(date.rect.top, greaterThan(tp.table.bottom), reason: 'the date is under the table');
  });

  testWidgets('one size for the same kind of thing: nearly all the large codes of a sheet share a size, the small ones too', (t) async {
    final s = synthBook(classes: 12, perGrade: 4, lessons: 8);
    final pages = await plan(t, s, [...sectionsToPrint(s.book, kind: TtViewKind.classes, all: true), ...sectionsToPrint(s.book, kind: TtViewKind.full, poster: true)]);
    for (final p in pages) {
      for (final role in ['code', 'corner']) {
        final sizes = [for (final x in p.texts.where((x) => x.role == role)) x.size];
        final top = sizes.reduce(math.max);
        expect(sizes.where((x) => (x - top).abs() < 0.05).length / sizes.length, greaterThan(0.6), reason: '${p.kind} $role');
      }
      expect({for (final x in p.texts.where((x) => x.role == 'name')) x.size}.length, 1, reason: 'the names have one size');
    }
  });

  testWidgets('the page is filled: the table runs from margin to margin and down to the key under it, and the thick lines are where they belong', (t) async {
    final s = synthBook(classes: 12, perGrade: 4, lessons: 8);
    for (final (f, k) in [(PdfPageFormat.a4, 1.0), (PdfPageFormat.a3, 1.41)]) {
      final pages = await plan(t, s, [...sectionsToPrint(s.book, kind: TtViewKind.classes, stream: 'c1'), ...sectionsToPrint(s.book, kind: TtViewKind.full, poster: true, day: 1)], f: f);
      for (final p in pages) {
        expect(p.table.width, closeTo(p.width - 2 * p.margin, 0.01));
        final low = p.texts.fold<double>(p.table.bottom, (a, x) => math.max(a, x.rect.bottom));
        expect(p.height - p.margin - low, lessThan(9 * k), reason: 'nothing left empty at the foot');
        expect(p.height - p.margin - low, greaterThanOrEqualTo(-0.5));
        final thick = p.lines.map((x) => x.width).reduce(math.max);
        final thickLines = p.lines.where((x) => (x.width - thick).abs() < 0.001).toList();
        expect(thickLines.length, 6, reason: 'four sides of the frame, one under the head, one after the names');
      }
    }
  });

  testWidgets('page counts: a page for each class, teacher; a poster page for each day, more only when the rows would be too low to read', (t) async {
    final s = synthBook(classes: 12, perGrade: 4);
    final b = s.book;
    expect((await plan(t, s, sectionsToPrint(b, kind: TtViewKind.classes, all: true))).length, 12);
    expect((await plan(t, s, sectionsToPrint(b, kind: TtViewKind.teacher, all: true))).length, b.teachersWithLessons.length);
    expect((await plan(t, s, sectionsToPrint(b, kind: TtViewKind.classes, stream: 'c2'))).length, 1);
    // 12 classes: a page a day
    final poster = await plan(t, s, sectionsToPrint(b, kind: TtViewKind.full, poster: true));
    expect(poster.length, 5);
    expect((await plan(t, s, sectionsToPrint(b, kind: TtViewKind.full, poster: true, day: 3))).length, 1);
    expect((await plan(t, s, sectionsToPrint(b, kind: TtViewKind.full, poster: true, day: 3))).single.texts.firstWhere((x) => x.role == 'band').lines.single, 'Wednesday');
    // 30 classes: rows too low on one page, so a day goes on, between grades, the head again
    final big = synthBook(classes: 30, perGrade: 5);
    final bb = big.book;
    for (final (f, label) in [(PdfPageFormat.a4, 'A4'), (PdfPageFormat.a3, 'A3')]) {
      final pages = await plan(t, big, sectionsToPrint(bb, kind: TtViewKind.full, poster: true, day: 1), f: f);
      expect(pages.length, greaterThan(1), reason: label);
      var rows = 0;
      for (final p in pages) {
        final n = p.rowRects.length;
        rows += n;
        expect(p.texts.where((x) => x.role == 'number').length, greaterThan(5), reason: 'the head on every page');
        // never too low to read: at least 3.6 % of the paper's height
        expect(p.rowRects.first.height, greaterThanOrEqualTo(0.036 * p.height - 0.01), reason: label);
        // broken between grades: a page holds whole grades (5 classes each) here
        expect(n % 5, 0, reason: '$label rows of a page: $n');
      }
      expect(rows, 30);
    }
    final small = synthBook(classes: 2, perGrade: 2);
    expect((await plan(t, small, sectionsToPrint(small.book, kind: TtViewKind.full, poster: true))).length, 5);
  });

  testWidgets('six days, other bell times and weeks A and B come out right', (t) async {
    final s = synthBook(classes: 8, perGrade: 4, lessons: 8, days: 6);
    final b = s.book;
    final cls = (await plan(t, s, sectionsToPrint(b, kind: TtViewKind.classes, stream: 'c0'))).single;
    expect({for (final x in cls.texts.where((x) => x.role == 'name')) x.lines.single}, {'Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa'});
    final alt = (await plan(t, s, sectionsToPrint(b, kind: TtViewKind.classes, stream: 'c3'))).single;
    expect(alt.columns.where((c) => c.lesson).length, lessThan(cls.columns.where((c) => c.lesson).length), reason: 'a class on other bell times has its own times');
    // the poster has every time, and a class that does not have one gets a quiet box there
    final poster = (await plan(t, s, sectionsToPrint(b, kind: TtViewKind.full, poster: true, day: 1))).first;
    expect(poster.cells.where((c) => c.kind == 'away'), isNotEmpty);
    // the numbers of the lessons in the head
    expect(poster.texts.where((x) => x.role == 'number').map((x) => x.lines.single), contains('1'));
  });

  testWidgets('plain is black on white; colour gives the boxes a soft fill; the file is the planned pages', (t) async {
    final s = synthBook(classes: 4, perGrade: 4, lessons: 8);
    final secs = sectionsToPrint(s.book, kind: TtViewKind.classes, stream: 'c0');
    final plain = (await plan(t, s, secs)).single;
    expect(plain.cells.where((c) => c.fill != null && c.kind == 'lesson'), isEmpty);
    final colour = (await plan(t, s, secs, colour: true)).single;
    expect(colour.cells.where((c) => c.fill != null && c.kind == 'lesson'), isNotEmpty);
    for (final c in colour.cells.where((c) => c.fill != null && c.kind == 'lesson')) {
      expect((c.fill! >> 16) & 255, greaterThan(190), reason: 'soft: light enough to read black on');
    }
    for (final (f, w) in [(PdfPageFormat.a4, 841.89), (PdfPageFormat.a3, 1190.55)]) {
      final bytes = await t.runAsync(() => timetablePdf(s.book, school: 'Eduxal Demo School', sections: [...secs, ...sectionsToPrint(s.book, kind: TtViewKind.teacher, all: true).take(2)], colour: false, format: f, printed: DateTime(2026, 12, 31), compress: false));
      final pages = pdfPages(bytes!);
      expect(pages.count, 3);
      expect(pages.sizes.first.$1, closeTo(w, 0.5));
    }
  });
}
