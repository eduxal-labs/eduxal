import 'dart:async';

import 'package:eduxal_school/testing/test_pages.dart';
import 'package:eduxal_school/testing/test_school.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

typedef TestCallFn = Future<Json> Function(String method, String path, [Json? body]);

void main() {
  /// A school server stand-in for the Generate page: answers like the new server unless [oldServer].
  ({TestCallFn call, List<String> sent, List<Json> bodies}) fake({bool oldServer = false, Json? preview, int total = 3, int startStatus = 0, String? previewError}) {
    final sent = <String>[], bodies = <Json>[];
    var status = -1, step = 0;
    Future<Json> call(String method, String path, [Json? body]) async {
      sent.add('$method $path');
      if (body != null) bodies.add(body);
      switch (path) {
        case 'generate':
          return {'run': status < 0 ? null : {'status': status}, 'rows': status < 0 ? 0 : step * 10};
        case 'generate/preview':
          if (previewError != null) throw previewError;
          return preview ??
              (oldServer
                  ? {'teachers': 1, 'classes': 2, 'students': 60, 'guardians': 0, 'allocations': 4, 'assessments': 4, 'rows': 900}
                  : {'teachers': 5, 'otherStaff': 3, 'classes': 2, 'students': 60, 'lessons': 40, 'homework': 0, 'ready': true, 'needs': []});
        case 'generate/start':
          status = startStatus;
          return {};
        case 'generate/step':
          step++;
          status = step >= total ? 1 : 0;
          return oldServer ? {'status': status} : {'status': status, 'step': step, 'total': total, 'made': step * 10, 'label': 'Making students'};
        case 'generate/stop':
          status = 2;
          return {};
        case 'generate/resume':
          status = 0;
          return {};
        case 'generate/clear':
          status = -1;
          step = 0;
          return {'left': 0};
        default:
          return {};
      }
    }

    return (call: call, sent: sent, bodies: bodies);
  }

  testWidgets('Generate: Fill this school shows counts, asks once, runs by itself with progress, then offers Clear', (tester) async {
    final f = fake();
    await tester.pumpWidget(MaterialApp(home: GeneratePage(call: f.call, grades: const [MapEntry('aa', 'Grade 7')])));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('empty')), findsOneWidget);
    expect(find.text('Fill this school'), findsOneWidget);
    expect(find.text('Choose amounts'), findsOneWidget);
    await tester.tap(find.byKey(const Key('fill')));
    await tester.pumpAndSettle();
    expect(f.bodies.single, isEmpty, reason: 'one tap uses the defaults: {}');
    expect(find.text('60 students'), findsOneWidget);
    expect(find.text('3 other staff'), findsOneWidget);
    expect(find.textContaining('homework'), findsNothing, reason: 'a count of 0 is left out');
    expect(find.textContaining('guardian'), findsNothing);
    expect(f.sent, isNot(contains('POST generate/start')), reason: 'it asks first');
    await tester.tap(find.byKey(const Key('start')));
    await tester.pumpAndSettle();
    expect(f.sent, containsAllInOrder(['POST generate/preview', 'POST generate/start', 'POST generate/step', 'POST generate/step', 'POST generate/step']));
    expect(f.sent.where((x) => x == 'POST generate/start').length, 1);
    expect(find.text('Done'), findsOneWidget);
    expect(find.text('60 students'), findsOneWidget, reason: 'says what was made');
    expect(find.text('Made 30 rows'), findsOneWidget);
    expect(find.byKey(const Key('clear')), findsOneWidget);
    await tester.tap(find.byKey(const Key('clear')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('fill')), findsOneWidget);
  });

  testWidgets('Generate: the bar follows step of total with the label', (tester) async {
    final gate = Completer<void>();
    var steps = 0;
    Future<Json> call(String method, String path, [Json? body]) async {
      switch (path) {
        case 'generate':
          return {'run': {'status': steps >= 2 ? 0 : 0}, 'rows': steps * 10};
        case 'generate/preview':
          return {'students': 6, 'ready': true};
        case 'generate/step':
          steps++;
          if (steps == 2) await gate.future;
          return {'status': steps >= 3 ? 2 : 0, 'step': steps, 'total': 4, 'made': 1, 'label': 'Making classes'};
        default:
          return {};
      }
    }

    await tester.pumpWidget(MaterialApp(home: GeneratePage(call: call, grades: const [])));
    await tester.pump();
    await tester.pump();
    await tester.pump();
    // the page was left half way, so it opens with Resume
    expect(find.byKey(const Key('resume')), findsOneWidget);
    await tester.tap(find.byKey(const Key('resume')));
    await tester.pump();
    await tester.pump();
    await tester.pump();
    expect(find.text('Making classes: 1 of 4'), findsOneWidget);
    expect(tester.widget<LinearProgressIndicator>(find.byKey(const Key('bar'))).value, 0.25);
    expect(find.byKey(const Key('stop')), findsOneWidget);
    gate.complete();
    await tester.pump();
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.text('Making classes: 3 of 4'), findsOneWidget);
    expect(tester.widget<LinearProgressIndicator>(find.byKey(const Key('bar'))).value, 0.75);
    expect(find.byKey(const Key('resume')), findsOneWidget, reason: 'stopped: it can be resumed');
  });

  testWidgets('Generate: a stopped run opens with Resume and carries on to Done', (tester) async {
    final g = fake(total: 4);
    await g.call('POST', 'generate/start', {});
    await g.call('POST', 'generate/step');
    await g.call('POST', 'generate/stop');
    await tester.pumpWidget(MaterialApp(home: GeneratePage(call: g.call, grades: const [])));
    await tester.pumpAndSettle();
    expect(find.text('Stopped: 10 rows made'), findsOneWidget);
    expect(find.byKey(const Key('resume')), findsOneWidget);
    expect(find.byKey(const Key('fill')), findsNothing);
    await tester.tap(find.byKey(const Key('resume')));
    await tester.pumpAndSettle();
    expect(g.sent, contains('POST generate/resume'));
    expect(find.text('Done'), findsOneWidget);
  });

  testWidgets('Generate: Stop ends the loop and tells the server', (tester) async {
    final gate = Completer<void>();
    final sent = <String>[];
    var status = 0, steps = 0;
    Future<Json> call(String method, String path, [Json? body]) async {
      sent.add('$method $path');
      switch (path) {
        case 'generate':
          return {'run': {'status': status}, 'rows': steps * 10};
        case 'generate/step':
          steps++;
          if (steps == 2) await gate.future;
          return {'status': status, 'step': steps, 'total': 9, 'label': 'Making'};
        case 'generate/stop':
          status = 2;
          return {};
        default:
          return {};
      }
    }

    await tester.pumpWidget(MaterialApp(home: GeneratePage(call: call, grades: const [])));
    await tester.pump();
    await tester.tap(find.byKey(const Key('resume')));
    for (var i = 0; i < 6; i++) {
      await tester.pump();
    }
    expect(find.byKey(const Key('stop')), findsOneWidget);
    await tester.tap(find.byKey(const Key('stop')));
    gate.complete();
    await tester.pumpAndSettle();
    expect(sent, contains('POST generate/stop'));
    expect(find.byKey(const Key('resume')), findsOneWidget);
    expect(find.byKey(const Key('stop')), findsNothing);
  });

  testWidgets('Generate: not ready shows the needs and cannot start', (tester) async {
    tester.view.physicalSize = const Size(600, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final f = fake(preview: {'ready': false, 'needs': ['Choose a curriculum for the school.', 'Add a term.']});
    await tester.pumpWidget(MaterialApp(home: GeneratePage(call: f.call, grades: const [])));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('fill')));
    await tester.pumpAndSettle();
    expect(find.text('Choose a curriculum for the school.'), findsOneWidget);
    expect(find.text('Add a term.'), findsOneWidget);
    expect(tester.widget<FilledButton>(find.byKey(const Key('start'))).onPressed, isNull);
  });

  testWidgets('Generate: no_curriculum is said in plain words', (tester) async {
    final f = fake(previewError: 'no_curriculum');
    await tester.pumpWidget(MaterialApp(home: GeneratePage(call: f.call, grades: const [])));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('fill')));
    await tester.pumpAndSettle();
    expect(find.text(noCurriculumWords), findsOneWidget);
    expect(find.byKey(const Key('start')), findsNothing);
  });

  testWidgets('Generate: Choose amounts has the four new switches and sends the choices', (tester) async {
    final f = fake();
    tester.view.physicalSize = const Size(600, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(home: GeneratePage(call: f.call, grades: const [MapEntry('aa', 'Grade 7')])));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('amounts')));
    await tester.pumpAndSettle();
    for (final k in ['staff', 'timetable', 'work', 'records']) {
      expect(find.byKey(Key('switch_$k')), findsOneWidget);
    }
    await tester.tap(find.byKey(const Key('more_teachers')));
    await tester.tap(find.byKey(const Key('switch_work')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('preview')));
    await tester.pumpAndSettle();
    expect(f.bodies.single['teachers'], 6);
    expect(f.bodies.single['work'], false);
    expect(f.bodies.single['staff'], true);
    expect(f.bodies.single['grades'], ['aa']);
  });

  testWidgets('Generate: an older server (no new fields) keeps working', (tester) async {
    final f = fake(oldServer: true, total: 2);
    await tester.pumpWidget(MaterialApp(home: GeneratePage(call: f.call, grades: const [])));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('fill')));
    await tester.pumpAndSettle();
    expect(find.text('60 students'), findsOneWidget);
    expect(find.text('900 rows in all'), findsOneWidget);
    expect(tester.widget<FilledButton>(find.byKey(const Key('start'))).onPressed, isNotNull, reason: 'no ready field means ready');
    await tester.tap(find.byKey(const Key('start')));
    await tester.pumpAndSettle();
    expect(find.text('Done'), findsOneWidget);
    expect(find.byKey(const Key('clear')), findsOneWidget);
  });

  testWidgets('Generate: a refusal from the server is shown', (tester) async {
    Future<Json> call(String method, String path, [Json? body]) async {
      if (path == 'generate') return {'run': null, 'rows': 0};
      throw 'this is only for a Test school';
    }

    await tester.pumpWidget(MaterialApp(home: GeneratePage(call: call, grades: const [])));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('fill')));
    await tester.pumpAndSettle();
    expect(find.text('this is only for a Test school'), findsOneWidget);
  });

  testWidgets('Accuracy: figures, the note that it does not train, and a phone and a desktop layout', (tester) async {
    Future<Json> call(String method, String path, [Json? body]) async {
      if (path == 'limit') return {'left': 8, 'limit': 10, 'used': 2};
      return {
        'totals': {'n': 8, 'exact': 0.25, 'average_difference': -0.5, 'unsure_rate': 0.125, 'too_strict': 3, 'too_generous': 1},
        'questions': [
          {'question': 'aaaaaaaaaaaaaaaaaaaaaa11', 'exact': 0.5, 'average_difference': -1, 'unsure_rate': 0.0, 'worst': {'student': 's', 'expected': 3, 'given': 1}},
        ],
      };
    }

    for (final size in [const Size(390, 800), const Size(1200, 800)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(home: AccuracyPage(call: call, set: 'set')));
      await tester.pumpAndSettle();
      expect(find.text('Exact: 25%'), findsOneWidget);
      expect(find.text('8 of 10 marking runs left today'), findsOneWidget);
      expect(find.textContaining('do not train the model'), findsOneWidget);
      expect(find.text('Wrong'), findsOneWidget);
    }
  });

  testWidgets('Accuracy: nothing marked yet', (tester) async {
    Future<Json> call(String method, String path, [Json? body]) async => path == 'limit' ? {'left': 10, 'limit': 10} : {'totals': {'n': 0}, 'questions': []};
    await tester.pumpWidget(MaterialApp(home: AccuracyPage(call: call, set: 'set')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('empty')), findsOneWidget);
  });
}
