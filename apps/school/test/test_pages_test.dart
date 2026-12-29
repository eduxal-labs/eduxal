import 'package:eduxal_school/testing/accuracy.dart';
import 'package:eduxal_school/testing/test_school.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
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
