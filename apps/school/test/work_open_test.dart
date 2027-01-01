// One rule for listing, making and opening work: whoever the school lets see or make it (the allocation's teacher, a head of department, the
// principal, the owner ...) opens it from every place it is listed, and what they may do there follows their permissions, action by action.
// Never the words "not one you teach" for work a person just made.
import 'package:eduxal_school/data/access.dart' show Scope;
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/screens/classes_comments.dart' show ScoresPage;
import 'package:eduxal_school/screens/classes_data.dart';
import 'package:eduxal_school/screens/grades.dart' show SubjectPage;
import 'package:eduxal_school/ui/scope.dart';
import 'package:eduxal_school/ui/search.dart' show search;
import 'package:eduxal_school/work/work_page.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/page_name.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'support/class_school.dart';
import 'support/harness.dart' show pumpPage;

final item = hexOf(cid(70));
const _read = [('assessments', 'list'), ('assessments', 'view'), ('homeworks', 'list'), ('homeworks', 'view'), ('results', 'view')];
const _all = [..._read, ('results', 'scan'), ('results', 'score'), ('results', 'release'), ('results', 'accept'), ('results', 'absent'), ('results', 'pin'), ('results', 'repin'), ('assessments', 'edit'), ('assessments', 'delete'), ('assessments', 'create'), ('answers', 'mark')];

Future<SchoolCtx> school(String role, {List<(String, String)> grants = const [], bool draft = false}) async {
  final s = await classSchool(role: role, grants: grants, work: false);
  final now = DateTime.now().millisecondsSinceEpoch;
  ins(s.db, 'assessments', {'id': cid(70), 'allocation': cid(40), 'item': cid(31), 'kind': 0, 'title': 'Fractions quiz', 'marks': 8, 'due': now + day, 'created': now, 'updated': now, if (draft) 'shared': 0});
  return s;
}

Future<void> open(WidgetTester t, SchoolCtx s, {Size size = const Size(390, 900)}) async {
  await pumpPage(t, s, WorkPage(item: item), size: size);
}

void main() {
  group('who opens the work, and what they may do there', () {
    testWidgets('the owner opens it, and has every icon', (t) async {
      final s = await school('owner');
      expect(workById(s.db, s.access, item), isNotNull);
      await open(t, s);
      expect(find.text('Fractions quiz'), findsWidgets);
      expect(find.textContaining('not one you teach'), findsNothing);
      for (final tip in ['Scan', 'Papers', 'Questions', 'More']) {
        expect(find.descendant(of: find.byKey(const Key('workTools')), matching: find.byTooltip(tip)), findsOneWidget, reason: tip);
      }
      expect(t.takeException(), isNull);
    });

    testWidgets('a head of department, with the school\'s permission, opens it and may scan and score', (t) async {
      final s = await school('head', grants: _all);
      expect(workById(s.db, s.access, item), isNotNull, reason: 'listed and openable by permission, not by teaching it');
      await open(t, s);
      expect(find.text('Fractions quiz'), findsWidgets);
      expect(find.byTooltip('Scan'), findsOneWidget);
      expect(find.textContaining('not one you teach'), findsNothing);
      expect(find.textContaining('not on this device, or you may not'), findsNothing);
    });

    testWidgets('the teacher of the class does everything their permissions say', (t) async {
      final s = await school('teacher', grants: _all);
      await open(t, s);
      expect(find.byTooltip('Scan'), findsOneWidget);
      expect(find.descendant(of: find.byKey(const Key('workTools')), matching: find.byTooltip('Papers')), findsOneWidget);
      expect(find.descendant(of: find.byKey(const Key('workTools')), matching: find.byTooltip('More')), findsOneWidget);
    });

    testWidgets('a teacher of another class may read it, and has no Scan, no Release, no menu they may not use', (t) async {
      final s = await school('head', grants: _read);
      expect(workById(s.db, s.access, item), isNotNull);
      await open(t, s);
      expect(find.text('Fractions quiz'), findsWidgets);
      expect(find.byTooltip('Scan'), findsNothing, reason: 'no results.scan: never shown a button they may not use');
      expect(find.byTooltip('Release'), findsNothing);
      expect(find.descendant(of: find.byKey(const Key('workTools')), matching: find.byTooltip('More')), findsNothing);
      expect(WorkRights(s.access, workById(s.db, s.access, item)!).any, isFalse);
    });

    testWidgets('the class teacher, who also teaches it, opens it', (t) async {
      final s = await school('classTeacher', grants: _all);
      await open(t, s);
      expect(find.text('Fractions quiz'), findsWidgets);
      expect(find.byTooltip('Scan'), findsOneWidget);
    });

    testWidgets('a guardian cannot open it, and is told so plainly', (t) async {
      final s = await school('guardian');
      expect(workById(s.db, s.access, item), isNull);
      await open(t, s);
      expect(find.textContaining('you may not open it'), findsOneWidget);
      expect(find.byTooltip('Scan'), findsNothing);
    });

    testWidgets('a guardian with the lines the school gives guardians does not find it by search, nor open it: it has the questions and answers', (t) async {
      final s = await school('guardian', grants: _read);
      expect(s.access.can('assessments', 'list', [(scope: Scope.stream, object: stream)]), isTrue, reason: 'their own pages list their child\'s work');
      expect(workById(s.db, s.access, item), isNull);
      expect([for (final h in search(s, 'Fractions quiz')) h.title], isEmpty);
      final teacher = await school('teacher', grants: _all);
      expect([for (final h in search(teacher, 'Fractions quiz')) h.title], ['Fractions quiz'], reason: 'the teacher finds it');
      await open(t, s);
      expect(find.textContaining('you may not open it'), findsOneWidget);
      expect(find.byTooltip('Papers'), findsNothing);
    });

    testWidgets('someone who just made work for a class they may set work for (not teaching it) opens it', (t) async {
      final s = await school('head', grants: [('assessments', 'create'), ('assessments', 'list')]);
      expect(makeable(s.db, s.access), isNotEmpty, reason: 'the class and subject are offered for making');
      expect(workById(s.db, s.access, item), isNotNull, reason: 'and what they made opens');
    });
  });

  group('one rule for listing', () {
    testWidgets('the list of a class holds the work of its subjects for those the school lets see it, and not for those it does not', (t) async {
      final head = await school('head', grants: _read);
      expect(works(head.db, head.access, stream: stream).map((w) => w.id), [item]);
      expect(works(head.db, head.access).map((w) => w.id), isEmpty, reason: 'their own classes are none');
      expect(works(head.db, head.access, everywhere: true).map((w) => w.id), [item]);
      final guardian = await school('guardian');
      expect(works(guardian.db, guardian.access, everywhere: true), isEmpty);
    });

    testWidgets('work that is a draft is a draft, and work from before drafts is not', (t) async {
      final s = await school('teacher', grants: _all);
      ins(s.db, 'assessments', {'id': cid(71), 'allocation': cid(40), 'item': cid(31), 'kind': 0, 'title': 'Newer draft', 'marks': 8, 'created': 5, 'updated': 5, 'shared': 1});
      ins(s.db, 'assessments', {'id': cid(72), 'allocation': cid(40), 'item': cid(31), 'kind': 0, 'title': 'Accepted', 'marks': 8, 'created': 5, 'updated': 5, 'shared': 1, 'accepted': 9});
      final byId = {for (final w in works(s.db, s.access)) w.id: w};
      expect(byId[item]!.draft, isFalse, reason: 'no mode, no accepted time: made before drafts, so accepted and different');
      expect(byId[hexOf(cid(71))]!.draft, isTrue);
      expect(byId[hexOf(cid(72))]!.draft, isFalse);
      expect(byId[hexOf(cid(71))]!.shared, isTrue);
    });
  });

  group('from every place it is listed', () {
    testWidgets('the subject page of Academics opens it for someone who does not teach it', (t) async {
      final s = await school('head', grants: [..._all, ('allocations', 'teacher'), ('allocations', 'remove')]);
      await pumpPage(t, s, SubjectPage(allocation: hexOf(cid(40))), size: const Size(1280, 900));
      await t.pumpAndSettle();
      await t.tap(find.text('Assessments · 1'));
      await t.pumpAndSettle();
      await t.tap(find.text('Fractions quiz').first);
      await t.pumpAndSettle();
      expect(find.byKey(const Key('workHead')), findsOneWidget, reason: 'the work page, not a message that it is not theirs');
      expect(find.textContaining('not one you teach'), findsNothing);
    });

    testWidgets('scores by hand are an entry of the menu, and still open for whoever may score', (t) async {
      final s = await school('teacher', grants: _all);
      await pumpPage(t, s, ScoresPage(item: item));
      await t.pumpAndSettle();
      expect(pageNamed('Enter scores by hand'), findsWidgets);
      expect(find.textContaining('not one you teach'), findsNothing);
      final h = await school('head', grants: _all);
      await pumpPage(t, h, ScoresPage(item: item));
      await t.pumpAndSettle();
      expect(find.textContaining('not one you teach'), findsNothing, reason: 'whoever may score it opens it');
      expect(find.text('Student 1'), findsOneWidget);
    });
  });
}
