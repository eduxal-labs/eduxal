// Android draws the app under the phone's own buttons: whatever a page puts at its bottom must stay above them and take a tap.
import 'package:eduxal_core/eduxal_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

const _bar = 48.0;

Future<void> _phone(WidgetTester t, Widget home, {TargetPlatform platform = TargetPlatform.android, Size size = const Size(390, 844), FakeViewPadding? padding}) async {
  final p = padding ?? const FakeViewPadding(top: 24, bottom: _bar);
  t.view
    ..physicalSize = size
    ..devicePixelRatio = 1
    ..padding = p
    ..viewPadding = p;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(theme: eduxalTheme().copyWith(platform: platform), builder: toastHost, home: home));
  await t.pumpAndSettle();
}

void main() {
  testWidgets('the last item of a long list and a button at the bottom are above the buttons and can be tapped', (t) async {
    var item = 0, button = 0;
    await _phone(
      t,
      Scaffold(
        body: Column(
          children: [
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [for (var i = 0; i < 40; i++) ListTile(title: Text('Item $i'), onTap: () => item = i)],
              ),
            ),
            SizedBox(height: 48, width: double.infinity, child: FilledButton(onPressed: () => button++, child: const Text('Save'))),
          ],
        ),
      ),
    );
    await t.drag(find.byType(ListView), const Offset(0, -5000));
    await t.pumpAndSettle();
    expect(t.getRect(find.byType(FilledButton)).bottom, lessThanOrEqualTo(844 - _bar));
    await t.tap(find.text('Item 39'));
    await t.tap(find.text('Save'));
    expect((item, button), (39, 1));
  });

  testWidgets('the tab bar is not lifted twice', (t) async {
    await _phone(t, Scaffold(bottomNavigationBar: CurveBar(items: const [(LucideIcons.house, 'Home'), (LucideIcons.users, 'People')], selected: 0, onSelected: (_) {})));
    expect(t.getRect(find.byType(CurveBar)).bottom, 844 - _bar);
    final plain = t.getSize(find.byType(CurveBar)).height;
    await _phone(t, Scaffold(bottomNavigationBar: CurveBar(items: const [(LucideIcons.house, 'Home'), (LucideIcons.users, 'People')], selected: 0, onSelected: (_) {})), padding: FakeViewPadding.zero);
    expect(t.getSize(find.byType(CurveBar)).height, plain);
    expect(t.getRect(find.byType(CurveBar)).bottom, 844);
  });

  testWidgets('with the keyboard open there is no strip, and what was typed stays', (t) async {
    await _phone(t, const Scaffold(body: Align(alignment: Alignment.bottomCenter, child: TextField())));
    await t.enterText(find.byType(TextField), 'Form 4');
    t.view
      ..viewInsets = const FakeViewPadding(bottom: 300)
      ..padding = const FakeViewPadding(top: 24);
    await t.pumpAndSettle();
    expect(find.text('Form 4'), findsOneWidget);
    expect(t.getRect(find.byType(TextField)).bottom, moreOrLessEquals(544, epsilon: 1));
  });

  testWidgets('on its side, with the buttons at the right', (t) async {
    await _phone(t, const Scaffold(body: SizedBox.expand(key: Key('page'))), size: const Size(844, 390), padding: const FakeViewPadding(top: 24, right: _bar));
    expect(t.getRect(find.byKey(const Key('page'))).right, 844 - _bar);
  });

  testWidgets('with the buttons at the left, a list of choices opens at its field and takes a tap', (t) async {
    String? got;
    await _phone(
      t,
      Scaffold(body: Align(alignment: Alignment.topLeft, child: SizedBox(width: 300, child: ExSelect<String>(label: 'Role', value: null, choices: const [ExChoice('a', 'Bursar'), ExChoice('b', 'Nurse')], onChanged: (v) => got = v)))),
      size: const Size(1280, 800),
      padding: const FakeViewPadding(top: 24, left: _bar),
    );
    final field = t.getRect(find.byType(ExField));
    expect(field.left, greaterThanOrEqualTo(_bar));
    await t.tap(find.byType(ExField));
    await t.pumpAndSettle();
    expect(t.getRect(find.byType(ExOption).first).left, inInclusiveRange(field.left, field.left + 24));
    await t.tap(find.text('Nurse'));
    await t.pumpAndSettle();
    expect(got, 'b');
  });

  testWidgets('a video that fills the screen has no strip beside the camera', (t) async {
    await _phone(t, const Scaffold(body: SizedBox.expand(key: Key('page'))), size: const Size(844, 390), padding: const FakeViewPadding(left: 30));
    expect(t.getRect(find.byKey(const Key('page'))), const Rect.fromLTWH(0, 0, 844, 390));
  });

  testWidgets('a message stays above the buttons', (t) async {
    await _phone(t, const Scaffold());
    toast('Saved');
    await t.pumpAndSettle();
    expect(t.getRect(find.text('Saved')).bottom, lessThan(844 - _bar));
    await t.pump(const Duration(seconds: 4));
    await t.pumpAndSettle();
  });

  testWidgets('other systems are left as they are', (t) async {
    await _phone(t, const Scaffold(body: SizedBox.expand(key: Key('page'))), platform: TargetPlatform.iOS);
    expect(t.getRect(find.byKey(const Key('page'))).bottom, 844);
  });
}
