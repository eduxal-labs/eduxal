// Making work: what and who; the questions (marks, time, own gaps, and Same for everyone or Different for each student); title and due; then CHECK.
// Nothing is printed, saved or downloaded by itself.
import 'package:eduxal_school/content/print_papers.dart';
import 'package:eduxal_school/content/store.dart';
import 'package:eduxal_school/screens/classes_work.dart';
import 'package:eduxal_school/screens/classes_ui.dart' show OptionTile;
import 'package:eduxal_school/ui/scope.dart';
import 'package:eduxal_school/work/check_page.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'check_draft_test.dart' show Bank, bank;
import 'support/class_school.dart';
import 'support/harness.dart' show pumpPage;

const _grants = [('assessments', 'create'), ('assessments', 'list'), ('homeworks', 'set'), ('homeworks', 'list'), ('results', 'view'), ('results', 'accept'), ('results', 'repin'), ('results', 'list')];

Future<SchoolCtx> school({String role = 'teacher', List<(String, String)> grants = _grants}) async {
  final s = await classSchool(role: role, grants: grants, work: false, girls: 3, boys: 0, history: false);
  s.sync.onlineNow.value = false;
  return s;
}

Future<void> next(WidgetTester t) async {
  await t.tap(find.byType(InkResponse).last);
  await t.pumpAndSettle();
}

void main() {
  var saved = 0;
  setUp(() {
    contentStoreFor = (_) => Bank(bank);
    saved = 0;
    saveFile = (a, b, c) async {
      saved++;
      return true;
    };
  });
  tearDown(() {
    contentStoreFor = ContentStore.new;
    saveFile = (a, b, c) async => false;
  });

  testWidgets('an assessment starts as the same for everyone, and own gaps are only for different papers', (t) async {
    final s = await school();
    await pumpPage(t, s, const NewWorkPage(homework: false, step: 2), size: const Size(390, 1600));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('questionsFor')), findsOneWidget);
    expect(t.widget<OptionTile>(find.byKey(const Key('sameFor'))).on, isTrue, reason: 'same is the default for an assessment');
    expect(find.byKey(const Key('ownGaps')), findsNothing);
    await t.tap(find.text('Different for each student'));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('ownGaps')), findsOneWidget);
    expect(find.text('Total marks'), findsOneWidget);
    expect(find.text('Duration'), findsOneWidget);
    expect(saved, 0);
  });

  testWidgets('homework starts as different for each student', (t) async {
    final s = await school();
    await pumpPage(t, s, const NewWorkPage(homework: true, step: 2), size: const Size(390, 1600));
    await t.pumpAndSettle();
    expect(t.widget<OptionTile>(find.byKey(const Key('differentFor'))).on, isTrue);
    expect(find.byKey(const Key('ownGaps')), findsOneWidget);
  });

  testWidgets('step 3 ends with Check, which makes the work a draft and opens CHECK; nothing is saved or printed', (t) async {
    final s = await school();
    await pumpPage(t, s, const NewWorkPage(homework: false, step: 3), size: const Size(390, 1600));
    await t.pumpAndSettle();
    expect(find.text('Check the questions'), findsOneWidget);
    expect(find.text('Create and print'), findsNothing);
    await t.tap(find.text('Check the questions'));
    await t.pumpAndSettle();
    final row = s.db.first('SELECT title, shared, accepted, list FROM assessments')!;
    expect(row['shared'], 1);
    expect(row['accepted'], isNull, reason: 'a draft until the questions are accepted');
    expect(row['list'], isNotNull, reason: 'the questions are chosen and kept');
    expect(find.byType(CheckPage), findsOneWidget);
    expect(find.text('Accept'), findsOneWidget);
    expect(saved, 0, reason: 'nothing is saved or downloaded by itself');
    await t.pump(const Duration(seconds: 8));
  });

  testWidgets('a head of department with the school\'s permission is offered the class to make work for', (t) async {
    final s = await school(role: 'head');
    await pumpPage(t, s, const NewWorkPage(homework: false), size: const Size(390, 1600));
    await t.pumpAndSettle();
    expect(find.textContaining('7 Blue'), findsWidgets, reason: 'not only what they teach');
    expect(find.textContaining('do not teach a class'), findsNothing);
  });

  testWidgets('someone who may not set work is told so, not offered a class', (t) async {
    final s = await school(role: 'head', grants: const [('assessments', 'list')]);
    await pumpPage(t, s, const NewWorkPage(homework: false), size: const Size(390, 1600));
    await t.pumpAndSettle();
    expect(find.textContaining('7 Blue'), findsNothing);
  });
}
