import 'package:eduxal_core/eduxal_core.dart' hide Icons;
import 'package:eduxal_staff/pages/hire_dialog.dart';
import 'package:eduxal_staff/session.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

Widget _app(Future<Object?> Function(BuildContext) open) => MaterialApp(
  home: Scaffold(body: Builder(builder: (c) => TextButton(onPressed: () => open(c), child: const Text('open')))),
);

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    session = Session(await TokenStore.open('test.tokens'));
  });

  setUp(() {
    session.staffList.value = [
      {'id': 'a1', 'name': 'Amina Otieno', 'phone': '+254700000010', 'title': 'Editor', 'status': 1},
      {'id': 'a2', 'name': 'Brian Mwangi', 'phone': '+254700000011', 'title': 'Support', 'status': 1},
      {'id': 'a3', 'name': 'Gone Person', 'phone': '+254700000012', 'title': 'Old', 'status': 3},
    ];
  });

  testWidgets('hiring onto a department offers existing staff first, then someone new', (t) async {
    t.view.physicalSize = const Size(900, 1000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app((c) => showHire(c, department: 'd1')));
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    expect(find.text('Already on staff'), findsOneWidget);
    expect(find.text('Amina Otieno'), findsOneWidget);
    expect(find.text('Brian Mwangi'), findsOneWidget);
    expect(find.text('Gone Person'), findsNothing, reason: 'people who left are not offered');
    expect(find.text('Someone new'), findsOneWidget);
    expect(find.text('Teacher'), findsOneWidget);
    await t.enterText(find.byType(TextField), 'bri');
    await t.pumpAndSettle();
    expect(find.text('Amina Otieno'), findsNothing);
    expect(find.text('Brian Mwangi'), findsOneWidget);
  });

  testWidgets('adding to the team with no place keeps today\'s steps', (t) async {
    t.view.physicalSize = const Size(900, 1000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app((c) => showHire(c)));
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    expect(find.text('Already on staff'), findsNothing);
    expect(find.text('Teacher'), findsOneWidget);
  });
}
