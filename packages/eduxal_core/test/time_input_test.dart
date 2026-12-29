// One time on wheels (TimeInput): turning an hour moves it by an hour, a tap on a number goes to it, and a time set from
// outside (another day) turns the wheels without telling the page a change.
import 'package:eduxal_core/eduxal_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget host(int value, ValueChanged<int> on) => MaterialApp(
    home: Scaffold(
      body: StatefulBuilder(builder: (c, set) => TimeInput(value: value, onChanged: (v) => on(v))),
    ),
  );

  testWidgets('turning the hour wheel by one step changes the time by an hour', (t) async {
    final seen = <int>[];
    t.view.physicalSize = const Size(390, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(host(480, seen.add));
    await t.drag(find.byKey(const ValueKey('Start-hour')), const Offset(0, -56));
    await t.pumpAndSettle();
    expect(seen.last, 540);
  });

  testWidgets('a tap on a number goes to it', (t) async {
    final seen = <int>[];
    t.view.physicalSize = const Size(390, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(host(480, seen.add));
    await t.tap(find.descendant(of: find.byKey(const ValueKey('Start-minute')), matching: find.text('01')).first);
    await t.pumpAndSettle();
    expect(seen.last, 481);
  });

  testWidgets('a time set from outside turns the wheels and reports nothing', (t) async {
    final seen = <int>[];
    t.view.physicalSize = const Size(390, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    var value = 480;
    late StateSetter set;
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (c, s) {
              set = s;
              return TimeInput(value: value, onChanged: seen.add);
            },
          ),
        ),
      ),
    );
    set(() => value = 13 * 60 + 5);
    await t.pumpAndSettle();
    expect(seen, isEmpty);
    expect(find.descendant(of: find.byKey(const ValueKey('Start-hour')), matching: find.text('13')), findsWidgets);
    expect(find.descendant(of: find.byKey(const ValueKey('Start-minute')), matching: find.text('05')), findsWidgets);
  });
}
