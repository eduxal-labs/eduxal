import 'package:eduxal_school/online/classroom_page.dart';
import 'package:eduxal_school/online/live.dart';
import 'package:eduxal_school/ui/kit.dart' show schoolTheme;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Map<String, dynamic> person(String id, String name, String role, {bool hand = false, bool speak = false}) => {'id': id, 'name': name, 'role': role, 'hand': hand, 'speak': speak, 'sends': <String>[]};

Classroom room(String you, String role) => Classroom(url: Uri.parse('ws://localhost:1'), token: () async => '')
  ..hear({
    'what': 'welcome',
    'you': you,
    'role': role,
    'live': false,
    'chat': true,
    'people': [person('t', 'Tom Teacher', 'teacher', speak: true), person('a', 'Amina Achieng', 'student'), person('b', 'Brian Otieno', 'student')],
    'lines': <Map<String, dynamic>>[],
    'ice': <Map<String, dynamic>>[],
  });

void main() {
  Future<void> show(WidgetTester t, Classroom r, Size size) async {
    t.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(theme: schoolTheme(), home: ClassroomPage(room: r, title: 'Mathematics', topic: 'Fractions', join: false)));
    await t.pump();
  }

  testWidgets('a student: no microphone until the teacher allows it, and it goes away again', (t) async {
    final r = room('a', 'student');
    await show(t, r, const Size(390, 844));
    expect(find.text('The lesson begins soon'), findsOneWidget);
    expect(find.byTooltip('Raise your hand'), findsOneWidget);
    expect(find.byTooltip('Turn the microphone on'), findsNothing);
    expect(find.text('Begin'), findsNothing);
    r.hear({'what': 'live', 'live': true});
    r.hear({'what': 'person', 'person': person('a', 'Amina Achieng', 'student', speak: true)});
    await t.pump();
    expect(find.text('Live'), findsOneWidget);
    expect(find.byTooltip('Turn the microphone on'), findsOneWidget);
    expect(find.byTooltip('Turn the camera on'), findsNothing);
    r.hear({'what': 'person', 'person': person('a', 'Amina Achieng', 'student')});
    r.hear({'what': 'chat', 'on': false});
    await t.pump();
    expect(find.byTooltip('Turn the microphone on'), findsNothing);
    expect(find.text('The teacher turned the chat off'), findsOneWidget);
    r.hear({'what': 'bye', 'why': 'removed'});
    await t.pump();
    expect(find.text('The teacher took you out of this lesson'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('a month that is not paid: the door leads to the bill', (t) async {
    final r = room('a', 'student');
    var paid = 0;
    await t.pumpWidget(MaterialApp(theme: schoolTheme(), home: ClassroomPage(room: r, title: 'Mathematics', onPay: () => paid++, join: false)));
    r.hear({'what': 'bye', 'why': 'unpaid'});
    await t.pump();
    expect(find.text('This month is not paid yet'), findsOneWidget);
    await t.tap(find.text('Pay'));
    expect(paid, 1);
    await t.pumpWidget(const SizedBox());
  });

  for (final size in const [Size(390, 844), Size(1280, 800)]) {
    testWidgets('the teacher at ${size.width}: raised hands first, new messages counted', (t) async {
      final r = room('t', 'teacher');
      await show(t, r, size);
      expect(find.text('Begin'), findsOneWidget);
      r.hear({'what': 'person', 'person': person('b', 'Brian Otieno', 'student', hand: true)});
      await t.pump();
      await t.tap(find.text('People · 1 hand up'));
      await t.pump(const Duration(seconds: 1));
      expect(t.getTopLeft(find.text('Brian Otieno')).dy, lessThan(t.getTopLeft(find.text('Amina Achieng')).dy));
      expect(find.byTooltip('Let Brian speak'), findsOneWidget);
      r.hear({'what': 'line', 'line': {'id': 'a', 'name': 'Amina Achieng', 'text': 'Hello', 'at': 1}});
      await t.pump();
      expect(find.text('Chat (1)'), findsOneWidget);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    });
  }

  testWidgets('on its side the picture fills the screen and the controls leave', (t) async {
    final r = room('a', 'student');
    await show(t, r, const Size(844, 390));
    double seen() => t.widget<AnimatedOpacity>(find.byType(AnimatedOpacity).last).opacity;
    expect(seen(), 1);
    await t.pump(const Duration(seconds: 5));
    expect(seen(), 0);
    await t.tapAt(const Offset(400, 80));
    await t.pump();
    expect(seen(), 1);
    await t.pumpWidget(const SizedBox());
  });
}
