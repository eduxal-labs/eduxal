// Scanning from the work page: one scan icon at the top (none on rows), the scan mark of each student, "x of y complete" and who still misses
// which page, what is kept on this device and sent later, and the pages nobody could place.
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/screens/classes_scan.dart';
import 'package:eduxal_school/ui/kit.dart' show Segments;
import 'package:eduxal_school/ui/scope.dart';
import 'package:eduxal_school/work/state.dart';
import 'package:eduxal_school/work/work_page.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'support/class_school.dart';
import 'support/harness.dart' show pumpPage;

final item = hexOf(cid(70));
const _all = [('assessments', 'list'), ('assessments', 'view'), ('results', 'view'), ('results', 'scan'), ('results', 'score'), ('results', 'mark'), ('results', 'discard'), ('results', 'place'), ('results', 'absent')];

Future<SchoolCtx> school({bool online = true, List<(String, String)> grants = _all, String role = 'teacher'}) async {
  final s = await classSchool(role: role, grants: grants, work: false, girls: 4, boys: 0, history: false);
  s.sync.onlineNow.value = online;
  final now = DateTime.now().millisecondsSinceEpoch;
  ins(s.db, 'assessments', {'id': cid(70), 'allocation': cid(40), 'item': cid(31), 'kind': 0, 'title': 'Fractions quiz', 'marks': 20, 'due': now + day, 'created': now, 'updated': now, 'shared': 0, 'accepted': now});
  return s;
}

void page(SchoolCtx s, int student, int n, int of, {int status = 1}) {
  ins(s.db, 'sheets', {'id': cid(500 + student * 10 + n), 'scan': cid(900 + student), 'item': cid(70), 'student': cid(100 + student), 'page': n, 'pages': of, 'questions': 1, 'marks': 20, 'cuts': '[["aa","bb"]]', 'status': status, 'staff': cid(3), 'created': 1, 'updated': 1});
}

Future<void> open(WidgetTester t, SchoolCtx s, {String tab = 'students', Size size = const Size(390, 1200)}) async {
  await t.pumpWidget(const SizedBox());
  await pumpPage(t, s, WorkPage(item: item, tab: tab), size: size, settle: false);
  await t.pump(const Duration(milliseconds: 400));
}

void main() {
  testWidgets('one scan icon at the top, first, and none on the student rows', (t) async {
    final s = await school();
    await open(t, s);
    expect(find.byTooltip('Scan'), findsOneWidget);
    final tools = find.descendant(of: find.byKey(const Key('workTools')), matching: find.byType(Tooltip));
    expect((tools.evaluate().first.widget as Tooltip).message, 'Scan', reason: 'first among the icons');
    await open(t, await school(grants: const [('assessments', 'list'), ('results', 'view')]));
    expect(find.byTooltip('Scan'), findsNothing, reason: 'whoever may not scan is not shown it');
  });

  testWidgets('x of y complete, and who still misses which page', (t) async {
    final s = await school();
    page(s, 0, 1, 2);
    page(s, 1, 1, 1);
    page(s, 2, 1, 3);
    page(s, 2, 2, 3);
    await open(t, s);
    expect(find.textContaining('1 of 4 complete'), findsOneWidget);
    expect(find.textContaining('Student 1: page 2 of 2'), findsOneWidget);
    expect(find.textContaining('Student 3: page 3 of 3'), findsOneWidget);
    await open(t, s, tab: 'scans');
    expect(find.text('PAPERS · 1 OF 4 COMPLETE'), findsOneWidget);
    expect(find.text('Student 1: page 2 of 2'), findsOneWidget);
  });

  testWidgets('the scan mark: all pages, n of m, none, needs a person, reading, absent', (t) async {
    final s = await school();
    page(s, 0, 1, 1);
    page(s, 1, 1, 3);
    ins(s.db, 'sheets', {'id': cid(700), 'scan': cid(701), 'item': cid(70), 'student': cid(102), 'page': 1, 'pages': 2, 'cuts': '[]', 'status': 3, 'problem': 1, 'staff': cid(3), 'created': 1, 'updated': 1});
    ins(s.db, 'absences', {'student': cid(103), 'item': cid(70), 'staff': cid(3), 'created': 1});
    await open(t, s);
    final marks = [for (final e in find.byType(ScanMarkView).evaluate()) (e.widget as ScanMarkView).row.mark];
    expect(marks, [ScanMark.complete, ScanMark.partial, ScanMark.problem, ScanMark.absent]);
    expect(find.text('1 of 3'), findsOneWidget);
    expect(find.text('Absent'), findsOneWidget);
    await t.tap(find.text('1 of 3'));
    await t.pumpAndSettle();
    expect(find.textContaining('1 of 3 pages scanned'), findsOneWidget, reason: 'tap: which pages');
    expect(find.textContaining('page 2, page 3'), findsOneWidget);
  });

  testWidgets('pages nobody could place go to a short To sort out list, and say whose and which page', (t) async {
    final s = await school();
    ins(s.db, 'sheets', {'id': cid(800), 'scan': cid(801), 'item': cid(70), 'page': 2, 'pages': 2, 'cuts': '[]', 'status': 3, 'problem': 2, 'staff': cid(3), 'created': 1, 'updated': 1});
    ins(s.db, 'sheets', {'id': cid(802), 'scan': cid(803), 'item': cid(70), 'status': 3, 'problem': 1, 'staff': cid(3), 'created': 1, 'updated': 1});
    ins(s.db, 'sheets', {'id': cid(804), 'scan': cid(805), 'item': cid(70), 'student': cid(100), 'page': 1, 'pages': 2, 'cuts': '[["aa","bb"]]', 'status': 3, 'problem': 11, 'staff': cid(3), 'created': 1, 'updated': 1});
    await open(t, s, tab: 'scans');
    expect(find.text('TO SORT OUT'), findsOneWidget);
    expect(find.text('Whose page? · page 2'), findsOneWidget);
    expect(find.text('A page nobody could place'), findsOneWidget);
    expect(find.text('Student 1 · page 1'), findsOneWidget, reason: 'an old paper says whose it is');
    expect(find.textContaining('earlier paper'), findsOneWidget);
    expect(find.textContaining('Scans · 3'), findsOneWidget);
  });

  testWidgets('offline: kept on this device and sent later, and the page says so', (t) async {
    final s = await school(online: false);
    sampleSheets(s, item);
    await open(t, s, tab: 'scans');
    expect(find.text('Waiting'), findsWidgets);
    expect(find.textContaining('uploads when online'), findsWidgets);
    await open(t, s);
    expect(find.textContaining('kept on this device'), findsWidgets);
    expect(t.takeException(), isNull);
  });

  for (final (label, size) in [('320', const Size(320, 2600)), ('390', const Size(390, 2600)), ('1024', const Size(1024, 800)), ('1280', const Size(1280, 800))]) {
    testWidgets('the Scans tab at $label with text size 2 does not overflow', (t) async {
      final s = await school();
      sampleSheets(s, item);
      page(s, 0, 1, 2);
      await pumpPage(t, s, WorkPage(item: item, tab: 'scans'), size: size, text: 2, settle: false);
      await t.pump(const Duration(milliseconds: 400));
      expect(t.takeException(), isNull);
      expect(find.byType(Segments<String>), findsOneWidget);
    });
  }
}
