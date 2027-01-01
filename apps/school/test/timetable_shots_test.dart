// Pictures of the timetable (real theme, real fonts) and of its paper: only when SHOTS names a folder
// (SHOTS=/some/folder flutter test test/timetable_shots_test.dart). They are not kept in the repository.
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:eduxal_core/eduxal_core.dart' show ExSwitch, eduxalTheme, toastHost;
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/screens/children_screens.dart' as child;
import 'package:eduxal_school/timetable/generate_page.dart';
import 'package:eduxal_school/screens/school_timetable.dart';
import 'package:eduxal_school/session.dart';
import 'package:eduxal_school/timetable/tt_arrange.dart';
import 'package:eduxal_school/timetable/tt_data.dart';
import 'package:eduxal_school/timetable/tt_pdf.dart';
import 'package:eduxal_school/timetable/tt_views.dart';
import 'package:eduxal_school/ui/pdf_preview.dart' show pdfPageImager;
import 'package:eduxal_school/ui/scope.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdf/pdf.dart';

import 'support/big_tt.dart';
import 'support/harness.dart' show idOf, insertRow;
import 'support/shell_kit.dart' show startShellTests;
import 'support/tt_school.dart';

Future<void> loadFont(String family, String path) async {
  final bytes = File(path).readAsBytesSync();
  final l = FontLoader(family)..addFont(Future.value(ByteData.view(bytes.buffer)));
  await l.load();
}

void main() {
  final out = Platform.environment['SHOTS'];
  if (out == null) {
    test('pictures are only made when SHOTS is set', () {}, skip: true);
    return;
  }
  setUpAll(() async {
    await loadFont('packages/eduxal_core/Inter', '../../packages/eduxal_core/fonts/Inter.ttf');
    await loadFont('packages/eduxal_core/PlusJakartaSans', '../../packages/eduxal_core/fonts/PlusJakartaSans.ttf');
    final lucide = '${Platform.environment['HOME'] ?? '/root'}/.pub-cache/hosted/pub.dev/lucide_icons_flutter-4.0.5/assets';
    await loadFont('packages/lucide_icons_flutter/Lucide', '$lucide/lucide.ttf');
    for (final w in [100, 200, 300, 400, 500, 600]) {
      await loadFont('packages/lucide_icons_flutter/Lucide$w', '$lucide/build_font/LucideVariable-w$w.ttf');
    }
    await loadFont('Roboto', '../../packages/eduxal_core/fonts/Inter.ttf');
    Directory(out).createSync(recursive: true);
  });

  final key = GlobalKey();
  Future<void> shot(WidgetTester t, String name) async {
    await t.pump(const Duration(milliseconds: 300));
    await t.runAsync(() async {
      final r = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final img = await r.toImage(pixelRatio: 1);
      final data = await img.toByteData(format: ui.ImageByteFormat.png);
      File('$out/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
    });
  }

  Future<void> show(WidgetTester t, SchoolCtx s, String id, Size size, String name, {double text = 1, String? view, String? kind, bool edit = false, String? stream, bool plain = false, String? filter}) async {
    session.user.put('tt:colour${s.id}', plain ? 'plain' : null);
    session.user.put('tt:view${s.id}', kind);
    session.user.put('tt:filter${s.id}:teacher', filter);
    session.user.put('tt:filter${s.id}:subject', filter);
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(RepaintBoundary(
      key: key,
      child: School(
        ctx: s,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: eduxalTheme(),
          builder: (c, w) => MediaQuery(data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(text)), child: toastHost(c, w)),
          home: TimetablePage(key: ValueKey(name), id: id, stream: stream),
        ),
      ),
    ));
    await t.pumpAndSettle();
    if (edit) {
      await t.tap(find.byType(ExSwitch).first);
      await t.pumpAndSettle();
    }
    expect(t.takeException(), isNull, reason: name);
    await shot(t, name);
  }

  for (final (label, size, text) in [('wide1280', const Size(1280, 800), 1.0), ('wide1920', const Size(1920, 1080), 1.0), ('wide1024', const Size(1024, 700), 1.0), ('phone390', const Size(390, 844), 1.0), ('phone320x2', const Size(320, 640), 2.0)]) {
    testWidgets('small school $label', (t) async {
      await startShellTests(t);
      final s = await timetableSchool();
      for (final k in ['full', 'grades', 'teacher', 'subject']) {
        await show(t, s, hexOf(Ids.tt), size, 'small-$k-$label', text: text, kind: k);
      }
      // a class of a grade (the link that opens a class), and the filters of a teacher
      await show(t, s, hexOf(Ids.tt), size, 'small-class-$label', text: text, kind: 'grades', stream: hexOf(Ids.green));
      await show(t, s, hexOf(Ids.tt), size, 'small-teacher-filtered-$label', text: text, kind: 'teacher', filter: '${hexOf(Ids.form4)}|${hexOf(Ids.green)}|1');
      await show(t, s, hexOf(Ids.tt), size, 'small-teacher-nothing-$label', text: text, kind: 'teacher', filter: '${hexOf(Ids.form3)}||2');
    });
  }
  for (final (label, size) in [('wide1280', const Size(1280, 800)), ('wide1920', const Size(1920, 1080)), ('phone390', const Size(390, 844))]) {
    testWidgets('big school $label', (t) async {
      await startShellTests(t);
      final big = await bigSchool(grades: 3, perGrade: 10);
      await show(t, big.school, big.id, size, 'big-full-$label', kind: 'full');
      await show(t, big.school, big.id, size, 'big-grades-$label', kind: 'grades');
      await show(t, big.school, big.id, size, 'big-class-$label', kind: 'grades', stream: hexOf(big.school.db.first('SELECT id FROM streams ORDER BY name LIMIT 1')!['id']));
    });
  }
  testWidgets('plain', (t) async {
    await startShellTests(t);
    final big = await bigSchool(grades: 2, perGrade: 4);
    await show(t, big.school, big.id, const Size(1280, 800), 'plain-full', kind: 'full', plain: true);
    await show(t, big.school, big.id, const Size(1280, 800), 'plain-class', kind: 'grades', stream: hexOf(big.school.db.first('SELECT id FROM streams ORDER BY name LIMIT 1')!['id']), plain: true);
  });

  testWidgets('edit on', (t) async {
    await startShellTests(t);
    final s = await timetableSchool();
    await show(t, s, hexOf(Ids.tt), const Size(1280, 800), 'edit-on', kind: 'full', edit: true);
  });

  Future<void> pdfs(WidgetTester t, String name, TtBook b, List<TtSection> secs, {PdfPageFormat f = PdfPageFormat.a4, bool landscape = true, bool colour = true, int days = 0, TtArrange arrange = TtArrange.auto}) async {
    final bytes = await t.runAsync(() => timetablePdf(b, school: 'Eduxal Demo School', sections: secs, colour: colour, format: f, landscape: landscape, daysPerPage: days, arrange: arrange, printed: DateTime(2026, 12, 31)));
    File('$out/$name.pdf').writeAsBytesSync(bytes!);
    Process.runSync('pdftoppm', ['-r', '70', '-png', '$out/$name.pdf', '$out/$name']);
  }

  Future<ui.Image?> poppler(Uint8List pdf, int page, double dpi) async {
    final dir = Directory.systemTemp.createTempSync('pv');
    try {
      File('${dir.path}/a.pdf').writeAsBytesSync(pdf);
      final r = await Process.run('pdftoppm', ['-r', '$dpi', '-f', '${page + 1}', '-l', '${page + 1}', '-png', '${dir.path}/a.pdf', '${dir.path}/o']);
      if (r.exitCode != 0) return null;
      final f = dir.listSync().whereType<File>().firstWhere((x) => x.path.endsWith('.png'));
      final codec = await ui.instantiateImageCodec(f.readAsBytesSync());
      return (await codec.getNextFrame()).image;
    } finally {
      dir.deleteSync(recursive: true);
    }
  }

  for (final (label, size) in [('wide', const Size(1280, 800)), ('phone', const Size(390, 844))]) {
    testWidgets('preview $label', (t) async {
      await startShellTests(t);
      pdfPageImager = poppler;
      final s = await timetableSchool();
      await show(t, s, hexOf(Ids.tt), size, 'before-preview-$label', kind: 'teacher', filter: '${hexOf(Ids.form4)}||1');
      await t.tap(find.byTooltip('Print'));
      for (var i = 0; i < 30; i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
        await t.pump(const Duration(milliseconds: 100));
      }
      await shot(t, 'preview-$label');
    });
  }

  for (final (label, size) in [('wide', const Size(1280, 800)), ('phone', const Size(390, 844))]) {
    testWidgets('child and new timetable $label', (t) async {
      await startShellTests(t);
      final s = await timetableSchool(owner: false);
      insertRow(s.db, 'students', {'id': idOf(90), 'name': 'Amina Noor', 'number': 1, 'gender': 0, 'created': now0, 'updated': now0});
      insertRow(s.db, 'placements', {'stream': Ids.blue, 'student': idOf(90), 'joined': now0, 'left': null});
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      Widget wrap(Widget home) => RepaintBoundary(
        key: key,
        child: School(
          ctx: s,
          child: MaterialApp(debugShowCheckedModeBanner: false, theme: eduxalTheme(), builder: (c, w) => toastHost(c, w), home: Scaffold(body: home)),
        ),
      );
      await t.pumpWidget(wrap(child.TimetablePage(kid: hexOf(idOf(90)))));
      await t.pumpAndSettle();
      await shot(t, 'child-week-$label');
      final owner = await timetableSchool();
      t.view.physicalSize = size;
      await t.pumpWidget(RepaintBoundary(
        key: key,
        child: School(ctx: owner, child: MaterialApp(debugShowCheckedModeBanner: false, theme: eduxalTheme(), builder: (c, w) => toastHost(c, w), home: GeneratePage(term: hexOf(Ids.term), termName: 'Term 1', name: 'Term 1 new'))),
      ));
      for (var i = 0; i < 300 && find.text('By class').evaluate().isEmpty; i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
        await t.pump();
      }
      await t.pumpAndSettle();
      await shot(t, 'generated-$label');
    });
  }

  testWidgets('paper', (t) async {
    await startShellTests(t);
    final s = await timetableSchool();
    final b = TtBook.load(s.db, hexOf(Ids.tt), weekdays: [1, 2, 3, 4, 5]);
    await pdfs(t, 'p-small-full', b, sectionsToPrint(b, kind: TtViewKind.full));
    await pdfs(t, 'p-small-teacher', b, sectionsToPrint(b, kind: TtViewKind.teacher, teacher: hexOf(Ids.tom)));
    await pdfs(t, 'p-small-class', b, sectionsToPrint(b, kind: TtViewKind.classes, stream: hexOf(Ids.blue)), colour: false);
    final big = await bigSchool(grades: 3, perGrade: 10);
    final bb = TtBook.load(big.school.db, big.id, weekdays: [1, 2, 3, 4, 5]);
    await pdfs(t, 'p-big-full-a4', bb, sectionsToPrint(bb, kind: TtViewKind.full));
    await pdfs(t, 'p-big-full-a3', bb, sectionsToPrint(bb, kind: TtViewKind.full), f: PdfPageFormat.a3);
    await pdfs(t, 'p-big-grade', bb, sectionsToPrint(bb, kind: TtViewKind.grades, grade: bb.grades.first.id), days: 1);
    final mid = await bigSchool(grades: 2, perGrade: 6);
    final mb = TtBook.load(mid.school.db, mid.id, weekdays: [1, 2, 3, 4, 5]);
    await pdfs(t, 'p-mid-full', mb, sectionsToPrint(mb, kind: TtViewKind.full));
    await pdfs(t, 'p-mid-mine', mb, sectionsToPrint(mb, kind: TtViewKind.full), arrange: const TtArrange(cols: {'480-520': 300}));
    await pdfs(t, 'p-mid-upright', mb, sectionsToPrint(mb, kind: TtViewKind.full), landscape: false);
  });

  // the whole table shrunk to fit: sizes from a small window to a large one, small, middle and very large schools
  for (final (label, size) in [('700x600', const Size(700, 600)), ('1024x640', const Size(1024, 640)), ('1280x720', const Size(1280, 720)), ('1920x1080', const Size(1920, 1080)), ('1920x700', const Size(1920, 700))]) {
    testWidgets('fit $label', (t) async {
      await startShellTests(t);
      final small = await timetableSchool();
      for (final k in ['full', 'classes', 'teacher']) {
        await show(t, small, hexOf(Ids.tt), size, 'fit-small-$k-$label', kind: k);
      }
      final mid = await bigSchool(grades: 2, perGrade: 4, lessons: 12);
      for (final k in ['full', 'classes']) {
        await show(t, mid.school, mid.id, size, 'fit-mid12-$k-$label', kind: k);
      }
      final big = await bigSchool(grades: 3, perGrade: 10);
      await show(t, big.school, big.id, size, 'fit-big-full-$label', kind: 'full');
    });
  }
}
