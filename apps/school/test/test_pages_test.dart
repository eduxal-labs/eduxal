import 'package:eduxal_school/testing/test_pages.dart';
import 'package:eduxal_school/testing/test_school.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Generate: an empty state with a + button, then preview and start', (tester) async {
    final sent = <String>[];
    var steps = 0;
    Future<Json> call(String method, String path, [Json? body]) async {
      sent.add('$method $path');
      switch (path) {
        case 'generate':
          return {'run': steps == 0 ? null : {'status': steps >= 2 ? 1 : 0}, 'rows': steps * 10};
        case 'generate/preview':
          return {'teachers': 1, 'classes': 2, 'students': 60, 'guardians': 0, 'allocations': 4, 'assessments': 4, 'rows': 900};
        case 'generate/step':
          steps++;
          return {'status': steps >= 2 ? 1 : 0};
        default:
          return {};
      }
    }

    await tester.pumpWidget(MaterialApp(home: GeneratePage(call: call, grades: const [MapEntry('aa', 'Grade 7')])));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('empty')), findsOneWidget);
    await tester.tap(find.byKey(const Key('add')));
    await tester.pumpAndSettle();
    expect(find.text('60 students'), findsOneWidget);
    await tester.tap(find.byKey(const Key('more_teachers')));
    await tester.pump();
    expect(find.byKey(const Key('value_teachers')), findsOneWidget);
    await tester.tap(find.byKey(const Key('start')));
    await tester.pumpAndSettle();
    expect(sent, containsAllInOrder(['POST generate/preview', 'POST generate/start', 'POST generate/step']));
    expect(find.byKey(const Key('progress')), findsOneWidget);
    expect(find.text('Clear'), findsOneWidget);
  });

  testWidgets('Generate: a refusal from the server is shown', (tester) async {
    Future<Json> call(String method, String path, [Json? body]) async {
      if (path == 'generate') return {'run': null, 'rows': 0};
      throw 'this is only for a Test school';
    }

    await tester.pumpWidget(MaterialApp(home: GeneratePage(call: call, grades: const [])));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('add')));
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
