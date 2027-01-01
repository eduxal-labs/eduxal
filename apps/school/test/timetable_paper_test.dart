// The paper: every view and every choice (A4 or A3, sideways or upright, colour or plain, which ones, days on a page) makes a PDF whose table FILLS
// the sheet inside the margins, for a school of 2, 12 and 30 classes; it breaks only between days or grades with the head again on every page; the
// preview opens first with its choices and the pages change as they change.
import 'dart:io';
import 'dart:typed_data';

import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/screens/school_timetable.dart';
import 'package:eduxal_school/session.dart';
import 'package:eduxal_school/timetable/tt_arrange.dart';
import 'package:eduxal_school/timetable/tt_data.dart';
import 'package:eduxal_school/timetable/tt_pdf.dart';
import 'package:eduxal_school/timetable/tt_views.dart';
import 'package:eduxal_school/ui/pdf_preview.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:pdf/pdf.dart';

import 'support/big_tt.dart';
import 'support/harness.dart';
import 'support/shell_kit.dart' show startShellTests;
import 'support/tt_school.dart';

/// Pages of a PDF drawn to grey pixels: (width, height, bytes) for each page.
List<({int w, int h, Uint8List px})> draw(Uint8List pdf, {int dpi = 40}) {
  final dir = Directory.systemTemp.createTempSync('paper');
  try {
    File('${dir.path}/a.pdf').writeAsBytesSync(pdf);
    final r = Process.runSync('pdftoppm', ['-r', '$dpi', '-gray', '${dir.path}/a.pdf', '${dir.path}/p']);
    expect(r.exitCode, 0, reason: '${r.stderr}');
    final files = dir.listSync().whereType<File>().where((f) => f.path.endsWith('.pgm')).toList()..sort((a, b) => a.path.compareTo(b.path));
    return [
      for (final f in files)
        () {
          final b = f.readAsBytesSync();
          // P5\nW H\n255\n
          var i = 0;
          final head = <String>[];
          while (head.length < 4) {
            var j = i;
            while (b[j] > 32) {
              j++;
            }
            head.add(String.fromCharCodes(b.sublist(i, j)));
            i = j + 1;
          }
          return (w: int.parse(head[1]), h: int.parse(head[2]), px: Uint8List.sublistView(b, i));
        }(),
    ];
  } finally {
    dir.deleteSync(recursive: true);
  }
}

/// The box of everything that is not white: left, top, right, bottom in points.
({double l, double t, double r, double b, double w, double h}) ink(({int w, int h, Uint8List px}) p, int dpi) {
  var l = p.w, t = p.h, r = -1, b = -1;
  for (var y = 0; y < p.h; y++) {
    for (var x = 0; x < p.w; x++) {
      if (p.px[y * p.w + x] < 235) {
        if (x < l) l = x;
        if (x > r) r = x;
        if (y < t) t = y;
        if (y > b) b = y;
      }
    }
  }
  final k = 72 / dpi;
  return (l: l * k, t: t * k, r: (r + 1) * k, b: (b + 1) * k, w: p.w * k, h: p.h * k);
}

String text(Uint8List pdf, {int? page}) {
  final dir = Directory.systemTemp.createTempSync('papert');
  try {
    File('${dir.path}/a.pdf').writeAsBytesSync(pdf);
    return Process.runSync('pdftotext', [if (page != null) ...['-f', '$page', '-l', '$page'], '-layout', '${dir.path}/a.pdf', '-']).stdout as String;
  } finally {
    dir.deleteSync(recursive: true);
  }
}

void main() {
  const dpi = 40;
  // the margins the printout keeps: A4 24 points, A3 30
  double margin(PdfPageFormat f) => f.width > 1000 || f.height > 1000 ? 30 : 24;

  void fills(Uint8List pdf, PdfPageFormat f, String why) {
    final pages = draw(pdf, dpi: dpi);
    expect(pages, isNotEmpty, reason: why);
    final m = margin(f);
    for (final (i, p) in pages.indexed) {
      final b = ink(p, dpi);
      // the last line of a key under a table has its letters a little above the line's own foot, and a pixel at this size is 1.8 points
      final tol = 3.0;
      expect(b.l, closeTo(m, tol), reason: '$why page ${i + 1}: left edge at the margin');
      expect(b.t, closeTo(m, tol), reason: '$why page ${i + 1}: head at the top margin');
      expect(b.r, closeTo(b.w - m, tol), reason: '$why page ${i + 1}: right edge at the margin (${b.r} of ${b.w})');
      expect(b.b, closeTo(b.h - m, tol + 1.5), reason: '$why page ${i + 1}: bottom edge at the margin (${b.b} of ${b.h})');
    }
  }

  testWidgets('the table fills the paper in every view, for 2, 12 and 30 classes, on A4 and A3, sideways and upright', (t) async {
    await startShellTests(t);
    await t.runAsync(() async {
      for (final (label, grades, per) in [('2 classes', 1, 2), ('12 classes', 2, 6), ('30 classes', 3, 10)]) {
        final big = await bigSchool(grades: grades, perGrade: per);
        final b = TtBook.load(big.school.db, big.id, weekdays: [1, 2, 3, 4, 5]);
        final g0 = b.grades.first.id, c0 = b.classes().first.id, t0 = b.teachersWithLessons.first, s0 = b.subjectsWithLessons.first;
        final views = <String, List<TtSection>>{
          'full': sectionsToPrint(b, kind: TtViewKind.full),
          'grade': sectionsToPrint(b, kind: TtViewKind.grades, grade: g0),
          'all grades': sectionsToPrint(b, kind: TtViewKind.grades, all: true),
          'class': sectionsToPrint(b, kind: TtViewKind.classes, stream: c0),
          'teacher': sectionsToPrint(b, kind: TtViewKind.teacher, teacher: t0),
          'subject': sectionsToPrint(b, kind: TtViewKind.subject, subject: s0),
        };
        for (final e in views.entries) {
          for (final (f, fname) in [(PdfPageFormat.a4, 'A4'), (PdfPageFormat.a3, 'A3')]) {
            final sideways = !(label == '30 classes' && fname == 'A3' && e.key == 'all grades');
            final pdf = await timetableSchoolPdf(b, e.value, f, sideways);
            fills(pdf, f, '$label ${e.key} $fname ${sideways ? 'sideways' : 'upright'}');
          }
        }
        // upright, in plain
        final up = await timetablePdf(b, school: 'Test School', sections: views['full']!, colour: false, format: PdfPageFormat.a4, landscape: false, useFonts: false, compress: false);
        fills(up, PdfPageFormat.a4, '$label full upright plain');
        final size = draw(up, dpi: dpi).first;
        expect(size.h, greaterThan(size.w), reason: 'upright is taller than wide');
      }
    });
  });

  test('a page break comes only between days, then between grades, with the bands again; the head row is on every page', () async {
    final big = await bigSchool(grades: 3, perGrade: 10);
    final b = TtBook.load(big.school.db, big.id, weekdays: [1, 2, 3, 4, 5]);
    final lay = fullLayout(b);
    // a page that holds one whole day (34 lines: 30 classes, 3 grade bands, 1 day band) but not two
    final day = lay.lines.take(34).toList();
    const w = 30 + 3 * 0.42 + 0.55;
    final pages = paginate(lay.lines, capacity: w + 1, banded: true);
    expect(pages.length, 5, reason: 'a day to a page');
    for (final p in pages) {
      expect(p.first.line.kind, TtLineKind.day, reason: 'each page starts with its day band');
      expect(p.where((x) => x.line.kind == TtLineKind.day).length, 1);
    }
    expect(day.length, 34);
    // too small for a day: between grades, the day band put on top again, nothing split inside a grade
    final small = paginate(lay.lines, capacity: 12, banded: true);
    expect(small.length, 15, reason: 'three grades a day');
    for (final p in small) {
      expect(p.first.line.kind, TtLineKind.day);
      expect(p[1].line.kind, TtLineKind.grade, reason: 'the grade band right under it');
      expect(p.where((x) => x.line.kind == TtLineKind.grade).length, 1);
      expect(p.where((x) => x.line.kind == TtLineKind.row).length, 10, reason: 'a grade stays whole');
    }
    expect(small.where((p) => p.first.again).length, 10, reason: 'the second and third grade of a day show their day again');
    // days on a page: 2 at a time
    expect(paginate(lay.lines, capacity: 1000, perPage: 2, banded: true).length, 3);
    expect(paginate(lay.lines, capacity: 1000, perPage: 0, banded: true).length, 1);
    // as many as fit, the days shared out evenly: five days, room for three at a time -> 3 and 2
    final small2 = await bigSchool(grades: 1, perGrade: 2);
    final lay2 = fullLayout(TtBook.load(small2.school.db, small2.id, weekdays: [1, 2, 3, 4, 5]));
    final per = 1 + 1 + 2 + 0.0;
    final ev = paginate(lay2.lines, capacity: per * 3 - 0.01 + 0.97 * 0, banded: true);
    expect(ev.map((p) => p.where((x) => x.line.kind == TtLineKind.day).length).toList().every((n) => n <= 3), isTrue);
    expect(ev.length, 2);
    // one class alone too tall for a page: its rows go on, the bands again
    final tall = paginate(lay.lines.take(34).toList(), capacity: 6, banded: true);
    for (final p in tall) {
      expect(p.first.line.kind, TtLineKind.day);
    }
    expect(tall.expand((p) => p).where((x) => x.line.kind == TtLineKind.row).length, 30, reason: 'every class is printed once');
    // rows with the days down the left: so many to a page
    final byDay = paginate(classLayout(b, b.classes().first.id).lines, capacity: 100, perPage: 2, banded: false);
    expect(byDay.map((p) => p.length).toList(), [2, 2, 1]);
  });

  testWidgets('every page has the head with the numbers and the times, and the school, the term, the view and the date', (t) async {
    await startShellTests(t);
    await t.runAsync(() async {
      final big = await bigSchool(grades: 3, perGrade: 10);
      final b = TtBook.load(big.school.db, big.id, weekdays: [1, 2, 3, 4, 5]);
      final pdf = await timetablePdf(b, school: 'Test School', sections: sectionsToPrint(b, kind: TtViewKind.full), colour: true, useFonts: false, compress: false, printed: DateTime(2026, 12, 31));
      final pages = draw(pdf, dpi: 20).length;
      expect(pages, 10, reason: 'a grade and a half... two pages for each day');
      for (var i = 1; i <= pages; i++) {
        final x = text(pdf, page: i);
        expect(x, contains('Test School'));
        expect(x, contains('Term 1'));
        expect(x, contains('Full timetable'));
        expect(x, contains('31 Dec 2026'));
        expect(x, contains('08:00'), reason: 'the head row on page $i');
        expect(x, contains('13:50'));
        expect(x, contains('page $i of 10'));
        expect(RegExp(r'^\s*1\s+2\s+', multiLine: true).hasMatch(x), isTrue, reason: 'the numbers of the lessons on page $i');
        expect(x.contains('Lesson'), isFalse);
      }
      // days and grades in words, as bands
      final all = text(pdf);
      for (final d in ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Form 1', 'Form 2', 'Form 3', 'Break', 'Lunch']) {
        expect(all, contains(d), reason: d);
      }
    });
  });

  testWidgets('every view and every choice makes the pages it should: which ones, the paper, the turn, colour or plain, the days on a page', (t) async {
    await startShellTests(t);
    await t.runAsync(() async {
      final big = await bigSchool(grades: 2, perGrade: 4);
      final b = TtBook.load(big.school.db, big.id, weekdays: [1, 2, 3, 4, 5]);
      Future<Uint8List> make(List<TtSection> s, {bool colour = true, PdfPageFormat f = PdfPageFormat.a4, bool landscape = true, int days = 0, TtArrange arrange = TtArrange.auto}) =>
          timetablePdf(b, school: 'Test School', sections: s, colour: colour, format: f, landscape: landscape, daysPerPage: days, arrange: arrange, useFonts: false, compress: false);
      int pages(Uint8List p) => pdfPages(p).count;
      // which ones
      expect(sectionsToPrint(b, kind: TtViewKind.full).length, 1);
      expect(sectionsToPrint(b, kind: TtViewKind.grades, grade: b.grades.first.id).length, 1);
      expect(sectionsToPrint(b, kind: TtViewKind.grades, all: true).length, 2);
      expect(sectionsToPrint(b, kind: TtViewKind.classes, stream: b.classes().first.id).length, 1);
      expect(sectionsToPrint(b, kind: TtViewKind.classes, all: true).length, 8, reason: 'a class a page');
      expect(sectionsToPrint(b, kind: TtViewKind.teacher, all: true).length, b.teachersWithLessons.length);
      expect(sectionsToPrint(b, kind: TtViewKind.subject, all: true).length, b.subjectsWithLessons.length);
      final allClasses = await make(sectionsToPrint(b, kind: TtViewKind.classes, all: true));
      expect(pages(allClasses), 8);
      final one = text(await make(sectionsToPrint(b, kind: TtViewKind.classes, stream: b.classes().first.id)));
      expect(one, contains(b.classes().first.label));
      expect(one.contains(b.classes()[1].label), isFalse);
      // paper and turn
      expect(pdfPages(await make(sectionsToPrint(b, kind: TtViewKind.full))).sizes.first.$1, closeTo(842, 1));
      expect(pdfPages(await make(sectionsToPrint(b, kind: TtViewKind.full), f: PdfPageFormat.a3)).sizes.first.$1, closeTo(1191, 1));
      final up = pdfPages(await make(sectionsToPrint(b, kind: TtViewKind.full), landscape: false)).sizes.first;
      expect(up.$2, greaterThan(up.$1));
      // days on a page
      final perDay = await make(sectionsToPrint(b, kind: TtViewKind.full), days: 1);
      expect(pages(perDay), 5);
      expect(pages(await make(sectionsToPrint(b, kind: TtViewKind.full), days: 2)), 3);
      expect(pages(await make(sectionsToPrint(b, kind: TtViewKind.teacher, teacher: b.teachersWithLessons.first), days: 1)), 1, reason: 'a teacher\'s sheet is one page with all the days');
      // colour and plain differ, and carry the same words
      final col = await make(sectionsToPrint(b, kind: TtViewKind.full)), mono = await make(sectionsToPrint(b, kind: TtViewKind.full), colour: false);
      expect(text(col), text(mono));
      expect(String.fromCharCodes(col).contains(' rg'), isTrue);
      expect(String.fromCharCodes(col).length != String.fromCharCodes(mono).length, isTrue);
      // the person's own sizes change the columns, not the words
      final mine = await make(sectionsToPrint(b, kind: TtViewKind.full), arrange: const TtArrange(cols: {'480-520': 300}));
      expect(String.fromCharCodes(mine) != String.fromCharCodes(col), isTrue);
      for (final w in ['Monday', 'Friday', 'Form 1', 'Form 2', '08:00', 'Test School']) {
        expect(text(mine), contains(w), reason: 'their own sizes keep the words: $w');
      }
    });
  });

  for (final (label, size) in [('wide', const Size(1280, 800)), ('phone', const Size(390, 844))]) {
    testWidgets('Print opens the preview with its choices first ($label); a choice makes the pages again', (t) async {
      await startShellTests(t);
      final s = await timetableSchool();
      session.user.put('tt:view${s.id}', 'full');
      final seen = <Uint8List>[];
      pdfPageImager = (pdf, page, dpi) async {
        if (seen.isEmpty || !identical(seen.last, pdf)) seen.add(pdf);
        return null;
      };
      await pumpPage(t, s, TimetablePage(id: hexOf(Ids.tt)), size: size);
      await t.tap(find.byTooltip('Print'));
      for (var i = 0; i < 20; i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await t.pump(const Duration(milliseconds: 100));
      }
      expect(find.byType(PdfPreviewPage), findsOneWidget);
      expect(seen, isNotEmpty);
      final first = pdfPages(seen.first);
      expect(first.sizes.first.$1, closeTo(842, 1), reason: 'A4 sideways to begin with');
      if (label == 'phone') {
        await t.tap(find.byKey(const ValueKey('pdf-choices')));
        await t.pumpAndSettle();
      }
      for (final c in ['Paper', 'Turn', 'Ink', 'Days on a page']) {
        expect(find.text(c), findsOneWidget, reason: c);
      }
      expect(find.text('As shown'), findsOneWidget, reason: 'what is shown is printed first');
      expect(find.text('What'), findsNothing);
      await t.tap(find.text('The whole set'));
      await t.pumpAndSettle();
      expect(find.text('What'), findsOneWidget, reason: 'the whole set has its choices');
      await t.tap(find.text('As shown'));
      await t.pumpAndSettle();
      await t.tap(find.text('A3'));
      for (var i = 0; i < 20; i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await t.pump(const Duration(milliseconds: 100));
      }
      expect(pdfPages(seen.last).sizes.first.$1, closeTo(1191, 1), reason: 'the pages changed with the choice');
      await t.tap(find.text('Upright'));
      for (var i = 0; i < 20; i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await t.pump(const Duration(milliseconds: 100));
      }
      final up = pdfPages(seen.last).sizes.first;
      expect(up.$1, closeTo(842, 1));
      expect(up.$2, closeTo(1191, 1));
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 1));
    });
  }

  testWidgets('the full view prints the whole week or a poster for each day, one day or all; plain black on white to begin with', (t) async {
    await startShellTests(t);
    final big = await bigSchool(grades: 2, perGrade: 4);
    session.user.put('tt:view${big.school.id}', 'full');
    final seen = <Uint8List>[];
    pdfPageImager = (pdf, page, dpi) async {
      if (seen.isEmpty || !identical(seen.last, pdf)) seen.add(pdf);
      return null;
    };
    Future<void> settle() async {
      for (var i = 0; i < 20; i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await t.pump(const Duration(milliseconds: 100));
      }
    }

    await pumpPage(t, big.school, TimetablePage(id: big.id), size: const Size(1280, 900));
    await t.tap(find.byTooltip('Print'));
    await settle();
    expect(pdfPages(seen.last).count, 3, reason: 'the whole week as before (all days, broken between days where rows would be too low)');
    expect(find.text('Plain'), findsWidgets, reason: 'the ink choice starts on Plain');
    for (final c in ['Print as', 'Days on a page']) {
      expect(find.text(c), findsOneWidget, reason: c);
    }
    await t.tap(find.text('Poster by day'));
    await settle();
    expect(pdfPages(seen.last).count, 5, reason: 'a page for each day');
    expect(find.text('Day'), findsOneWidget);
    expect(find.text('Days on a page'), findsNothing);
    await t.tap(find.text('Wed'));
    await settle();
    expect(pdfPages(seen.last).count, 1, reason: 'one day');
    final plain = seen.last;
    await t.tap(find.text('Colour').last);
    await settle();
    expect(identical(seen.last, plain), isFalse, reason: 'colour is a choice: the pages are made again');
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 1));
  });

  for (final (label, size, text) in [('320 text 2', const Size(320, 640), 2.0), ('1024 text 2', const Size(1024, 700), 2.0), ('1920', const Size(1920, 1080), 1.0)]) {
    testWidgets('the preview at $label has no overflow, with its choices', (t) async {
      await startShellTests(t);
      final s = await timetableSchool();
      session.user.put('tt:view${s.id}', 'full');
      pdfPageImager = (pdf, page, dpi) async => null;
      await pumpPage(t, s, TimetablePage(id: hexOf(Ids.tt)), size: size, text: text);
      await t.tap(find.byTooltip('Print'));
      for (var i = 0; i < 10; i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await t.pump(const Duration(milliseconds: 100));
      }
      expect(find.byType(PdfPreviewPage), findsOneWidget);
      if (find.byKey(const ValueKey('pdf-choices')).evaluate().isNotEmpty) {
        await t.tap(find.byKey(const ValueKey('pdf-choices')));
        await t.pumpAndSettle();
      }
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 1));
    });
  }
}

Future<Uint8List> timetableSchoolPdf(TtBook b, List<TtSection> sections, PdfPageFormat f, bool landscape) =>
    timetablePdf(b, school: 'Test School', sections: sections, colour: true, format: f, landscape: landscape, useFonts: false, compress: true, printed: DateTime(2026, 12, 31));
