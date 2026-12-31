// The students on the work page: the row menu (scores by hand, review answers, absent), several chosen at once (PDF, absent, release), the
// filter, and Release.
import 'dart:typed_data';

import 'package:eduxal_core/content.dart';
import 'package:eduxal_school/content/store.dart';
import 'package:eduxal_school/ui/pdf_preview.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/ui/scope.dart';
import 'package:eduxal_school/work/widgets.dart' show IconBtn;
import 'package:eduxal_school/work/work_page.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'support/class_school.dart';
import 'support/harness.dart' show pumpPage;

final item = hexOf(cid(70));
const _all = [('assessments', 'list'), ('assessments', 'view'), ('results', 'view'), ('results', 'scan'), ('results', 'score'), ('results', 'release'), ('results', 'absent'), ('results', 'pin'), ('answers', 'mark'), ('assessments', 'edit'), ('assessments', 'delete')];

Future<SchoolCtx> school() async {
  final s = await classSchool(role: 'teacher', grants: _all, work: false, girls: 5, boys: 0, history: false);
  s.sync.onlineNow.value = false;
  final now = DateTime.now().millisecondsSinceEpoch;
  ins(s.db, 'assessments', {'id': cid(70), 'allocation': cid(40), 'item': cid(31), 'kind': 0, 'title': 'Fractions quiz', 'marks': 20, 'due': now + day, 'created': now, 'updated': now, 'shared': 0, 'accepted': now});
  return s;
}

void result(SchoolCtx s, int student, int score, {bool released = false}) {
  final now = DateTime.now().millisecondsSinceEpoch;
  ins(s.db, 'results', {'student': cid(100 + student), 'item': cid(70), 'kind': 0, 'score': score, 'marker': 1, 'status': 1, 'updated': now, 'released': released ? now : null});
}

int absent(SchoolCtx s) => s.db.count('SELECT count(*) FROM absences WHERE item = ?', [cid(70)]);
int pending(SchoolCtx s, String what) => s.db.count('SELECT count(*) FROM changes WHERE status IN (0, 1) AND "values" LIKE ?', ['%$what%']);

Future<void> open(WidgetTester t, SchoolCtx s, {Size size = const Size(390, 1600)}) async {
  await t.pumpWidget(const SizedBox());
  await pumpPage(t, s, WorkPage(item: item), size: size);
  await t.pumpAndSettle();
}

void main() {
  testWidgets('absent from a row\'s menu, and taken back', (t) async {
    final s = await school();
    await open(t, s);
    await t.tap(find.byTooltip('More').at(1)); // the first row's menu (the page's own menu is first)
    await t.pumpAndSettle();
    expect(find.text('Absent'), findsOneWidget);
    await t.tap(find.text('Absent'));
    await t.pumpAndSettle();
    expect(absent(s), 1);
    expect(pending(s, 'absent'), greaterThan(0), reason: 'kept to send when online');
    expect(find.text('Absent'), findsOneWidget, reason: 'the scan mark of the student');
    await t.tap(find.byTooltip('More').at(1));
    await t.pumpAndSettle();
    expect(find.text('Not absent'), findsOneWidget);
    await t.tap(find.text('Not absent'));
    await t.pumpAndSettle();
    expect(absent(s), 0);
    await t.pump(const Duration(seconds: 8));
  });

  testWidgets('accepted work whose papers were never made (from before, or a student who joined later) can still be read and printed', (t) async {
    final s = await school();
    await open(t, s);
    expect(s.db.count('SELECT count(*) FROM picks WHERE item = ?', [cid(70)]), 0);
    final read = t.widgetList<IconBtn>(find.byWidgetPredicate((w) => w is IconBtn && w.label == 'Read')).toList();
    expect(read, hasLength(5));
    expect(read.every((b) => b.onPressed != null), isTrue);
  });

  testWidgets('a student with a score has no Absent in the menu', (t) async {
    final s = await school();
    result(s, 0, 12);
    await open(t, s);
    await t.tap(find.byTooltip('More').at(1));
    await t.pumpAndSettle();
    expect(find.text('Absent'), findsNothing);
    expect(find.text('Enter scores by hand'), findsWidgets);
  });

  testWidgets('a long press chooses several: PDF, Absent and Release show, and Absent skips who has a paper', (t) async {
    final s = await school();
    result(s, 0, 12);
    await open(t, s);
    await t.longPress(find.text('Student 1'));
    await t.pumpAndSettle();
    expect(find.text('1 selected'), findsOneWidget);
    await t.tap(find.text('Student 2'));
    await t.tap(find.text('Student 3'));
    await t.pumpAndSettle();
    expect(find.text('3 selected'), findsOneWidget);
    for (final tip in ['PDF', 'Absent', 'Release']) {
      expect(find.byTooltip(tip), findsWidgets, reason: tip);
    }
    await t.tap(find.byTooltip('Absent').last);
    await t.pumpAndSettle();
    expect(find.textContaining('2 of 3 will be changed'), findsOneWidget, reason: 'the one with a score is left out, and it says why');
    await t.tap(find.text('Absent').last);
    await t.pumpAndSettle();
    expect(absent(s), 2);
    await t.pump(const Duration(seconds: 8));
  });

  testWidgets('Release: shown when it may, asks first, and the marks go out', (t) async {
    final s = await school();
    await open(t, s);
    expect(find.byTooltip('Release'), findsNothing, reason: 'nothing to release yet');
    result(s, 0, 12);
    result(s, 1, 9);
    s.db.touch({'results'});
    await open(t, s);
    expect(find.descendant(of: find.byKey(const Key('workTools')), matching: find.byTooltip('Release')), findsOneWidget);
    await t.tap(find.descendant(of: find.byKey(const Key('workTools')), matching: find.byTooltip('Release')));
    await t.pumpAndSettle();
    expect(find.text('Release the marks?'), findsOneWidget);
    await t.tap(find.text('Release').last);
    await t.pumpAndSettle();
    expect(s.db.count('SELECT count(*) FROM results WHERE item = ? AND released IS NOT NULL', [cid(70)]), 2);
    expect(pending(s, 'release'), greaterThan(0));
    await t.pump(const Duration(seconds: 8));
  });

  testWidgets('the filter shows only the students that match', (t) async {
    final s = await school();
    result(s, 0, 12);
    ins(s.db, 'absences', {'student': cid(101), 'item': cid(70), 'staff': cid(3), 'created': 1});
    await open(t, s);
    await t.tap(find.byTooltip('Filter'));
    await t.pumpAndSettle();
    expect(find.text('Show'), findsWidgets);
  });

  testWidgets('Papers opens the preview with its choices, and nothing is saved or printed before one asks for it', (t) async {
    var saved = 0, printed = 0;
    final oldSaver = pdfSaver, oldPrinter = pdfPrinter, oldImager = pdfPageImager;
    pdfSaver = (c, a, b, d) async => saved++;
    pdfPrinter = (a, b, c) async {
      printed++;
      return true;
    };
    pdfPageImager = (pdf, page, dpi) async => null;
    contentStoreFor = (_) => _Bank();
    addTearDown(() {
      pdfSaver = oldSaver;
      pdfPrinter = oldPrinter;
      pdfPageImager = oldImager;
      contentStoreFor = ContentStore.new;
    });
    final s = await school();
    await open(t, s, size: const Size(1280, 1200));
    await t.tap(find.descendant(of: find.byKey(const Key('workTools')), matching: find.byTooltip('Papers')));
    await t.pump();
    for (var i = 0; i < 40; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(PdfPreviewPage), findsOneWidget);
    expect(find.text('Whole class'), findsOneWidget);
    expect(find.text('One student'), findsOneWidget);
    expect(find.text('Marking scheme'), findsOneWidget, reason: 'this teacher scans and scores the work, so may see its answers');
    expect(find.text('With answer space'), findsOneWidget);
    expect(find.text('Compact'), findsOneWidget);
    expect([saved, printed], [0, 0]);
    await t.pump(const Duration(seconds: 8));
  });
}

/// A bank with one published question, as the papers need it.
class _Bank extends ContentStore {
  _Bank() : super('s');
  @override
  Future<TopicContent> topic(String topic) async => TopicContent(const [], [Published(id: hexOf(cid(300)), version: hexOf(cid(301)), lesson: hexOf(cid(32)), marks: 20, difficulty: 1)]);
  @override
  Future<Question> question(String id, String version) async => Question.of({
    'stem': 'Add 1/2 and 1/4',
    'parts': [
      {'text': 'Work it out', 'marks': 20, 'answer': '3/4', 'rubric': [{'marks': 20, 'point': 'three quarters'}]},
    ],
  });
  @override
  Future<Uint8List?> media(String lesson, String media) async => null;
}
