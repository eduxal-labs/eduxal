// A student's own questions, the PDF switch, and what the work page says about a paper that is not whole.
import 'package:eduxal_core/eduxal_core.dart' show ExSwitchTile;
import 'dart:convert';
import 'dart:typed_data';

import 'package:eduxal_core/content.dart';
import 'package:eduxal_school/content/demo_content.dart';
import 'package:eduxal_school/content/store.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/screens/classes_papers.dart';
import 'package:eduxal_school/work/state.dart' show ScanMark;
import 'package:eduxal_school/work/work_page.dart';
import 'package:eduxal_school/ui/scope.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'support/class_school.dart';
import 'support/harness.dart' show pumpPage;

/// The published questions of the demo, and nothing from the network.
class _Store extends ContentStore {
  _Store({this.missing = false}) : super('s');
  final bool missing;
  @override
  Future<TopicContent> topic(String topic) async => demoTopic(topic);
  @override
  Future<Question> question(String id, String version) async {
    if (missing) throw StateError('no network');
    return Question.of(demoVersion('questions', id));
  }

  @override
  Future<Uint8List?> media(String lesson, String media) async => demoMedia(media);
}

final item = hexOf(cid(70));
const _grants = [('results', 'view'), ('results', 'pin'), ('results', 'mark'), ('results', 'scan')];

Future<SchoolCtx> school({String role = 'teacher'}) async {
  final s = await classSchool(role: role, grants: _grants, work: false);
  final now = DateTime.now().millisecondsSinceEpoch;
  ins(s.db, 'assessments', {'id': cid(70), 'allocation': cid(40), 'item': cid(31), 'kind': 0, 'title': 'Fractions quiz', 'marks': 8, 'due': now + day, 'created': now, 'updated': now});
  return s;
}

void pin(SchoolCtx s, int student, List<int> questions) {
  ins(s.db, 'picks', {'student': cid(100 + student), 'item': cid(70), 'list': jsonEncode([for (final i in questions) [demoQuestion(i).$1, demoQuestion(i).$2, demoQuestion(i).$3]]), 'created': 1});
}

void sheet(SchoolCtx s, int student, int page, int pages, int questions, List<int?> cuts, {int status = 1}) {
  final now = DateTime.now().millisecondsSinceEpoch;
  ins(s.db, 'sheets', {
    'id': cid(500 + student * 10 + page),
    'scan': cid(900 + student),
    'item': cid(70),
    'student': cid(100 + student),
    'page': page,
    'pages': pages,
    'questions': questions,
    'marks': 8,
    'cuts': jsonEncode([for (final c in cuts) c == null ? [null, null] : [demoQuestion(c).$1, demoQuestion(c).$2]]),
    'status': status,
    'staff': cid(3),
    'created': now,
    'updated': now,
  });
}

void main() {
  setUp(() => contentStoreFor = (_) => _Store());
  tearDown(() => contentStoreFor = ContentStore.new);

  testWidgets('a student\'s questions are the pinned ones, in paper order, whatever the bank holds', (t) async {
    final s = await school();
    pin(s, 3, [2, 0]);
    await pumpPage(t, s, QuestionsPage(item: item, student: hexOf(cid(103))));
    await t.pumpAndSettle();
    expect(find.text('Student 4'), findsOneWidget);
    expect(find.textContaining('2 questions'), findsOneWidget);
    expect(find.byKey(const Key('question-1')), findsOneWidget);
    expect(find.byKey(const Key('question-2')), findsOneWidget);
    expect(find.byKey(const Key('question-3')), findsNothing);
    // question 1 is the demo's third question (the line y = 2x + 1), not the first
    final first = Question.of(demoVersion('questions', demoQuestion(2).$1)).stem;
    final firstShown = find.descendant(of: find.byKey(const Key('question-1')), matching: find.byType(RichText));
    expect(firstShown, findsWidgets);
    expect(first, contains('Plot'));
    expect(find.descendant(of: find.byKey(const Key('question-1')), matching: find.textContaining('Plot', findRichText: true)), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('the choice is kept the first time it is made, and shown again the same', (t) async {
    final s = await school();
    await pumpPage(t, s, QuestionsPage(item: item, student: hexOf(cid(101))));
    await t.pumpAndSettle();
    final list = s.db.select('SELECT list FROM picks WHERE item = ? AND student = ?', [cid(70), cid(101)]);
    expect(list, hasLength(1), reason: 'pinned when first shown');
    final first = jsonDecode(list.single['list'] as String) as List;
    expect(first, isNotEmpty);
    await t.pumpWidget(const SizedBox());
    await pumpPage(t, s, QuestionsPage(item: item, student: hexOf(cid(101))));
    await t.pumpAndSettle();
    expect(s.db.select('SELECT list FROM picks WHERE item = ? AND student = ?', [cid(70), cid(101)]).single['list'], jsonEncode(first));
  });

  testWidgets('without the content on the device it says so plainly, and keeps nothing', (t) async {
    contentStoreFor = (_) => _Store(missing: true);
    final s = await school();
    pin(s, 3, [1]);
    await pumpPage(t, s, QuestionsPage(item: item, student: hexOf(cid(103))));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('questionsMissing')), findsOneWidget);
    expect(find.textContaining('not on this device yet'), findsOneWidget);
    final other = await school();
    await pumpPage(t, other, QuestionsPage(item: item, student: hexOf(cid(104))));
    await t.pumpAndSettle();
    expect(other.db.select('SELECT 1 FROM picks'), isEmpty);
  });

  testWidgets('someone who does not teach the work cannot open its questions', (t) async {
    final s = await school(role: 'guardian');
    await pumpPage(t, s, QuestionsPage(item: item, student: hexOf(cid(100))));
    await t.pumpAndSettle();
    expect(find.textContaining('not work you can open'), findsOneWidget);
    expect(find.byKey(const Key('question-1')), findsNothing);
    expect(mayOpenPapers(s, item), isFalse);
  });

  testWidgets('the PDF asks for "Space for answers", on to begin with', (t) async {
    final s = await school();
    await pumpPage(t, s, Builder(builder: (c) => TextButton(onPressed: () => askSpace(c, title: 'PDF of the papers'), child: const Text('go'))));
    await t.tap(find.text('go'));
    await t.pumpAndSettle();
    final sw = t.widget<ExSwitchTile>(find.byKey(const Key('spaceForAnswers')));
    expect(sw.value, isTrue);
    expect(find.text('Space for answers'), findsOneWidget);
    await t.tap(find.byKey(const Key('spaceForAnswers')));
    await t.pumpAndSettle();
    expect(find.textContaining('exercise book'), findsOneWidget);
    expect(find.text('Make PDF'), findsOneWidget);
  });

  group('the work page, scanning', () {
    Future<void> open(WidgetTester t, SchoolCtx s, {Size size = const Size(390, 1400), Brightness dark = Brightness.light, String tab = 'students'}) async {
      await pumpPage(t, s, WorkPage(item: item, tab: tab), size: size, settle: false, around: (app) => MediaQuery(data: MediaQueryData(size: size, platformBrightness: dark), child: app));
      await t.pump(const Duration(milliseconds: 300));
    }

    testWidgets('every student has a Read button, and a paper that is not whole says what it lacks', (t) async {
      final s = await school();
      pin(s, 0, [0, 1, 2, 3]);
      // Student 1: page 2 of 3 not scanned. Student 2: all pages, but question 4 not on them. Student 3: whole.
      sheet(s, 0, 1, 3, 4, [0, 1]);
      sheet(s, 0, 3, 3, 4, [null, 3]);
      pin(s, 1, [0, 1, 2, 3]);
      sheet(s, 1, 1, 2, 4, [0, 1], status: 1);
      sheet(s, 1, 2, 4 - 0, 4, [2]);
      ins(s.db, 'sheets', {'id': cid(990), 'scan': cid(991), 'item': cid(70), 'student': cid(102), 'page': 1, 'pages': 1, 'questions': 2, 'cuts': jsonEncode([[demoQuestion(0).$1, demoQuestion(0).$2], [demoQuestion(1).$1, demoQuestion(1).$2]]), 'status': 2, 'staff': cid(3), 'created': 1, 'updated': 1});
      await open(t, s);
      expect(find.byTooltip('Read'), findsNWidgets(30), reason: 'one for every student of the class');
      expect(find.textContaining('Page 2 of 3 is missing'), findsOneWidget);
      expect(find.text('2 of 3'), findsOneWidget, reason: 'the scan mark says how many of the pages are here');
      expect(find.textContaining('Still missing'), findsOneWidget, reason: 'and who still lacks which page, at the top');
      expect(find.byTooltip('Scan'), findsOneWidget, reason: 'one scan icon at the top, none on the rows');
      final marks = [for (final e in find.byType(ScanMarkView).evaluate()) (e.widget as ScanMarkView).row.mark];
      expect(marks, hasLength(30));
      expect(marks.where((m) => m == ScanMark.none), hasLength(27), reason: 'grey: nothing scanned yet');
      expect(marks.where((m) => m == ScanMark.complete), hasLength(1), reason: 'green: all pages');
      expect(t.takeException(), isNull);
    });

    testWidgets('a question that is missing is named by its number', (t) async {
      final s = await school();
      pin(s, 0, [0, 1, 2, 3]);
      sheet(s, 0, 1, 2, 4, [0, 1]);
      sheet(s, 0, 2, 2, 4, [null, 2]);
      await open(t, s);
      expect(find.textContaining('Question 4 is missing'), findsOneWidget);
    });

    testWidgets('Mark says how many go on and how many wait', (t) async {
      final s = await school();
      sheet(s, 0, 1, 2, 2, [0]);
      sheet(s, 1, 1, 1, 1, [0]);
      await open(t, s, tab: 'scans');
      await t.tap(find.text('Mark').first);
      await t.pump(const Duration(milliseconds: 100));
      expect(find.textContaining('1 paper going to be marked'), findsOneWidget);
      expect(find.textContaining('1 paper is waiting for pages'), findsOneWidget);
      await t.pump(const Duration(seconds: 8));
    });

    testWidgets('wide and dark, nothing overflows', (t) async {
      final s = await school();
      sheet(s, 0, 1, 3, 4, [0, 1]);
      await open(t, s, size: const Size(1280, 800), dark: Brightness.dark);
      expect(find.textContaining('Pages 2 and 3 of 3 are missing'), findsWidgets);
      expect(t.takeException(), isNull);
    });
  });
}
