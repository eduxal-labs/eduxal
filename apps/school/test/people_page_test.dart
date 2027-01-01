// One person's page: the head (picture, name, what they are, phone, state), the actions each person may do, the tabs that fit them and the
// viewer, the tab left open coming back, and the page at the sizes the app is used at.
import 'package:eduxal_core/eduxal_core.dart' show Tip;
import 'package:eduxal_school/people/person_facts.dart';
import 'package:eduxal_school/screens/office_a_people.dart' show PersonPage, personTabMemory;
import 'package:eduxal_school/ui/kit.dart' show Segments;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/harness.dart' show pumpPage;
import 'support/people_school.dart';
import 'support/shell_kit.dart' show startShellTests;

Finder tab(String name) {
  final icons = find.byKey(const Key('person-tabs-icons'));
  return icons.evaluate().isNotEmpty ? find.descendant(of: icons, matching: find.byTooltip(name)) : find.descendant(of: find.byType(Segments<String>), matching: find.text(name));
}

Future<void> open(WidgetTester t, String name) async {
  await t.ensureVisible(tab(name));
  await t.pumpAndSettle();
  await t.tap(tab(name));
  await t.pumpAndSettle();
}

void main() {
  setUp(personTabMemory.clear);

  testWidgets('the head of a teacher: name, what they are, phone; the actions of an owner', (t) async {
    await startShellTests(t);
    final s = await peopleSchool();
    await pumpPage(t, s, PersonPage(user: teacher), size: const Size(1280, 800));
    expect(find.text('Mary Teacher'), findsWidgets);
    expect(find.text('Mathematics teacher'), findsOneWidget);
    expect(find.text('+254711000003'), findsWidgets);
    for (final a in ['Call', 'Role', 'Title', 'Status', 'Licence']) {
      expect(find.text(a), findsWidgets, reason: a);
    }
    // the rest are under More
    expect(find.text('Colour'), findsNothing);
    await t.tap(find.byTooltip('More'));
    await t.pumpAndSettle();
    for (final a in ['Colour', 'Owner', 'Unassign', 'Remove']) {
      expect(find.text(a), findsWidgets, reason: a);
    }
    await t.tapAt(const Offset(5, 5));
    await t.pumpAndSettle();
    expect(personTabMemory, isEmpty);
    await open(t, 'Pay');
    expect(personTabMemory[teacher], 'pay');
  });

  testWidgets('somebody who may do nothing sees no action button', (t) async {
    await startShellTests(t);
    final s = await peopleSchool(viewer: 'teacher');
    await pumpPage(t, s, PersonPage(user: both), size: const Size(1280, 800));
    expect(find.text('Bella Both'), findsWidgets);
    for (final a in ['Title', 'Status', 'Licence', 'Colour', 'Owner', 'Unassign', 'Remove', 'Role']) {
      expect(find.byWidgetPredicate((w) => w is Tip && w.label == a), findsNothing, reason: a);
    }
    expect(find.text('Call'), findsOneWidget, reason: 'the phone is on the page, so calling is there');
  });

  testWidgets('your own page has no Call and no Remove', (t) async {
    await startShellTests(t);
    final s = await peopleSchool(viewer: 'teacher');
    await pumpPage(t, s, PersonPage(user: teacher), size: const Size(1280, 800));
    expect(find.text('Call'), findsNothing);
    expect(find.text('Remove'), findsNothing);
  });

  testWidgets('a guardian who has not accepted: the page says so, and offers to send the invite again', (t) async {
    await startShellTests(t);
    final s = await peopleSchool();
    await pumpPage(t, s, PersonPage(user: guardian), size: const Size(1280, 800));
    expect(find.text('Guardian of 2 children'), findsOneWidget);
    expect(find.text('Not in the app yet'), findsOneWidget);
    expect(find.text('Has not accepted the invitation yet'), findsOneWidget);
    expect(find.text('Send invite'), findsOneWidget);
    expect(find.textContaining('Owes'), findsOneWidget);
    await open(t, 'Children');
    expect(find.text('Student 1'), findsOneWidget);
  });

  testWidgets('the owner who teaches: their own tabs, and the owner is not removed', (t) async {
    await startShellTests(t);
    final s = await peopleSchool();
    await pumpPage(t, s, PersonPage(user: owner), size: const Size(1280, 800));
    expect(find.text('Owner'), findsWidgets);
    expect(find.text('Remove'), findsNothing);
    expect(find.text('Disown'), findsOneWidget);
  });

  testWidgets('a person who is not on this device says so', (t) async {
    await startShellTests(t);
    final s = await peopleSchool();
    await pumpPage(t, s, PersonPage(user: phex(99)));
    expect(find.text('This person is no longer on this device.'), findsOneWidget);
  });

  testWidgets('somebody who is a teacher and a guardian has both sets of tabs on one page', (t) async {
    await startShellTests(t);
    final s = await peopleSchool();
    await pumpPage(t, s, PersonPage(user: both), size: const Size(1280, 800));
    for (final name in ['Overview', 'Classes and subjects', 'Children', 'Fees and payments', 'Roles and access']) {
      expect(tab(name), findsOneWidget, reason: name);
    }
    await open(t, 'Children');
    expect(find.text('Student 3'), findsOneWidget);
    await open(t, 'Classes and subjects');
    expect(find.textContaining('Mathematics · 7 Red'), findsOneWidget);
  });

  for (final (w, h, text) in [(320.0, 640.0, 1.0), (390.0, 844.0, 1.0), (390.0, 844.0, 2.0), (1024.0, 768.0, 1.0), (1280.0, 800.0, 1.0), (1920.0, 1080.0, 1.0)]) {
    testWidgets('every tab of a teacher, a colleague and a guardian at ${w.toInt()} wide, text $text: no overflow, and icons where the words do not fit', (t) async {
      await startShellTests(t);
      final s = await peopleSchool();
      for (final who in [teacher, bursar, guardian, both]) {
        personTabMemory.clear();
        await pumpPage(t, s, PersonPage(user: who), size: Size(w, h), text: text);
        final keys = [for (final x in personTabs(s, readFacts(s.db, who))) x.label];
        for (final name in keys) {
          if (tab(name).evaluate().isEmpty) continue;
          await open(t, name);
          expect(t.takeException(), isNull, reason: '$who $name');
        }
        if (w < 400 && text >= 1) expect(find.byKey(const Key('person-tabs-icons')), findsOneWidget, reason: 'the bar is icons only on a narrow screen (${keys.length} tabs)');
      }
    });
  }

  testWidgets('a narrow page names the open tab above its content', (t) async {
    await startShellTests(t);
    final s = await peopleSchool();
    await pumpPage(t, s, PersonPage(user: teacher), size: const Size(390, 844));
    await open(t, 'Attendance and leave');
    expect(find.text('Attendance and leave'), findsOneWidget, reason: 'the bar has only icons; the page says which tab is open');
  });
}
