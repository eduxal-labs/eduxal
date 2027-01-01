// The academics pages opened as a person opens them, from the menu, phone and wide: Academics, the years, the + and a new year; Administration, Settings, and the calendar, promotion and
// grading rows with the grades, subjects and scale below them; and the system Back button at every step.
import 'package:eduxal_school/proto/actions.pb.dart';
import 'package:eduxal_school/screens/academics.dart';
import 'package:eduxal_school/settings/academic/calendar_page.dart';
import 'package:eduxal_school/settings/academic/grading_pages.dart';
import 'package:eduxal_school/settings/academic/new_year_page.dart';
import 'package:eduxal_school/settings/academic/promotion_page.dart';
import 'package:eduxal_school/ui/kit.dart' show BackSquare;
import 'package:eduxal_school/ui/scope.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Scaffold;

import '../support/harness.dart' show idOf;
import '../support/shell_kit.dart';
import 'kit.dart' show fillYears, queuedAll;

Future<void> calm(WidgetTester t) async {
  for (var i = 0; i < 6; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 15)));
    await t.pump(const Duration(milliseconds: 250));
  }
}

Future<void> tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f.first);
  await t.pump();
  await t.tap(f.first);
  await calm(t);
}

/// Back, as the page offers it on a wide screen (its back button) and as the system does on a phone (the system button).
Future<void> back(WidgetTester t, bool wide) async {
  if (wide) {
    await t.tap(find.byType(BackSquare).last);
    await calm(t);
  } else {
    await systemBack(t);
  }
}

var n = 0;
String id() => (++n + 0xa0).toRadixString(16) * 12;

void fill(dynamic db) {
  final now = DateTime.now().millisecondsSinceEpoch;
  insertRow(db, 'curriculums', {'id': idOf(200), 'name': '8-4-4', 'ranking': 1});
  insertRow(db, 'grades', {'id': idOf(201), 'curriculum': idOf(200), 'name': 'Form 1', 'position': 1});
  insertRow(db, 'subjects', {'id': idOf(210), 'grade': idOf(201), 'name': 'Mathematics', 'position': 0});
  for (final (i, b) in [('A', 5000, 10000, 2), ('B', 0, 4999, 1)].indexed) {
    insertRow(db, 'bands', {'id': idOf(220 + i), 'curriculum': idOf(200), 'label': b.$1, 'min': b.$2, 'max': b.$3, 'points': b.$4, 'position': i});
  }
  db.touch({'curriculums', 'grades', 'subjects', 'bands'});
  now;
}

void main() {
  for (final (label, size) in [('phone', const Size(390, 844)), ('wide', const Size(1280, 800))]) {
    shellTest('Academics shows the years and the + makes a year whose terms come from the calendar ($label)', (t) async {
      final s = id(), sync = makeSchool(s, owner: true, me: {'staff'});
      fillYears(sync.db);
      await pumpShell(t, s, size: size);
      await tap(t, find.text('Academics'));
      // wide: the list of years is the first place under Academics
      if (find.byType(AcademicsScreen).evaluate().isEmpty) await tap(t, find.text('Terms'));
      final y = DateTime.now().year;
      expect(find.byType(AcademicsScreen), findsOneWidget);
      expect(find.text('$y'), findsWidgets);
      expect(find.text('${y - 1}'), findsWidgets);
      await snap(t, 'menu-years-$label');
      await tap(t, find.byTooltip('Create an academic year'));
      expect(find.byType(NewYearPage), findsOneWidget);
      expect(find.text('Term III'), findsWidgets);
      await snap(t, 'menu-new-year-$label');
      // Back comes back to the list, and nothing was made
      await back(t, label == 'wide');
      expect(find.byType(NewYearPage), findsNothing);
      expect(find.byType(AcademicsScreen), findsOneWidget);
      expect(queuedAll(sync.db), isEmpty);
      await tap(t, find.byTooltip('Create an academic year'));
      await tap(t, find.text('Save the year'));
      expect(find.byType(NewYearPage), findsNothing);
      expect(queuedAll(sync.db).map((x) => x.name), ['terms.year']);
      expect(queuedAll(sync.db).single.msg(TermsYear.fromBuffer).terms.length, 3);
      // the year that was made is open
      expect(find.text('Term III'), findsWidgets);
      // a term opens, and Back comes back
      await tap(t, find.text('Term I').first);
      expect(find.byType(TermPage), findsOneWidget);
      await back(t, label == 'wide');
      expect(find.byType(TermPage), findsNothing);
    });

    shellTest('Settings, Academics: the calendar, promotion and grading, and each page below them, with Back at every step ($label)', (t) async {
      final s = id(), sync = makeSchool(s, owner: true, me: {'staff'});
      fill(sync.db);
      await pumpShell(t, s, size: size);
      // Settings is a place of its own; Academics is one of its parts
      School.of(t.element(find.byType(Scaffold).first)).openSection('settings.academics');
      for (var i = 0; i < 4; i++) {
        await t.pump(const Duration(milliseconds: 400));
      }
      expect(find.text('School calendar'), findsOneWidget);
      await snap(t, 'menu-settings-$label');
      await tap(t, find.text('School calendar'));
      expect(find.byType(CalendarPage), findsOneWidget);
      await snap(t, 'menu-calendar-$label');
      await back(t, label == 'wide');
      expect(find.byType(CalendarPage), findsNothing);
      await tap(t, find.text('Promotion'));
      expect(find.byType(PromotionPage), findsOneWidget);
      await snap(t, 'menu-promotion-$label');
      await back(t, label == 'wide');
      await tap(t, find.text('Grading'));
      expect(find.byType(GradingPage), findsOneWidget);
      await tap(t, find.text('Form 1'));
      expect(find.byType(GradeGradingPage), findsOneWidget);
      await tap(t, find.text('Mathematics'));
      expect(find.byType(ScalePage), findsOneWidget);
      await snap(t, 'menu-scale-$label');
      await back(t, label == 'wide');
      expect(find.byType(ScalePage), findsNothing);
      expect(find.byType(GradeGradingPage), findsOneWidget);
      await back(t, label == 'wide');
      expect(find.byType(GradingPage), findsOneWidget);
      await back(t, label == 'wide');
      expect(find.byType(GradingPage), findsNothing);
    });
  }
}

