// Pictures (phone 390 and wide 1280, real fonts) of the work page, the check page and the full timetable of a school where some students of a class do not
// take the subject: only when SHOTS names a folder (SHOTS=/some/folder flutter test test/together_shots_test.dart). They are not kept in the repository.
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:eduxal_core/content.dart';
import 'package:eduxal_core/eduxal_core.dart' show toastHost;
import 'package:eduxal_school/content/store.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/screens/children_screens.dart' as child;
import 'package:eduxal_school/screens/office_terms.dart' show TermsArea;
import 'package:eduxal_school/screens/school_timetable.dart';
import 'package:eduxal_school/session.dart';
import 'package:eduxal_school/timetable/generate_page.dart';
import 'package:eduxal_school/ui/scope.dart';
import 'package:eduxal_school/work/check_page.dart';
import 'package:eduxal_school/work/work_page.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/class_school.dart';
import 'support/shell_kit.dart' show startShellTests;
import 'support/tt_school.dart';
import 'support/harness.dart' show idOf, insertRow;

const _all = [('assessments', 'list'), ('assessments', 'view'), ('assessments', 'edit'), ('results', 'view'), ('results', 'scan'), ('results', 'score'), ('results', 'accept'), ('results', 'list'), ('results', 'repin'), ('results', 'pin'), ('results', 'pages'), ('results', 'absent'), ('results', 'release')];
const _v = '6763a1f0a1b2c3d4e5f6aa01';
String qid(int i) => '6763a1f0a1b2c3d4e5f6${(0x100 + i).toRadixString(16).padLeft(4, '0')}';

class Bank extends ContentStore {
  Bank() : super('s');
  static const items = [(2, 0), (2, 1), (2, 2), (3, 1), (3, 1), (4, 2), (1, 0), (5, 2), (2, 1), (3, 2)];
  @override
  Future<TopicContent> topic(String topic) async => TopicContent(const [], [for (final (i, x) in items.indexed) Published(id: qid(i), version: _v, marks: x.$1, difficulty: x.$2)]);
  @override
  Future<Question> question(String id, String version) async {
    final i = int.parse(id.substring(20), radix: 16) - 0x100;
    return Question.of({
      'stem': 'Question $i: add the fractions',
      'parts': [
        {'text': 'Part', 'marks': items[i].$1, 'answer': 'answer $i', 'rubric': [{'marks': items[i].$1, 'point': 'point $i'}]},
      ],
    });
  }

  @override
  Future<Uint8List?> media(String lesson, String media) async => null;
}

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
    contentStoreFor = (_) => Bank();
  });
  tearDownAll(() => contentStoreFor = ContentStore.new);

  final key = GlobalKey();
  Future<void> show(WidgetTester t, SchoolCtx s, Widget page, Size size, String name, {String? tap, String? wait}) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(RepaintBoundary(
      key: key,
      child: School(
        ctx: s,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          builder: (c, w) => MediaQuery(data: MediaQuery.of(c).copyWith(textScaler: TextScaler.noScaling), child: toastHost(c, w)),
          home: Scaffold(body: page),
        ),
      ),
    ));
    await t.pump(const Duration(milliseconds: 600));
    await t.pump(const Duration(milliseconds: 600));
    for (var i = 0; wait != null && i < 300 && find.text(wait).evaluate().isEmpty; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await t.pump();
    }
    if (tap != null) {
      await t.ensureVisible(find.text(tap));
      await t.tap(find.text(tap));
      await t.pumpAndSettle();
    }
    expect(t.takeException(), isNull, reason: name);
    await t.pump(const Duration(milliseconds: 300));
    await t.runAsync(() async {
      final r = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final img = await r.toImage(pixelRatio: 1);
      final data = await img.toByteData(format: ui.ImageByteFormat.png);
      Directory(out).createSync(recursive: true);
      File('$out/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
    });
  }

  /// Seven students in Blue, the subject optional and taken by the first four; one who stopped has a mark.
  Future<SchoolCtx> classWork({bool draft = false}) async {
    final s = await classSchool(role: 'teacher', grants: _all, work: false, girls: 7, boys: 0, history: false);
    s.sync.onlineNow.value = true;
    final now = DateTime.now().millisecondsSinceEpoch;
    s.db.execute('UPDATE subjects SET optional = 1 WHERE id = ?', [cid(30)]);
    for (final i in [0, 1, 2, 3]) {
      ins(s.db, 'takes', {'student': cid(100 + i), 'subject': cid(30), 'created': now});
    }
    final list = '[${[for (var i = 0; i < 4; i++) '["${qid(i)}","$_v"]'].join(',')}]';
    ins(s.db, 'assessments', {'id': cid(70), 'allocation': cid(40), 'item': cid(31), 'kind': 0, 'title': 'Fractions quiz', 'marks': 10, 'due': now + 86400000, 'created': now, 'updated': now, 'shared': 1, 'list': list, if (!draft) 'accepted': now});
    if (!draft) {
      for (final i in [0, 1, 2, 3]) {
        ins(s.db, 'picks', {'student': cid(100 + i), 'item': cid(70), 'list': list, 'created': now, 'accepted': now, 'updated': now, 'pages': 1});
      }
      ins(s.db, 'results', {'student': cid(100), 'item': cid(70), 'kind': 0, 'score': 8, 'status': 1, 'updated': now});
      ins(s.db, 'results', {'student': cid(104), 'item': cid(70), 'kind': 0, 'score': 6, 'status': 1, 'updated': now});
      ins(s.db, 'absences', {'student': cid(102), 'item': cid(70), 'staff': cid(3), 'created': now});
    }
    return s;
  }

  for (final (label, size) in [('390', const Size(390, 1000)), ('1280', const Size(1280, 800))]) {
    testWidgets('the work page at $label', (t) async {
      await show(t, await classWork(), WorkPage(item: hexOf(cid(70))), size, 'work_$label');
    });
    testWidgets('the check page at $label', (t) async {
      await show(t, await classWork(draft: true), CheckPage(item: hexOf(cid(70))), size, 'check_$label');
    });
    for (final view in ['full', 'grades', 'teacher', 'subject']) {
      testWidgets('a draft opened from the list of timetables at $label, the $view view', (t) async {
        await startShellTests(t);
        final s = await timetableSchool(published: false);
        session.user.put('tt:colour${s.id}', null);
        session.user.put('tt:view${s.id}', view);
        await show(t, s, const TermsArea(), size, 'opened_${view}_$label', tap: 'Term 1 timetable');
        session.user.put('tt:view${s.id}', null);
      });
    }
    testWidgets('a timetable just made, before it is saved, at $label', (t) async {
      await startShellTests(t);
      final s = await timetableSchool();
      await show(t, s, GeneratePage(term: hexOf(Ids.term), termName: 'Term 1', name: 'Term 1 new'), size, 'made_$label', wait: 'The week');
    });
    testWidgets('the week of a child at $label', (t) async {
      await startShellTests(t);
      final s = await timetableSchool(owner: false);
      insertRow(s.db, 'students', {'id': idOf(301), 'name': 'Amina', 'number': 1, 'gender': 0, 'created': now0, 'updated': now0});
      insertRow(s.db, 'placements', {'stream': Ids.blue, 'student': idOf(301), 'joined': now0, 'left': null});
      await show(t, s, child.TimetablePage(kid: hexOf(idOf(301))), size, 'child_$label');
    });
    testWidgets('the full timetable at $label, a class where some do not take the subject', (t) async {
      await startShellTests(t);
      final s = await timetableSchool();
      var n = 0;
      for (final (id, name, stream) in [(idOf(301), 'Amina', Ids.blue), (idOf(302), 'Brian', Ids.blue), (idOf(303), 'Carol', Ids.blue), (idOf(304), 'Dan', Ids.green)]) {
        insertRow(s.db, 'students', {'id': id, 'name': name, 'number': ++n, 'gender': 0, 'created': now0, 'updated': now0});
        insertRow(s.db, 'placements', {'stream': stream, 'student': id, 'joined': now0, 'left': null});
      }
      s.db.execute('UPDATE subjects SET optional = 1 WHERE id = ?', [Ids.english]);
      insertRow(s.db, 'takes', {'student': idOf(301), 'subject': Ids.english, 'created': now0});
      session.user.put('tt:colour${s.id}', null);
      session.user.put('tt:view${s.id}', null);
      await show(t, s, TimetablePage(id: hexOf(Ids.tt)), size, 'timetable_$label');
    });
  }
}
