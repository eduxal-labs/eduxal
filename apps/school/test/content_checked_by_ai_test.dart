// "Checked by AI": the topic list may say `checked_by: 'ai'` on a lesson or question. The parser is tolerant, lists kept on the
// device before the field existed give no label, teachers and staff see a small plain label wherever lessons and questions are
// listed or opened, students and guardians never do, and "Not reviewed" for a Test school is unchanged.
import 'dart:convert';
import 'dart:io';

import 'package:eduxal_core/eduxal_core.dart' show TokenStore;
import 'package:eduxal_school/content/checked_by_ai.dart';
import 'package:eduxal_school/content/pages.dart';
import 'package:eduxal_school/content/question_list.dart';
import 'package:eduxal_school/content/store.dart';
import 'package:eduxal_school/content/unreviewed.dart';
import 'package:eduxal_school/session.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show SizedBox;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'content_support.dart';

Future<void> topicPage(WidgetTester t, dynamic s, {String tab = 'lessons', Size size = phone, String? shot}) => show(
  t,
  s,
  TopicPage(topic: hex(topicId), name: 'Fractions', tab: tab),
  size: size,
  shot: shot,
);

/// The list as a school gives it, with the AI-checked lesson B and question 41.
void fillAi({bool test = false}) {
  fillTopic(test: test);
  final c = FakeStore.topics[hex(topicId)]!;
  FakeStore.topics[hex(topicId)] = TopicContent(
    [for (final l in c.lessons) Published(id: l.id, version: l.version, name: l.name, position: l.position, unreviewed: l.unreviewed, checkedByAi: l.id == hex(lessonB))],
    [
      for (final q in c.questions)
        Published(id: q.id, version: q.version, lesson: q.lesson, kind: q.kind, marks: q.marks, difficulty: q.difficulty, unreviewed: q.unreviewed, checkedByAi: q.id == hex(41)),
    ],
    test: test,
  );
  FakeStore.aiChecked.add('${hex(lessonB)}/${hex(versionB)}');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);

  group('the tolerant parser', () {
    Map<String, dynamic> list(Object? lessonField, Object? questionField, {bool field = true}) => {
      'lessons': [
        {
          'id': 'l1',
          'name': 'Adding',
          'position': 1,
          'version': 'v1',
          if (field) 'checked_by': lessonField,
          'something_new': {'a': 1},
        },
      ],
      'questions': [
        {
          'id': 'q1',
          'lesson': 'l1',
          'version': 'v1',
          'kind': 2,
          'marks': 3,
          'difficulty': 1,
          if (field) 'checked_by': questionField,
          'another_new_field': [1, 2],
        },
      ],
    };

    test("'ai' on a lesson and a question is read; other fields are ignored", () {
      final c = TopicContent.of(list('ai', 'ai'));
      expect(c.lessons.single.checkedByAi, isTrue);
      expect(c.questions.single.checkedByAi, isTrue);
      expect(c.lessons.single.name, 'Adding');
      expect(c.questions.single.marks, 3);
    });

    test('a lesson and a question are read apart', () {
      final c = TopicContent.of(list('ai', null));
      expect(c.lessons.single.checkedByAi, isTrue);
      expect(c.questions.single.checkedByAi, isFalse);
    });

    test('missing, null, another word, another type: no label, and nothing throws', () {
      for (final v in [
        null,
        '',
        'human',
        'people',
        1,
        true,
        0,
        ['ai'],
        {'ai': true},
      ]) {
        final c = TopicContent.of(list(v, v));
        expect(c.lessons.single.checkedByAi, isFalse, reason: '$v');
        expect(c.questions.single.checkedByAi, isFalse, reason: '$v');
      }
      final old = TopicContent.of(list(null, null, field: false));
      expect(old.lessons.single.checkedByAi, isFalse);
      expect(old.questions.single.checkedByAi, isFalse);
      expect(TopicContent.of(const {}).lessons, isEmpty);
    });

    test('the word is not case sensitive', () => expect(TopicContent.of(list('AI', 'Ai')).lessons.single.checkedByAi, isTrue));

    test('a lesson with no version is still dropped, whatever it says', () {
      final c = TopicContent.of({
        'lessons': [
          {'id': 'l9', 'name': 'Gone', 'position': 1, 'version': null, 'checked_by': 'ai'},
        ],
      });
      expect(c.lessons, isEmpty);
    });

    test('unreviewed is read as before next to it', () {
      final c = TopicContent.of({
        'lessons': [
          {'id': 'l1', 'name': 'A', 'position': 1, 'version': 'v', 'unreviewed': true, 'checked_by': 'ai'},
        ],
      });
      expect(c.lessons.single.unreviewed, isTrue);
      expect(c.lessons.single.checkedByAi, isTrue);
    });
  });

  group('lists kept on the device', () {
    setUpAll(() async {
      final dir = Directory.systemTemp.createTempSync('aichk');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), (call) async => dir.path);
      SharedPreferences.setMockInitialValues({});
      session = await Session.open(await TokenStore.open('aichk'));
    });

    File topicFile(String school, String name) => File('${session.dir}/content/$school/topic-$name.json')..createSync(recursive: true);

    test('an old cached list (no field) gives no label; a new one gives the label for that version only', () async {
      topicFile('sOld', 't1').writeAsStringSync(
        jsonEncode({
          'lessons': [
            {'id': 'l1', 'name': 'Adding', 'position': 1, 'version': 'v1'},
          ],
          'questions': [
            {'id': 'q1', 'lesson': 'l1', 'version': 'v1'},
          ],
        }),
      );
      topicFile('sNew', 't1').writeAsStringSync(
        jsonEncode({
          'lessons': [
            {'id': 'l1', 'name': 'Adding', 'position': 1, 'version': 'v2', 'checked_by': 'ai'},
          ],
          'questions': [
            {'id': 'q1', 'lesson': 'l1', 'version': 'v2', 'checked_by': 'ai'},
            {'id': 'q2', 'lesson': 'l1', 'version': 'v1'},
          ],
        }),
      );
      topicFile('sBroken', 't1').writeAsStringSync('{not json');
      final old = ContentStore('sOld'), fresh = ContentStore('sNew');
      expect(await old.isCheckedByAi('l1', 'v1'), isFalse);
      expect(await old.isCheckedByAi('q1', 'v1'), isFalse);
      expect(await fresh.isCheckedByAi('l1', 'v2'), isTrue);
      expect(await fresh.isCheckedByAi('l1', 'v1'), isFalse, reason: 'an earlier version of the lesson was not checked by the AI');
      expect(await fresh.isCheckedByAi('q1', 'v2'), isTrue);
      expect(await fresh.isCheckedByAi('q2', 'v1'), isFalse);
      expect(await ContentStore('sBroken').isCheckedByAi('l1', 'v1'), isFalse, reason: 'an unreadable file is skipped');
      expect(await ContentStore('sNone').isCheckedByAi('l1', 'v1'), isFalse, reason: 'nothing kept yet');
      // and a stored list is still read back whole, with and without the field
      final j = jsonDecode(topicFile('sNew', 't1').readAsStringSync()) as Map<String, dynamic>;
      expect(TopicContent.of(j).lessons.single.checkedByAi, isTrue);
      expect(TopicContent.of(jsonDecode(topicFile('sOld', 't1').readAsStringSync()) as Map<String, dynamic>).lessons.single.checkedByAi, isFalse);
    });

    test('the offline copy of a topic keeps what the list said', () async {
      topicFile('sOff', 'tt').writeAsStringSync(
        jsonEncode({
          'lessons': [
            {'id': 'l1', 'name': 'Adding', 'position': 1, 'version': 'v2', 'checked_by': 'ai'},
          ],
          'questions': <Object>[],
        }),
      );
      final c = await ContentStore('sOff').topic('tt'); // no network here: the copy on the device is used
      expect(c.lessons.single.checkedByAi, isTrue);
    }, timeout: const Timeout(Duration(seconds: 60)));
  });

  group('what people see', () {
    testWidgets('a teacher sees the label on the lesson and the question; the Test label is unchanged', (t) async {
      final s = await contentSchool(can: teacherCan);
      fillAi();
      await topicPage(t, s, shot: 'ai-topic-lessons-phone');
      expect(find.text(checkedByAiLabel), findsOneWidget, reason: 'only lesson B');
      expect(find.text(unreviewedLabel), findsNothing, reason: 'an ordinary school');
      await t.tap(find.text('Questions'));
      await t.pumpAndSettle();
      expect(find.descendant(of: find.byType(QuestionCard), matching: find.text(checkedByAiLabel)), findsOneWidget);
      expect(find.byType(QuestionCard), findsNWidgets(2));
    });

    testWidgets('a Test school shows both labels apart: Not reviewed where it applies, Checked by AI where it applies', (t) async {
      final s = await contentSchool(test: true, can: teacherCan);
      fillAi(test: true);
      await topicPage(t, s);
      expect(find.text('$unreviewedLabel · $checkedByAiLabel'), findsOneWidget, reason: 'lesson B is both in this fixture');
      await t.tap(find.text('Questions'));
      await t.pumpAndSettle();
      expect(find.text(unreviewedLabel), findsOneWidget);
      expect(find.text(checkedByAiLabel), findsOneWidget);
    });

    testWidgets('opening the lesson shows the label above it, for that version', (t) async {
      final s = await contentSchool(can: teacherCan);
      fillAi();
      await show(
        t,
        s,
        LessonPage(id: hex(lessonB), version: hex(versionB), name: 'Subtracting fractions'),
        shot: 'ai-lesson-phone',
      );
      expect(find.text(checkedByAiLabel), findsOneWidget);
      await t.pumpWidget(const SizedBox());
      await show(t, s, LessonPage(id: hex(lessonA), version: hex(versionA), name: 'Adding fractions'));
      expect(find.text(checkedByAiLabel), findsOneWidget, reason: 'the lesson itself was not; question 41 under it was');
      expect(find.descendant(of: find.byType(QuestionCard), matching: find.text(checkedByAiLabel)), findsOneWidget);
    });

    testWidgets('a student or guardian sees no label anywhere', (t) async {
      final s = await contentSchool();
      fillAi();
      await topicPage(t, s);
      expect(find.text(checkedByAiLabel), findsNothing);
      await t.tap(find.text('Questions'));
      await t.pumpAndSettle();
      expect(find.text(checkedByAiLabel), findsNothing);
      await show(t, s, LessonPage(id: hex(lessonB), version: hex(versionB), name: 'Subtracting fractions'));
      expect(find.text(checkedByAiLabel), findsNothing);
    });

    testWidgets('an older list with no field shows no label to a teacher', (t) async {
      final s = await contentSchool(can: teacherCan);
      fillTopic();
      await topicPage(t, s);
      expect(find.text(checkedByAiLabel), findsNothing);
      await t.tap(find.text('Questions'));
      await t.pumpAndSettle();
      expect(find.text(checkedByAiLabel), findsNothing);
    });

    testWidgets('wide screen', (t) async {
      final s = await contentSchool(can: teacherCan);
      fillAi();
      await topicPage(t, s, size: desk, shot: 'ai-topic-lessons-wide');
      expect(find.text(checkedByAiLabel), findsOneWidget);
      await t.tap(find.text('Questions'));
      await t.pumpAndSettle();
      await topicPage(t, s, tab: 'questions', size: desk, shot: 'ai-topic-questions-wide');
      expect(find.text(checkedByAiLabel), findsOneWidget);
      await show(
        t,
        s,
        LessonPage(id: hex(lessonB), version: hex(versionB), name: 'Subtracting fractions'),
        size: desk,
        shot: 'ai-lesson-wide',
      );
      await topicPage(t, s, tab: 'questions', shot: 'ai-topic-questions-phone');
    });
  });
}
