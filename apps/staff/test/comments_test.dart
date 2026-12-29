// Comments from schools in the Console: grouped per lesson or question with the number of schools, filters sent to
// System, the Test-school mark, the comments of a group, Answer / Accept / Decline / Fixed for one or all, and the
// review feedback that carries the accepted comments labelled as written outside Eduxal.
import 'package:eduxal_core/eduxal_core.dart' hide Icons;
import 'package:eduxal_staff/pages/comments.dart';
import 'package:eduxal_staff/pages/schools_kit.dart' show FilterButton, SelectFilter;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'stand_in.dart';

Map<String, Object?> comment(String id, int state, {String school = 'Hillcrest', bool test = false, String text = 'The answer is wrong', String? reply, String reason = 'wrong answer'}) => {
  'id': id,
  'school': 's-$school',
  'school_name': school,
  'test': test,
  'kind': 'question',
  'object': 'q1',
  'version': 'v1',
  'part': 'a',
  'reason': reason,
  'text': text,
  'sender': 'Teacher Joy',
  'state': const ['sent', 'seen', 'accepted', 'fixed', 'declined'][state],
  'state_n': state,
  'reply': reply,
  'replied_at': reply == null ? null : 1797638400000,
  'created': 1797638400000,
  'updated': 1797638400000,
};

void main() {
  final s = StandIn();
  late List<Map<String, Object?>> groups;

  setUpAll(s.start);
  setUp(() {
    s.log.clear();
    s.bodies.clear();
    s.can({
      'comments': ['view', 'answer', 'decide'],
    });
    groups = [
      {
        'kind': 'question',
        'id': 'q1',
        'lesson': 'l1',
        'name': 'Adding fractions',
        'path': 'Kenya CBC › Grade 7 › Mathematics › Fractions',
        'curriculum': 'c1',
        'subject': 'sub1',
        'stem': 'What is 1/2 + 1/4?',
        'count': 3,
        'schools': 2,
        'test': 1,
        'states': {'sent': 1, 'seen': 0, 'accepted': 1, 'fixed': 0, 'declined': 1},
        'latest': 1797638400000,
        'comments': [
          comment('c1', 0),
          comment('c2', 2, school: 'Lakeview', test: true, text: 'Typo in part a', reason: 'typing mistake'),
          comment('c3', 4, text: 'Too hard', reason: 'wrong level', reply: 'It matches the grade'),
        ],
      },
      {
        'kind': 'lesson',
        'id': 'l2',
        'lesson': 'l2',
        'name': 'Subtracting',
        'path': 'Kenya CBC › Grade 6 › English › Reading',
        'curriculum': 'c1',
        'subject': 'sub2',
        'stem': null,
        'count': 1,
        'schools': 1,
        'test': 0,
        'states': {'sent': 1, 'seen': 0, 'accepted': 0, 'fixed': 0, 'declined': 0},
        'latest': 1797638400000,
        'comments': [comment('c4', 0, text: 'Unclear picture').map((k, v) => MapEntry(k, k == 'kind' ? 'lesson' : v))],
      },
    ];
    s.handler = (m, u, b) {
      if (u.path == '/system/comments' && m == 'GET') {
        final st = u.queryParameters['state'];
        return {
          'items': [
            for (final g in groups)
              if (st == null || ((g['states'] as Map).entries.elementAt(int.parse(st)).value as int) > 0) g,
          ],
        };
      }
      if (u.path == '/system/comments/decide') return {'changed': ((b as Map)['ids'] as List).length};
      if (u.path == '/system/reviews/feedback') {
        return {
          'items': [
            {
              'kind': 'questions',
              'id': 'q1',
              'lesson': 'l1',
              'name': 'Adding fractions',
              'stem': 'What is 1/2 + 1/4?',
              'path': 'Kenya CBC › Grade 7 › Mathematics › Fractions',
              'curriculum': 'c1',
              'version': 'v1',
              'source': 'ai',
              'reviews': [
                {'staff': 'x', 'staff_name': 'Reviewer Ann', 'verdict': 1, 'comment': 'Check the marks', 'created': 1797638400000},
              ],
              'hold': null,
              'held': false,
              'school_comments': [
                {'id': 'c2', 'version': 'v1', 'part': 'a', 'reason': 'typing mistake', 'text': 'Typo in part a', 'test': true, 'origin': 'school'},
              ],
            },
          ],
        };
      }
      return null;
    };
  });

  Future<void> tab(WidgetTester t, {Size size = const Size(1100, 1400)}) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(const MaterialApp(home: Scaffold(body: CommentsTab())));
    await t.pumpAndSettle();
  }

  Future<void> expand(WidgetTester t, String id) async {
    await t.tap(find.byKey(Key('group:$id')));
    await t.pumpAndSettle();
  }

  Finder button(String key) => find.byKey(Key(key));
  Future<void> tapKey(WidgetTester t, String key) async {
    await t.ensureVisible(button(key));
    await t.tap(button(key));
    await t.pumpAndSettle();
  }

  testWidgets('one row per lesson or question, with comments, schools and the Test mark', (t) async {
    await tab(t);
    expect(s.log.first, contains('group=1'));
    expect(find.text('Question in Adding fractions'), findsOneWidget);
    expect(find.text('Subtracting'), findsOneWidget);
    expect(find.text('What is 1/2 + 1/4?'), findsOneWidget);
    expect(find.text('3 comments'), findsOneWidget);
    expect(find.text('2 schools'), findsOneWidget);
    expect(find.text('1 comment'), findsOneWidget);
    expect(find.text('1 school'), findsOneWidget);
    expect(find.text('1 Test school'), findsOneWidget);
    expect(find.text('Typo in part a'), findsNothing, reason: 'comments show when a row is opened');
  });

  testWidgets('opening a row shows each comment: reason, part, text, school, sender, state, reply and Test mark', (t) async {
    await tab(t);
    await expand(t, 'q1');
    expect(find.text('The answer is wrong'), findsOneWidget);
    expect(find.text('Typo in part a'), findsOneWidget);
    expect(find.text('Wrong answer'), findsOneWidget);
    expect(find.text('Typing mistake'), findsOneWidget);
    expect(find.text('Part a'), findsNWidgets(3));
    expect(find.textContaining('Hillcrest · Teacher Joy'), findsNWidgets(2));
    expect(find.textContaining('Lakeview · Teacher Joy'), findsOneWidget);
    expect(find.text('It matches the grade'), findsOneWidget);
    expect(find.byType(TestBadge), findsOneWidget);
    expect(find.text('Declined'), findsWidgets);
    // the other group stays closed
    expect(find.text('Unclear picture'), findsNothing);
  });

  testWidgets('filters are sent to System: curriculum, subject, state and Test', (t) async {
    await tab(t);
    final filters = t.widget<FilterButton>(find.byType(FilterButton)).filters;
    SelectFilter f(String label) => filters.singleWhere((x) => x.label == label);
    expect(filters.map((x) => x.label), ['Curriculum', 'Subject', 'State', 'Test', 'Content']);
    expect(f('Curriculum').options.map((o) => o.$2), ['All curriculums', 'Kenya CBC']);
    expect(f('Subject').options.map((o) => o.$2), ['All subjects', 'Mathematics', 'English']);
    expect(f('State').options.map((o) => o.$2), ['Any state', 'Sent', 'Seen', 'Accepted', 'Fixed', 'Declined']);
    expect(f('Test').options.map((o) => o.$2), ['All schools', 'Test only', 'Not Test']);
    f('Curriculum').onChanged('c1');
    await t.pumpAndSettle();
    expect(s.log.last, contains('curriculum=c1'));
    f('Subject').onChanged('sub2');
    await t.pumpAndSettle();
    expect(s.log.last, allOf(contains('curriculum=c1'), contains('subject=sub2')));
    t.widget<FilterButton>(find.byType(FilterButton)).filters.singleWhere((x) => x.label == 'State').onChanged('2');
    await t.pumpAndSettle();
    expect(s.log.last, contains('state=2'));
    expect(find.text('Subtracting'), findsNothing, reason: 'only groups with an accepted comment');
    t.widget<FilterButton>(find.byType(FilterButton)).filters.singleWhere((x) => x.label == 'Test').onChanged('1');
    await t.pumpAndSettle();
    expect(s.log.last, contains('test=1'));
    expect(find.text('Question in Adding fractions'), findsOneWidget);
  });

  testWidgets('Accept sends the state for that comment only', (t) async {
    await tab(t);
    await expand(t, 'q1');
    await tapKey(t, 'accept:c1');
    expect(s.bodies['POST /system/comments/decide'], {'ids': ['c1'], 'state': 2});
  });

  testWidgets('Fixed shows only on an accepted comment and marks it fixed', (t) async {
    await tab(t);
    await expand(t, 'q1');
    expect(button('fixed:c1'), findsNothing);
    expect(button('fixed:c3'), findsNothing);
    expect(button('accept:c2'), findsNothing, reason: 'already accepted');
    await tapKey(t, 'fixed:c2');
    expect(s.bodies['POST /system/comments/decide'], {'ids': ['c2'], 'state': 3});
  });

  testWidgets('Answer needs a reply and sends it without changing the state', (t) async {
    await tab(t);
    await expand(t, 'q1');
    await tapKey(t, 'answer:c1');
    await t.tap(find.widgetWithText(FilledButton, 'Answer'));
    await t.pumpAndSettle();
    expect(s.log.where((l) => l.startsWith('POST')), isEmpty, reason: 'an empty reply is refused in the form');
    await t.enterText(find.byType(TextField).last, 'Thank you, we will look.');
    await t.tap(find.widgetWithText(FilledButton, 'Answer'));
    await t.pumpAndSettle();
    expect(s.bodies['POST /system/comments/decide'], {'ids': ['c1'], 'reply': 'Thank you, we will look.'});
  });

  testWidgets('Decline needs a reply and sends it with the state', (t) async {
    await tab(t);
    await expand(t, 'q1');
    await tapKey(t, 'decline:c1');
    expect(find.text('Say why. The teacher who sent it reads this.'), findsOneWidget);
    await t.tap(find.widgetWithText(FilledButton, 'Decline'));
    await t.pumpAndSettle();
    expect(s.log.where((l) => l.startsWith('POST')), isEmpty);
    await t.enterText(find.byType(TextField).last, 'The answer is right.');
    await t.tap(find.widgetWithText(FilledButton, 'Decline'));
    await t.pumpAndSettle();
    expect(s.bodies['POST /system/comments/decide'], {'ids': ['c1'], 'state': 4, 'reply': 'The answer is right.'});
  });

  testWidgets('a whole group: Accept takes the new ones, Fixed the accepted ones, Decline those still open', (t) async {
    await tab(t);
    await expand(t, 'q1');
    await tapKey(t, 'groupAccept');
    expect(s.bodies['POST /system/comments/decide'], {'ids': ['c1'], 'state': 2});
    await tapKey(t, 'groupFixed');
    expect(s.bodies['POST /system/comments/decide'], {'ids': ['c2'], 'state': 3});
    await tapKey(t, 'groupDecline');
    await t.enterText(find.byType(TextField).last, 'Not a mistake.');
    await t.tap(find.widgetWithText(FilledButton, 'Decline'));
    await t.pumpAndSettle();
    expect(s.bodies['POST /system/comments/decide'], {'ids': ['c1', 'c2'], 'state': 4, 'reply': 'Not a mistake.'});
  });

  testWidgets('a whole group: Answer sends one reply for every comment', (t) async {
    await tab(t);
    await expand(t, 'q1');
    await tapKey(t, 'groupAnswer');
    await t.enterText(find.byType(TextField).last, 'We are fixing it.');
    await t.tap(find.widgetWithText(FilledButton, 'Answer'));
    await t.pumpAndSettle();
    expect(s.bodies['POST /system/comments/decide'], {'ids': ['c1', 'c2', 'c3'], 'reply': 'We are fixing it.'});
  });

  testWidgets('people who may only view see the comments and no action', (t) async {
    s.can({
      'comments': ['view'],
    });
    await tab(t);
    await expand(t, 'q1');
    expect(find.text('The answer is wrong'), findsOneWidget);
    for (final k in ['answer:c1', 'accept:c1', 'decline:c1', 'fixed:c2', 'groupAnswer', 'groupAccept', 'groupDecline', 'groupFixed']) {
      expect(button(k), findsNothing, reason: k);
    }
  });

  testWidgets('a phone shows the rows and the comments without overflow', (t) async {
    await tab(t, size: const Size(390, 844));
    await expand(t, 'q1');
    expect(find.text('Typo in part a'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('review feedback: reviewer verdicts, and school comments labelled as written outside Eduxal', (t) async {
    t.view.physicalSize = const Size(1000, 1400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(const MaterialApp(home: Scaffold(body: FeedbackTab())));
    await t.pumpAndSettle();
    expect(find.text('Question in Adding fractions'), findsOneWidget);
    expect(find.text('Written by AI'), findsOneWidget);
    expect(find.text('Check the marks'), findsOneWidget);
    expect(find.byKey(const Key('outsideLabel')), findsOneWidget);
    expect(find.text('Written by people outside Eduxal'), findsOneWidget);
    expect(find.text('Typo in part a'), findsOneWidget);
    expect(find.text('1 comment from a school'), findsOneWidget);
    expect(find.byType(TestBadge), findsOneWidget);
  });
}
