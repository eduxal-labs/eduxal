// The editor of a question and the pages around it (history, the choice): what is saved, what is told while typing, that nothing is lost by leaving, and that
// each page fits the screens it is used on (phones of 320 and 390, wide 1024 and 1280, large text) with targets a thumb can hit.
import 'package:eduxal_school/content/corrections.dart';
import 'package:eduxal_school/content/store.dart';
import 'package:eduxal_school/work/question_editor.dart';
import 'package:eduxal_school/work/question_news.dart';
import 'package:eduxal_school/work/question_tools.dart';
import 'package:eduxal_school/work/widgets.dart' show IconBtn;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'support/harness.dart' show pumpPage;
import 'support/question_kit.dart';

const sizes = [('phone 320', Size(320, 700)), ('phone 390', Size(390, 844)), ('wide 1024', Size(1024, 800)), ('wide 1280', Size(1280, 800))];

Future<void> typeIn(WidgetTester t, Key key, String text) async {
  await t.ensureVisible(find.byKey(key));
  await t.enterText(find.byKey(key), text);
  await t.pump();
}

void main() {
  tearDown(() => contentStoreFor = ContentStore.new);

  testWidgets('the editor starts from the version it was opened on, tells what is wrong as you type, and saves a new version', (t) async {
    final s = await school();
    await pumpPage(t, s, QuestionEditor(question: q, lesson: lesson, version: v1), size: const Size(390, 2400));
    expect((t.widget(find.byKey(const Key('stem'))) as dynamic).controller.text, 'Add 1/2 and 1/4');
    expect(find.text('Total: 2 marks'), findsOneWidget);
    await t.tap(find.text('Save'));
    await t.pump();
    expect(sent(s, 'correct'), isEmpty, reason: 'nothing changed: nothing to save');
    // a fault is told at once and Save waits
    await typeIn(t, const Key('stem'), '   ');
    expect(find.byKey(const Key('problem')), findsWidgets);
    expect(find.textContaining('The question is empty'), findsOneWidget);
    await typeIn(t, const Key('stem'), 'Add 1/2 and 1/4, corrected');
    expect(find.byKey(const Key('problem')), findsNothing);
    // marks follow the marking points
    await t.tap(find.byTooltip('One mark more').first);
    await t.pump();
    expect(find.text('Total: 3 marks'), findsOneWidget);
    await typeIn(t, const Key('point-0-0'), 'common denominator is 4');
    await typeIn(t, const Key('accept-0-0'), '4\nfour');
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    expect(sent(s, 'correct'), hasLength(1));
    final fix = standOf(s.db, q);
    expect(fix.corrected, isTrue);
    final body = kept.versions['$q/${fix.version}']!;
    expect(body['stem'], 'Add 1/2 and 1/4, corrected');
    final part = (body['parts'] as List).single as Map;
    expect(part['marks'], 3);
    expect(((part['rubric'] as List).first as Map)['point'], 'common denominator is 4');
    expect(((part['rubric'] as List).first as Map)['accept'], ['4', 'four']);
    expect(kept.versions['$q/$v1']!['stem'], 'Add 1/2 and 1/4', reason: 'the old version is not touched');
    expect(historyOf(s.db, q).single.changes, containsAll(['wording', 'marks', 'rubric']));
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets('options: the right one is chosen, one is added and taken out, and a question needs two', (t) async {
    final s = await school();
    kept.versions['$q/$v1'] = body('Which is bigger?', options: ['1/2', '1/3'], answer: 0, points: [(1, 'chooses A')]);
    await pumpPage(t, s, QuestionEditor(question: q, lesson: lesson, version: v1), size: const Size(390, 2600));
    expect(find.byKey(const Key('option-0-1')), findsOneWidget);
    await t.tap(find.byTooltip('Make this the right answer').first);
    await t.pump();
    await t.tap(find.text('Add an option'));
    await t.pump();
    expect(find.byKey(const Key('option-0-2')), findsOneWidget);
    expect(find.byKey(const Key('problem')), findsWidgets, reason: 'the new option is empty');
    await typeIn(t, const Key('option-0-2'), '1/4');
    expect(find.byKey(const Key('problem')), findsNothing);
    await t.tap(find.byTooltip('Take out option C'));
    await t.pump();
    expect(find.byKey(const Key('option-0-2')), findsNothing);
    expect(find.byWidgetPredicate((w) => w is IconBtn && w.label == 'Take out option A' && w.onPressed == null), findsOneWidget, reason: 'two options are the least');
    await typeIn(t, const Key('stem'), 'Which is the bigger one?');
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    final saved = kept.versions['$q/${standOf(s.db, q).version}']!;
    final p = (saved['parts'] as List).single as Map;
    expect([p['options'], p['answer']], [['1/2', '1/3'], 1]);
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets('taking out an option keeps the same right answer; taking out the right one asks for another', (t) async {
    final s = await school();
    kept.versions['$q/$v1'] = body('Which is biggest?', options: ['1/3', '1/2', '3/4'], answer: 2, points: [(1, 'chooses 3/4')]);
    await pumpPage(t, s, QuestionEditor(question: q, lesson: lesson, version: v1), size: const Size(390, 2600));
    await t.tap(find.byTooltip('Take out option A'));
    await t.pump();
    expect(find.byKey(const Key('problem')), findsNothing);
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    final p = (kept.versions['$q/${standOf(s.db, q).version}']!['parts'] as List).single as Map;
    expect((p['options'] as List)[p['answer'] as int], '3/4');
    await t.pumpWidget(const SizedBox());
    await pumpPage(t, s, QuestionEditor(question: q, lesson: lesson, version: v1), size: const Size(390, 2600));
    await t.tap(find.byTooltip('Take out option C'));
    await t.pump();
    expect(find.textContaining('say which option is right'), findsOneWidget, reason: 'never another option by itself');
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets('leaving with changes asks first; Back keeps what was typed', (t) async {
    final s = await school();
    await pumpPage(t, s, QuestionEditor(question: q, lesson: lesson, version: v1), size: const Size(390, 2400));
    await typeIn(t, const Key('stem'), 'Something else');
    final state = t.state<NavigatorState>(find.byType(Navigator).first);
    state.maybePop();
    await t.pumpAndSettle();
    expect(find.text('Leave without saving?'), findsOneWidget);
    await t.tap(find.text('Stay'));
    await t.pumpAndSettle();
    expect((t.widget(find.byKey(const Key('stem'))) as dynamic).controller.text, 'Something else');
    expect(sent(s, 'correct'), isEmpty);
  });

  testWidgets('a question that is not on this device says so', (t) async {
    final s = await school();
    kept.versions.clear();
    await pumpPage(t, s, QuestionEditor(question: q, lesson: lesson, version: v1));
    expect(find.byKey(const Key('editorMissing')), findsOneWidget);
  });

  for (final (name, size) in sizes) {
    for (final text in [1.0, 2.0]) {
      testWidgets('the editor, the history and the choice fit $name at text $text, with targets of 44 px', (t) async {
        final s = await school();
        await correctQuestion(s, question: q, lesson: lesson, parent: v1, body: body('Add 1/2 and 1/4, corrected', points: [(3, 'common denominator'), (1, 'sum')]), base: v1);
        final fix = standOf(s.db, q).version!;
        for (final page in <Widget>[QuestionEditor(question: q, lesson: lesson, version: fix), QuestionHistoryPage(question: q, lesson: lesson, shown: fix), QuestionNewsPage(item: item)]) {
          await pumpPage(t, s, page, size: size, text: text);
          expect(t.takeException(), isNull, reason: '${page.runtimeType} at $name text $text');
          for (final b in find.byType(IconButton).evaluate().followedBy(find.byTooltip('Correct').evaluate())) {
            final box = b.renderObject as RenderBox;
            expect(box.size.shortestSide, greaterThanOrEqualTo(44));
          }
        }
        await t.pump(const Duration(seconds: 5));
      });
    }
  }
}
