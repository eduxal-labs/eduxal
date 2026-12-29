// AI decides in the Console: the third choice and the hourly limit, the labels and filters on lessons and questions,
// the reason and checks of an AI decision, the list "Published by AI" with Undo (one, a chosen set, everything since)
// and schools' reports on AI-checked content. Pictures (phone and wide) only when SHOTS names a folder.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:eduxal_core/eduxal_core.dart' hide Icons;
import 'package:eduxal_staff/pages/ai_content.dart';
import 'package:eduxal_staff/pages/ai_published.dart';
import 'package:eduxal_staff/pages/comments.dart';
import 'package:eduxal_staff/pages/content_widgets.dart' show VersionList;
import 'package:eduxal_staff/pages/lesson_questions.dart';
import 'package:eduxal_staff/pages/schools_kit.dart' show FilterButton, SelectFilter;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'stand_in.dart';

Map<String, Object?> pub(String type, String id, {String mode = 'ai', bool live = true, Map<String, Object?>? undone, String name = 'Adding fractions', String stem = ''}) => {
  'type': type,
  'id': id,
  'version': 'v2',
  'previous': 'v1',
  'lesson': 'l1',
  'name': name,
  'path': 'Kenya CBC › Grade 7 › Mathematics › Fractions',
  'stem': stem,
  'by': {'id': 'p1', 'name': 'Wanjiru Head'},
  'at': 1797638400000,
  'mode': mode,
  'via': 'save',
  'reason': 'It follows the syllabus and every sum is right.',
  'checks': '{"claimed":["Sums worked again"],"verified":["Length is within the limit"]}',
  'live': live,
  'undone': undone,
};

void main() {
  final s = StandIn();
  var mode = 'ai';
  var limit = 60;
  late List<Map<String, Object?>> published;

  setUpAll(s.start);
  setUp(() {
    s.log.clear();
    s.bodies.clear();
    mode = 'ai';
    limit = 60;
    published = [
      pub('lesson', 'l1'),
      pub('question', 'q1', name: 'Adding fractions', stem: 'What is 1/2 + 1/4?'),
      pub('question', 'q2', mode: 'direct', name: 'Subtracting', stem: 'What is 3/4 - 1/4?'),
      pub('lesson', 'l9', live: false, undone: {'how': 'review', 'at': 1797638500000}, name: 'Old lesson'),
    ];
    s.can({
      'platform': ['view', 'set AI content'],
      'lessons': ['publish'],
      'questions': ['publish'],
    });
    s.handler = (m, u, b) {
      if (u.path == '/system/ai-content' && m == 'GET') {
        return {
          'mode': mode,
          'updated': 1797638400000,
          'by': {'id': 's1', 'name': 'Wanjiru Head'},
          'can_change': true,
          'connector': true,
          'hourly_limit': limit,
        };
      }
      if (u.path == '/system/ai-content' && m == 'PUT') {
        final body = b as Map;
        mode = body['mode'] as String;
        if (body['hourly_limit'] != null) limit = body['hourly_limit'] as int;
        return {'mode': mode, 'changed': true};
      }
      if (u.path == '/system/ai-content/audit') {
        return {
          'items': [
            {'what': 'ai_hourly_limit', 'name': 'Wanjiru Head', 'at': 1797638400000, 'from': '60', 'to': '30'},
            {'what': 'ai_content', 'name': 'Wanjiru Head', 'at': 1797638400000, 'from': 'review', 'to': 'ai'},
          ],
        };
      }
      if (u.path == '/system/ai/published') {
        final q = u.queryParameters;
        var items = published.where((x) {
          final live = x['live'] == true;
          if ((q['state'] ?? 'live') == 'live' && !live) return false;
          if (q['state'] == 'undone' && live) return false;
          if (q['mode'] != null && x['mode'] != q['mode']) return false;
          if (q['type'] != null && x['type'] != q['type']) return false;
          return true;
        }).toList();
        return {'items': items, 'next': null};
      }
      if (u.path == '/system/ai/undo') {
        final body = b as Map;
        final items =
            (body['items'] as List?) ??
            [
              for (final x in published.where((x) => x['live'] == true)) {'type': x['type'], 'id': x['id']},
            ];
        final results = [
          for (final x in items)
            if ((x as Map)['id'] == 'q2')
              {'type': x['type'], 'id': x['id'], 'result': 'skipped', 'code': 'no_right', 'message': 'You may not publish this question'}
            else
              {'type': x['type'], 'id': x['id'], 'result': 'undone'},
        ];
        for (final r in results) {
          if (r['result'] == 'undone') {
            final p = published.firstWhere((x) => x['id'] == r['id']);
            p['live'] = false;
            p['undone'] = {'how': 'review', 'at': 1};
          }
        }
        return {'undone': results.where((r) => r['result'] == 'undone').length, 'skipped': results.where((r) => r['result'] != 'undone').length, 'results': results};
      }
      return null;
    };
  });

  Future<void> page(WidgetTester t, Widget w, {Size size = const Size(1000, 1200)}) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(home: Scaffold(body: w)));
    await t.pumpAndSettle();
  }

  group('AI decides: the setting', () {
    testWidgets('three choices, the current one selected, each explained', (t) async {
      await page(t, const AiContentPage());
      expect(find.text('AI decides: it publishes or sends to review'), findsOneWidget);
      for (final m in ['review', 'ai', 'direct']) {
        expect(find.byKey(Key('aiMode:$m')), findsOneWidget);
      }
      expect(t.widget<ListTile>(find.byKey(const Key('aiMode:ai'))).selected, isTrue);
      expect(find.textContaining('the AI chooses: publish it to schools now'), findsWidgets);
    });

    testWidgets('choosing AI decides asks like Direct does, and changes nothing until confirmed', (t) async {
      mode = 'review';
      await page(t, const AiContentPage());
      await t.tap(find.byKey(const Key('aiMode:ai')));
      await t.pumpAndSettle();
      expect(find.text('Let the AI decide?'), findsOneWidget);
      expect(find.text(aiConfirm), findsOneWidget);
      expect(find.textContaining('Nobody from our team reads what it publishes'), findsOneWidget);
      expect(s.log.where((l) => l.startsWith('PUT')), isEmpty);
      await t.tap(find.text('AI decides').last);
      await t.pumpAndSettle();
      expect(s.bodies['PUT /system/ai-content'], {'mode': 'ai', 'confirm': true});
      expect(t.widget<ListTile>(find.byKey(const Key('aiMode:ai'))).selected, isTrue);
    });

    testWidgets('the hourly limit is shown, saved, and refused when it is not a number in range', (t) async {
      await page(t, const AiContentPage());
      expect(t.widget<TextField>(find.byKey(const Key('aiLimit'))).controller!.text, '60');
      await t.enterText(find.byKey(const Key('aiLimit')), '0');
      await t.tap(find.byKey(const Key('aiLimitSave')));
      await t.pumpAndSettle();
      expect(s.log.where((l) => l.startsWith('PUT')), isEmpty);
      await t.enterText(find.byKey(const Key('aiLimit')), '25');
      await t.tap(find.byKey(const Key('aiLimitSave')));
      await t.pumpAndSettle();
      expect(s.bodies['PUT /system/ai-content'], {'mode': 'ai', 'confirm': true, 'hourly_limit': 25});
      expect(limit, 25);
    });

    testWidgets('others see the limit as text and cannot change anything; the audit names limit changes', (t) async {
      s.can({
        'platform': ['view'],
      });
      await page(t, const AiContentPage());
      expect(find.byKey(const Key('aiLimitText')), findsOneWidget);
      expect(find.byKey(const Key('aiLimitSave')), findsNothing);
      expect(find.byKey(const Key('aiMode:review')), findsNothing);
    });

    testWidgets('the audit names mode changes and limit changes', (t) async {
      await page(t, const AiContentPage());
      expect(find.textContaining('hourly limit 60 to 30'), findsOneWidget);
      expect(find.textContaining('Review to AI decides'), findsOneWidget);
    });

    testWidgets('an older System without the limit or the new mode still shows', (t) async {
      s.handler = (m, u, b) => u.path == '/system/ai-content' ? {'mode': 'review', 'updated': null, 'by': null, 'can_change': true, 'connector': true} : null;
      await page(t, const AiContentPage());
      expect(find.text('Review: needs approval'), findsOneWidget);
      expect(find.byKey(const Key('aiLimit')), findsNothing);
    });
  });

  group('labels, reason and checks', () {
    test('the three approval labels, nothing for none or unknown', () {
      expect(approvalLabel('ai')?.$1, 'Checked by AI');
      expect(approvalLabel('direct')?.$1, 'Published without review');
      expect(approvalLabel('people')?.$1, 'Approved by people');
      expect(approvalLabel(null), isNull);
      expect(approvalLabel('something new'), isNull);
    });

    test('the filter keeps what matches', () {
      final xs = <Json>[
        {'id': 'a', 'approval': 'ai'},
        {'id': 'b', 'approval': 'people'},
        {'id': 'c'},
      ];
      expect(filterApproval(xs, '').length, 3);
      expect(filterApproval(xs, 'ai').map((x) => x['id']), ['a']);
      expect(filterApproval(xs, 'people').map((x) => x['id']), ['b']);
    });

    test('checks are read from a string, from a map, and from rubbish', () {
      expect(readChecks('{"claimed":["a"],"verified":["b","c"]}').verified, ['b', 'c']);
      expect(
        readChecks({
          'claimed': ['x'],
        }).claimed,
        ['x'],
      );
      expect(readChecks('not json').claimed, isEmpty);
      expect(readChecks(null).verified, isEmpty);
    });

    testWidgets('the bar for an AI decision says it is not approved by people and keeps claimed and verified apart', (t) async {
      await page(
        t,
        DirectBar(
          kind: 'lessons',
          id: 'l1',
          canPublish: true,
          onChanged: () async {},
          direct: {
            'version': 'v2',
            'previous': 'v1',
            'mode': 'ai',
            'reason': 'Every sum is right.',
            'checks': '{"claimed":["Sums worked again"],"verified":["Length is within the limit"]}',
            'created': 1,
          },
        ),
      );
      expect(find.text('Checked by AI'), findsOneWidget);
      expect(find.text('Published without review'), findsNothing);
      expect(find.textContaining('not approved by people'), findsOneWidget);
      expect(find.text('Every sum is right.'), findsOneWidget);
      expect(find.descendant(of: find.byKey(const Key('aiClaimed')), matching: find.text('• Sums worked again')), findsOneWidget);
      expect(find.descendant(of: find.byKey(const Key('aiVerified')), matching: find.text('• Length is within the limit')), findsOneWidget);
      expect(find.text('What the AI says it checked'), findsOneWidget);
      expect(find.text('What the system checked'), findsOneWidget);
    });

    testWidgets('a Direct decision keeps its own label and shows no AI claim', (t) async {
      await page(t, DirectBar(kind: 'questions', id: 'q1', canPublish: false, onChanged: () async {}, direct: {'version': 'v2', 'previous': null, 'mode': 'direct', 'created': 1}));
      expect(find.text('Published without review'), findsOneWidget);
      expect(find.text('Checked by AI'), findsNothing);
      expect(find.byKey(const Key('aiNotPeople')), findsNothing);
    });

    testWidgets('the version list labels an AI decision Checked by AI', (t) async {
      await page(
        t,
        VersionList(
          decided: const {'version': 'v3', 'mode': 'ai'},
          items: const [
            {'version': 'v3', 'source': 'ai', 'direct': true, 'current': true, 'created': 1, 'size': 10},
            {'version': 'v2', 'source': 'ai', 'direct': true, 'created': 1, 'size': 10},
          ],
          onOpen: (_) {},
        ),
      );
      expect(find.text('Checked by AI'), findsOneWidget, reason: 'the live one, by its decision');
      expect(find.text('Published without review'), findsOneWidget, reason: 'the other one carries no decision to say otherwise');
    });
  });

  group('lists with labels and the filter', () {
    final qs = <Json>[
      {'id': 'q1', 'kind': 0, 'marks': 1, 'difficulty': 1, 'source': 'ai', 'status': 2, 'stem': 'AI one', 'approval': 'ai'},
      {'id': 'q2', 'kind': 0, 'marks': 1, 'difficulty': 1, 'source': 'human', 'status': 2, 'stem': 'People one', 'approval': 'people'},
      {'id': 'q3', 'kind': 0, 'marks': 1, 'difficulty': 1, 'source': 'ai', 'status': 2, 'stem': 'Direct one', 'approval': 'direct', 'direct': true},
      {'id': 'q4', 'kind': 0, 'marks': 1, 'difficulty': 1, 'source': 'human', 'status': 0, 'stem': 'Old list, no field'},
    ];

    testWidgets('questions: each shows its label, and the filter narrows the list', (t) async {
      s.can({
        'questions': ['view'],
      });
      await page(t, QuestionsTab(lesson: const {'id': 'l1', 'status': 2}, chain: const [], questions: qs, error: null, reload: () async {}, openId: null));
      expect(find.byKey(const Key('approval:ai')), findsOneWidget);
      expect(find.byKey(const Key('approval:people')), findsOneWidget);
      expect(find.byKey(const Key('approval:direct')), findsOneWidget);
      expect(find.text('Old list, no field'), findsOneWidget);
      expect(find.byKey(const Key('approvalFilter:ai')), findsOneWidget);
      expect(find.byKey(const Key('approvalFilter:people')), findsOneWidget);
      await t.tap(find.byKey(const Key('approvalFilter:ai')));
      await t.pumpAndSettle();
      expect(find.text('AI one'), findsOneWidget);
      expect(find.text('People one'), findsNothing);
      await t.tap(find.byKey(const Key('approvalFilter:people')));
      await t.pumpAndSettle();
      expect(find.text('People one'), findsOneWidget);
      expect(find.text('AI one'), findsNothing);
    });

    testWidgets('questions from an older System (no field): no labels, no filter', (t) async {
      s.can({
        'questions': ['view'],
      });
      await page(t, QuestionsTab(lesson: const {'id': 'l1', 'status': 2}, chain: const [], questions: [qs.last], error: null, reload: () async {}, openId: null));
      expect(find.byType(ChoiceChip), findsNothing);
      expect(find.byType(ApprovalChip), findsNothing);
    });
  });

  group('Published by AI', () {
    Future<void> list(WidgetTester t, {Size size = const Size(1000, 1200)}) => page(
      t,
      SingleChildScrollView(child: AiPublishedList(now: () => DateTime(2026, 12, 29, 15))),
      size: size,
    );

    testWidgets('shows what is live, with how it was published; the taken-back one is not there', (t) async {
      await list(t);
      expect(find.text('Adding fractions'), findsOneWidget);
      expect(find.text('Question in Adding fractions'), findsOneWidget);
      expect(find.text('Checked by AI'), findsNWidgets(2));
      expect(find.text('Published without review'), findsOneWidget);
      expect(find.text('Old lesson'), findsNothing);
      expect(s.log, contains('GET /system/ai/published?state=live&limit=30'));
    });

    testWidgets('tapping a row shows the reason and the checks', (t) async {
      await list(t);
      expect(find.byKey(const Key('aiReason')), findsNothing);
      await t.tap(find.text('Adding fractions'));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('aiReason')), findsOneWidget);
      expect(find.text('• Sums worked again'), findsOneWidget);
    });

    testWidgets('filters go to System', (t) async {
      await list(t);
      final fs = t.widget<FilterButton>(find.byType(FilterButton)).filters;
      SelectFilter f(String l) => fs.singleWhere((x) => x.label == l);
      f('Kind').onChanged('question');
      await t.pumpAndSettle();
      expect(s.log.last, allOf(contains('type=question'), contains('state=live')));
      t.widget<FilterButton>(find.byType(FilterButton)).filters.singleWhere((x) => x.label == 'Kind').onChanged('');
      await t.pumpAndSettle();
      t.widget<FilterButton>(find.byType(FilterButton)).filters.singleWhere((x) => x.label == 'Show').onChanged('undone');
      await t.pumpAndSettle();
      expect(find.text('Old lesson'), findsOneWidget);
      expect(find.text('Taken back, in review'), findsOneWidget);
      expect(find.byKey(const Key('undo:lesson:l9')), findsNothing, reason: 'nothing to undo on a taken-back item');
    });

    testWidgets('Undo on one item asks first, then takes back exactly that one and says so', (t) async {
      await list(t);
      await t.tap(find.byKey(const Key('undo:lesson:l1')));
      await t.pumpAndSettle();
      expect(find.text('Undo this one?'), findsOneWidget);
      expect(s.log.where((l) => l.startsWith('POST')), isEmpty);
      await t.tap(find.text('Undo').last);
      await t.pumpAndSettle();
      expect(s.bodies['POST /system/ai/undo'], {
        'items': [
          {'type': 'lesson', 'id': 'l1'},
        ],
        'to': 'review',
      });
      expect(find.text('Taken back: 1 item'), findsOneWidget);
      await t.tap(find.text('Done'));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('pub:lesson:l1')), findsNothing, reason: 'the list is read again');
    });

    testWidgets('a chosen set: the count is on the button, each result is shown, a skipped one says why', (t) async {
      await list(t);
      expect(find.byKey(const Key('undoChosen')), findsNothing);
      await t.tap(find.byKey(const Key('pick:question:q1')));
      await t.tap(find.byKey(const Key('pick:question:q2')));
      await t.pumpAndSettle();
      expect(find.text('Undo 2 chosen'), findsOneWidget);
      await t.tap(find.byKey(const Key('undoChosen')));
      await t.pumpAndSettle();
      expect(find.text('Undo 2 items?'), findsOneWidget);
      await t.tap(find.text('Undo 2').last);
      await t.pumpAndSettle();
      expect((s.bodies['POST /system/ai/undo'] as Map)['items'], hasLength(2));
      expect(find.text('1 taken back, 1 skipped'), findsOneWidget);
      expect(find.text('Skipped: You may not publish this question'), findsOneWidget);
      expect(find.text('Taken back'), findsOneWidget);
    });

    testWidgets('everything since: the confirmation shows the count, and the request carries the time', (t) async {
      await list(t);
      await t.tap(find.byKey(const Key('undoSince')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('since:today')));
      await t.pumpAndSettle();
      expect(find.text('Undo 3 items?'), findsOneWidget);
      expect(s.log.where((l) => l.startsWith('POST')), isEmpty);
      expect(s.log.any((l) => l.contains('since=${DateTime(2026, 12, 29).millisecondsSinceEpoch}')), isTrue);
      await t.tap(find.text('Undo 3').last);
      await t.pumpAndSettle();
      expect(s.bodies['POST /system/ai/undo'], {'since': DateTime(2026, 12, 29).millisecondsSinceEpoch, 'to': 'review'});
      expect(find.text('2 taken back, 1 skipped'), findsOneWidget);
    });

    testWidgets('everything since, with nothing published since, says so and asks nothing', (t) async {
      published.clear();
      await list(t);
      await t.tap(find.byKey(const Key('undoSince')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('since:hour')));
      await t.pumpAndSettle();
      expect(find.textContaining('Undo'), findsOneWidget, reason: 'only the button');
      expect(s.log.where((l) => l.startsWith('POST')), isEmpty);
    });

    testWidgets('people who may not publish see the list but no way to undo', (t) async {
      s.can({
        'platform': ['view'],
      });
      await list(t);
      expect(find.byKey(const Key('undoSince')), findsNothing);
      expect(find.byKey(const Key('undo:lesson:l1')), findsNothing);
      expect(find.byType(Checkbox), findsNothing);
      expect(find.text('Adding fractions'), findsOneWidget);
    });

    testWidgets('an empty list says so', (t) async {
      published.clear();
      await list(t);
      expect(find.text('Nothing published by AI'), findsOneWidget);
    });
  });

  group("schools' reports on AI-checked content", () {
    Map<String, Object?> group(String id, {required bool ai}) => {
      'kind': 'question',
      'id': id,
      'lesson': 'l1',
      'name': 'Adding fractions',
      'stem': 'What is 1/2 + 1/4?',
      'path': 'Kenya CBC › Grade 7 › Mathematics › Fractions',
      'curriculum': 'c1',
      'subject': 'sub1',
      'count': 1,
      'schools': 1,
      'test': 0,
      'ai_checked': ai,
      'states': {'sent': 1},
      'comments': [
        {
          'id': 'c$id',
          'school': 'x',
          'school_name': 'Hillcrest',
          'test': false,
          'kind': 'question',
          'object': id,
          'version': 'v1',
          'reason': 'wrong answer',
          'text': 'The answer is wrong',
          'state': 'sent',
          'state_n': 0,
          'ai_checked': ai,
          'created': 1797638400000,
          'updated': 1797638400000,
        },
      ],
    };

    testWidgets('the mark shows on the group and on the report, and the filter asks System for ai=1', (t) async {
      s.can({
        'comments': ['view', 'answer', 'decide'],
      });
      s.handler = (m, u, b) => u.path == '/system/comments'
          ? {
              'items': u.queryParameters['ai'] == '1' ? [group('q1', ai: true)] : [group('q1', ai: true), group('q2', ai: false)],
            }
          : null;
      await page(t, const CommentsTab());
      expect(find.text('On AI-checked content'), findsOneWidget);
      final f = t.widget<FilterButton>(find.byType(FilterButton)).filters.singleWhere((x) => x.label == 'Content');
      expect(f.options.map((o) => o.$2), ['All content', 'Checked by AI only']);
      await t.tap(find.byKey(const Key('group:q1')));
      await t.pumpAndSettle();
      expect(find.text('On AI-checked content'), findsNWidgets(2), reason: 'the group and the report');
      f.onChanged('1');
      await t.pumpAndSettle();
      expect(s.log.last, contains('ai=1'));
      expect(find.byKey(const Key('group:q2')), findsNothing);
    });

    testWidgets('an older System (no ai_checked) shows no mark', (t) async {
      s.can({
        'comments': ['view'],
      });
      s.handler = (m, u, b) => u.path == '/system/comments'
          ? {
              'items': [group('q1', ai: false)..remove('ai_checked')],
            }
          : null;
      await page(t, const CommentsTab());
      expect(find.text('On AI-checked content'), findsNothing);
    });
  });

  group('pictures', () {
    final out = Platform.environment['SHOTS'];
    if (out == null) {
      test('pictures are only made when SHOTS is set', () {}, skip: true);
      return;
    }
    final key = GlobalKey();

    Future<void> loadFont(String family, String path) async {
      final bytes = File(path).readAsBytesSync();
      final l = FontLoader(family)..addFont(Future.value(ByteData.view(bytes.buffer)));
      await l.load();
    }

    setUpAll(() async {
      Directory(out).createSync(recursive: true);
      await loadFont('packages/eduxal_core/Inter', '../../packages/eduxal_core/fonts/Inter.ttf');
      await loadFont('packages/eduxal_core/PlusJakartaSans', '../../packages/eduxal_core/fonts/PlusJakartaSans.ttf');
      final lucide = '${Platform.environment['HOME'] ?? '/root'}/.pub-cache/hosted/pub.dev/lucide_icons_flutter-4.0.5/assets';
      await loadFont('packages/lucide_icons_flutter/Lucide', '$lucide/lucide.ttf');
      for (final w in [100, 200, 300, 400, 500, 600]) {
        await loadFont('packages/lucide_icons_flutter/Lucide$w', '$lucide/build_font/LucideVariable-w$w.ttf');
      }
      await loadFont('Roboto', '../../packages/eduxal_core/fonts/Inter.ttf');
    });

    Future<void> shot(WidgetTester t, String name, Widget w, Size size) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        RepaintBoundary(
          key: key,
          child: MaterialApp(
            home: Scaffold(backgroundColor: Ex.paper, body: w),
          ),
        ),
      );
      await t.pumpAndSettle();
      await t.runAsync(() async {
        final b = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
        final img = await b.toImage();
        final data = await img.toByteData(format: ui.ImageByteFormat.png);
        File('$out/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
      });
    }

    for (final (label, size) in [('phone', const Size(390, 844)), ('wide', const Size(1280, 800))]) {
      testWidgets('AI content page $label', (t) async {
        await shot(t, 'ai-content-$label', const AiContentPage(), Size(size.width, 1900));
        expect(t.takeException(), isNull);
      });

      testWidgets('questions with labels $label', (t) async {
        s.can({
          'questions': ['view'],
        });
        final qs = <Json>[
          {'id': 'q1', 'kind': 0, 'marks': 1, 'difficulty': 1, 'source': 'ai', 'status': 2, 'stem': 'What is 1/2 + 1/4?', 'approval': 'ai'},
          {'id': 'q2', 'kind': 0, 'marks': 2, 'difficulty': 2, 'source': 'human', 'status': 2, 'stem': 'Add 2/5 and 1/5 and explain.', 'approval': 'people'},
          {'id': 'q3', 'kind': 0, 'marks': 1, 'difficulty': 1, 'source': 'ai', 'status': 2, 'stem': 'Write 3/4 as a decimal.', 'approval': 'direct', 'direct': true},
        ];
        await shot(
          t,
          'questions-$label',
          SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: QuestionsTab(lesson: const {'id': 'l1', 'status': 2}, chain: const [], questions: qs, error: null, reload: () async {}, openId: null),
          ),
          size,
        );
        expect(t.takeException(), isNull);
      });

      testWidgets('AI decision bar $label', (t) async {
        await shot(
          t,
          'decision-$label',
          SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: DirectBar(
              kind: 'lessons',
              id: 'l1',
              canPublish: true,
              onChanged: () async {},
              direct: {
                'version': 'v2',
                'previous': 'v1',
                'mode': 'ai',
                'reason': 'It follows the syllabus, the sums are right and the words are plain for Grade 7.',
                'checks': '{"claimed":["Sums worked again","Reading level checked"],"verified":["Length is within the limit","All images have a description"]}',
                'created': DateTime.now().millisecondsSinceEpoch,
              },
            ),
          ),
          size,
        );
        expect(t.takeException(), isNull);
      });

      testWidgets('comments on AI-checked content $label', (t) async {
        s.can({
          'comments': ['view', 'answer', 'decide'],
        });
        s.handler = (m, u, b) => u.path == '/system/comments'
            ? {
                'items': [
                  {
                    'kind': 'question',
                    'id': 'q1',
                    'lesson': 'l1',
                    'name': 'Adding fractions',
                    'stem': 'What is 1/2 + 1/4?',
                    'path': 'Kenya CBC › Grade 7 › Mathematics › Fractions',
                    'curriculum': 'c1',
                    'subject': 'sub1',
                    'count': 2,
                    'schools': 2,
                    'test': 1,
                    'ai_checked': true,
                    'states': {'sent': 2},
                    'comments': [],
                  },
                ],
              }
            : null;
        await shot(t, 'comments-$label', const CommentsTab(), size);
        expect(t.takeException(), isNull);
      });
    }
  });
}
