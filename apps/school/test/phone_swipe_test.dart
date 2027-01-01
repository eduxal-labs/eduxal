// Phones steered by swipes have no buttons: the app goes down to the edge; button bars keep the strip exactly as before.
import 'package:eduxal_core/eduxal_core.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:flutter_test/flutter_test.dart';

Future<void> _phone(WidgetTester t, Widget home, {double bottom = 0, double? sideGesture, Size size = const Size(390, 844), FakeViewPadding? padding}) async {
  final p = padding ?? FakeViewPadding(top: 24, bottom: bottom);
  t.view
    ..physicalSize = size
    ..devicePixelRatio = 1
    ..padding = p
    ..viewPadding = p
    ..systemGestureInsets = sideGesture == null ? FakeViewPadding.zero : FakeViewPadding(left: sideGesture, right: sideGesture, bottom: bottom);
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(theme: eduxalTheme().copyWith(platform: TargetPlatform.android), builder: toastHost, home: home));
  await t.pumpAndSettle();
}

Widget _page() => const Scaffold(body: SizedBox.expand(key: Key('page')));
Rect _rect(WidgetTester t) => t.getRect(find.byKey(const Key('page')));

void main() {
  test('what is told from what', () {
    MediaQueryData mq(double bottom, double side) => MediaQueryData(padding: EdgeInsets.only(bottom: bottom), viewPadding: EdgeInsets.only(bottom: bottom), systemGestureInsets: EdgeInsets.symmetric(horizontal: side));
    expect(swipeNavigation(mq(48, 0)), isFalse, reason: 'buttons');
    expect(swipeNavigation(mq(48, 24)), isFalse, reason: 'buttons, even with gesture sides');
    expect(swipeNavigation(mq(24, 30)), isTrue, reason: 'swipe line with side insets');
    expect(swipeNavigation(mq(15, 0)), isTrue, reason: 'swipe from bottom');
    expect(swipeNavigation(mq(0, 0)), isTrue, reason: 'hidden line');
    expect(swipeNavigation(mq(32, 0)), isFalse, reason: 'in doubt it is buttons');
    expect(swipeNavigation(mq(32, 20)), isTrue);
  });

  testWidgets('buttons (48): the strip stays', (t) async {
    await _phone(t, _page(), bottom: 48);
    expect(_rect(t).bottom, 844 - 48);
  });

  testWidgets('swipe with side insets (24): no strip', (t) async {
    await _phone(t, _page(), bottom: 24, sideGesture: 30);
    expect(_rect(t).bottom, 844);
  });

  testWidgets('swipe without side insets (15): no strip', (t) async {
    await _phone(t, _page(), bottom: 15);
    expect(_rect(t).bottom, 844);
  });

  testWidgets('hidden line (0): no strip', (t) async {
    await _phone(t, _page());
    expect(_rect(t).bottom, 844);
  });

  testWidgets('a page that adds the system inset itself does not bring the gap back', (t) async {
    await _phone(t, const Scaffold(body: SafeArea(child: SizedBox.expand(key: Key('page')))), bottom: 24, sideGesture: 30);
    expect(_rect(t).bottom, 844);
  });

  testWidgets('it follows a change of the setting while the app is open', (t) async {
    await _phone(t, _page(), bottom: 48);
    expect(_rect(t).bottom, 796);
    t.view
      ..padding = const FakeViewPadding(top: 24, bottom: 20)
      ..viewPadding = const FakeViewPadding(top: 24, bottom: 20)
      ..systemGestureInsets = const FakeViewPadding(left: 30, right: 30, bottom: 20);
    await t.pumpAndSettle();
    expect(_rect(t).bottom, 844);
    t.view
      ..padding = const FakeViewPadding(top: 24, bottom: 48)
      ..viewPadding = const FakeViewPadding(top: 24, bottom: 48)
      ..systemGestureInsets = FakeViewPadding.zero;
    await t.pumpAndSettle();
    expect(_rect(t).bottom, 796);
  });

  testWidgets('sideways: the cut-out at the side is still respected with swipe', (t) async {
    await _phone(t, _page(), size: const Size(844, 390), padding: const FakeViewPadding(top: 24, left: 44, bottom: 20), sideGesture: 30);
    expect(_rect(t).left, 44);
    expect(_rect(t).bottom, 390);
    await _phone(t, _page(), size: const Size(844, 390), padding: const FakeViewPadding(top: 24, right: 48));
    expect(_rect(t).right, 844 - 48);
  });

  testWidgets('keyboard open: what was typed stays and the field sits on the keyboard', (t) async {
    await _phone(t, const Scaffold(body: Align(alignment: Alignment.bottomCenter, child: TextField())), bottom: 20, sideGesture: 30);
    await t.enterText(find.byType(TextField), 'Form 4');
    t.view
      ..viewInsets = const FakeViewPadding(bottom: 300)
      ..padding = const FakeViewPadding(top: 24)
      ..viewPadding = const FakeViewPadding(top: 24, bottom: 20);
    await t.pumpAndSettle();
    expect(find.text('Form 4'), findsOneWidget);
    expect(t.getRect(find.byType(TextField)).bottom, lessThanOrEqualTo(844 - 300 + 1));
  });

  testWidgets('the end of a long list and a button at the bottom use the room and take a tap', (t) async {
    var item = 0, button = 0;
    await _phone(
      t,
      Scaffold(
        body: Column(children: [
          Expanded(child: ListView(padding: EdgeInsets.zero, children: [for (var i = 0; i < 40; i++) ListTile(title: Text('Item $i'), onTap: () => item = i)])),
          SizedBox(height: 48, width: double.infinity, child: FilledButton(onPressed: () => button++, child: const Text('Save'))),
        ]),
      ),
      bottom: 24,
      sideGesture: 30,
    );
    await t.drag(find.byType(ListView), const Offset(0, -5000));
    await t.pumpAndSettle();
    expect(t.getRect(find.byType(FilledButton)).bottom, 844);
    await t.tap(find.text('Item 39'));
    await t.tap(find.text('Save'));
    expect((item, button), (39, 1));
  });

  testWidgets('a sheet, a dialog and a message keep their own margin only', (t) async {
    await _phone(t, const Scaffold(body: SizedBox.expand()), bottom: 24, sideGesture: 30);
    toast('Saved');
    await t.pumpAndSettle();
    final gap = 844 - t.getRect(find.text('Saved')).bottom;
    expect(gap, lessThan(60), reason: 'the message margin, no strip under it');
    await t.pump(const Duration(seconds: 4));
    await t.pumpAndSettle();
    await _phone(t, const Scaffold(body: SizedBox.expand()), bottom: 48);
    toast('Saved');
    await t.pumpAndSettle();
    expect(844 - t.getRect(find.text('Saved')).bottom, greaterThan(gap + 20), reason: 'with buttons the message is above them');
    await t.pump(const Duration(seconds: 4));
    await t.pumpAndSettle();
  });

  for (final (name, bottom, side, low) in [('swipe', 24.0, 30.0, 844.0), ('buttons', 48.0, 0.0, 796.0)]) {
    testWidgets('$name: a sheet and a dialog end at the right place', (t) async {
      late BuildContext ctx;
      await _phone(t, Scaffold(body: Builder(builder: (c) { ctx = c; return const SizedBox.expand(); })), bottom: bottom, sideGesture: side == 0 ? null : side);
      showModalBottomSheet<void>(context: ctx, builder: (_) => const SizedBox(height: 120, width: double.infinity, child: Align(alignment: Alignment.bottomCenter, child: Text('Sheet end', key: Key('sheet')))));
      await t.pumpAndSettle();
      expect(t.getRect(find.byKey(const Key('sheet'))).bottom, lessThanOrEqualTo(low));
      expect(t.getRect(find.byKey(const Key('sheet'))).bottom, greaterThan(low - 20));
      Navigator.of(ctx).pop();
      await t.pumpAndSettle();
      showDialog<void>(context: ctx, builder: (_) => const Center(child: Text('Dialog')));
      await t.pumpAndSettle();
      expect(find.text('Dialog'), findsOneWidget);
      expect(t.getRect(find.text('Dialog')).bottom, lessThan(low));
    });
  }
}
