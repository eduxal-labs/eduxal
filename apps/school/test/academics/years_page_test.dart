// Academics lists the academic years, the current one marked; a tap opens one year to show its terms, and only one is open at a time; the + makes a year whose terms come from the
// school calendar, shown before anything is saved.
import 'package:eduxal_school/proto/actions.pb.dart';
import 'package:eduxal_school/screens/academics.dart';
import 'package:eduxal_school/settings/academic/new_year_page.dart';
import 'package:eduxal_school/settings/academic/years_data.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart' show FilledButton;
import 'package:eduxal_core/eduxal_core.dart' show date;

import '../support/grants.dart';
import '../support/harness.dart';
import 'kit.dart';

void main() {
  testWidgets('the years are listed newest first, the current one is marked and open, and a term of the school is never lost', (t) async {
    final s = yearsSchool(await memorySchool());
    await pumpPage(t, s, const AcademicsScreen());
    final y = DateTime.now().year;
    expect(find.text('$y'), findsOneWidget);
    expect(find.text('${y - 1}'), findsOneWidget);
    expect(find.text('$y'), findsOneWidget);
    expect(find.text('Current'), findsNWidgets(2), reason: 'the year and its term');
    // the year on now is open: its terms are listed, with where each one is
    expect(find.text('Term I'), findsOneWidget);
    expect(find.text('Term II'), findsOneWidget);
    expect(find.text('Term III'), findsOneWidget);
    expect(find.text('Over'), findsOneWidget);
    expect(find.text('Ahead'), findsOneWidget);
    // the year before is closed
    expect(t.getTopLeft(find.text('$y')).dy, lessThan(t.getTopLeft(find.text('${y - 1}')).dy), reason: 'newest first');
    // terms without a year are listed in a year of their number
    expect(find.text('${y - 3}'), findsOneWidget);
  });

  testWidgets('only one year is open at a time', (t) async {
    final s = yearsSchool(await memorySchool());
    await pumpPage(t, s, const AcademicsScreen());
    final y = DateTime.now().year;
    expect(find.text('Term III'), findsOneWidget);
    await t.tap(find.text('${y - 1}'));
    await t.pumpAndSettle();
    // the earlier year's terms are shown and this year's are not
    expect(find.text('Term III'), findsOneWidget);
    expect(find.text('Current'), findsOneWidget, reason: 'only the year is marked now: its term is hidden');
    expect(find.text('Over'), findsNWidgets(3));
    await t.tap(find.text('${y - 1}'));
    await t.pumpAndSettle();
    expect(find.text('Term III'), findsNothing, reason: 'a tap on the open year closes it');
    await t.tap(find.text('$y'));
    await t.pumpAndSettle();
    expect(find.text('Term II'), findsOneWidget);
  });

  testWidgets('a year shows its dates and how many terms it has, and a term its dates', (t) async {
    final s = yearsSchool(await memorySchool());
    await pumpPage(t, s, const AcademicsScreen());
    expect(find.textContaining('3 terms'), findsWidgets);
    final now = DateTime.now().millisecondsSinceEpoch;
    final cur = readYears(s.db).firstWhere((x) => x.current(now));
    expect(cur.terms.length, 3);
    expect(cur.currentTerm(now)?.number, 2, reason: 'only one term is current, by its dates');
    expect(find.textContaining('${date(cur.terms[1].starts)} to ${date(cur.terms[1].ends)} · week'), findsOneWidget);
    expect(find.textContaining('${date(cur.terms[0].starts)} to ${date(cur.terms[0].ends)}'), findsOneWidget);
    String months(int ms) => DateFormat.yMMM().format(DateTime.fromMillisecondsSinceEpoch(ms));
    expect(find.textContaining('${months(cur.starts)} to ${months(cur.ends)} · 3 terms'), findsOneWidget, reason: 'a year gives its months, a term its days');
  });

  testWidgets('the year of the school read from its terms: nothing is missing when no year holds a term', (t) async {
    final s = await memorySchool();
    insertRow(s.db, 'terms', {'id': aid(1), 'year': 2026, 'number': 1, 'name': 'Term 1', 'starts': 1, 'ends': 5, 'created': 1});
    insertRow(s.db, 'terms', {'id': aid(2), 'year': 2026, 'number': 2, 'name': 'Term 2', 'starts': 10, 'ends': 15, 'created': 1});
    final years = readYears(s.db);
    expect(years.length, 1);
    expect(years.single.name, '2026');
    expect(years.single.real, isFalse);
    expect(years.single.terms.map((x) => x.number), [1, 2]);
  });

  testWidgets('someone who may not make years has no + ; an empty school is asked for the first year', (t) async {
    final s = holding(await memorySchool(owner: false), [('terms', 'list', null), ('grades', 'view', null)]);
    await pumpPage(t, s, const AcademicsScreen());
    expect(find.text('No academic years yet'), findsOneWidget);
    expect(find.byTooltip('Create an academic year'), findsNothing);
    final o = await memorySchool(test: false);
    await pumpPage(t, o, const AcademicsScreen());
    expect(find.text('No academic years yet'), findsOneWidget);
    expect(find.byTooltip('Create an academic year'), findsWidgets);
  });

  group('making a year', () {
    testWidgets('the name, the start and the terms come from the calendar and are shown before saving; saving is one action with every term', (t) async {
      final s = yearsSchool(await memorySchool());
      await pumpPage(t, s, const AcademicsScreen(), settle: false);
      await t.pump(const Duration(milliseconds: 300));
      await t.tap(find.byTooltip('Create an academic year').first);
      await t.pumpAndSettle();
      expect(find.byType(NewYearPage), findsOneWidget);
      final y = DateTime.now().year;
      expect(find.text('Term I'), findsWidgets);
      expect(find.text('Term III'), findsWidgets);
      expect(find.text('${y + 1}'), findsWidgets, reason: 'the year after the latest one');
      await t.tap(find.text('Save the year'));
      await t.pumpAndSettle();
      final q = queuedAll(s.db);
      expect(q.map((x) => x.name), ['terms.year']);
      final m = q.single.msg(TermsYear.fromBuffer);
      expect(m.name, '${y + 1}');
      expect(m.number.toInt(), y + 1);
      expect(m.terms.length, 3);
      expect([for (final x in m.terms) x.number.toInt()], [1, 2, 3]);
      expect(m.terms[0].starts.toInt(), m.starts.toInt());
      expect(m.terms[1].starts.toInt(), greaterThan(m.terms[0].ends.toInt()));
      expect(m.terms[2].starts.toInt(), greaterThan(m.terms[1].ends.toInt()));
      // the device has the year and its terms at once
      expect(s.db.count('SELECT count(*) FROM years'), 3);
      expect(s.db.count('SELECT count(*) FROM terms WHERE academic = ?', [m.id]), 3);
      expect(s.db.value('SELECT name FROM terms WHERE academic = ? AND number = 2', [m.id]), 'Term II ${y + 1}');
      // the page goes back to the list and opens the new year
      expect(find.byType(NewYearPage), findsNothing);
      expect(find.text('${y + 1}'), findsWidgets);
      await t.pump(const Duration(seconds: 5));
    });

    testWidgets('the name can be changed; a year with the name of another, or the number of another, cannot be saved', (t) async {
      final s = yearsSchool(await memorySchool());
      final y = DateTime.now().year;
      await pumpPage(t, s, const NewYearPage());
      await t.enterText(find.byType(EditableText).first, '$y');
      await t.pump();
      expect(find.textContaining('There is already a year called $y'), findsOneWidget);
      final save = find.widgetWithText(FilledButton, 'Save the year');
      expect(t.widget<FilledButton>(save).onPressed, isNull);
      await t.enterText(find.byType(EditableText).first, 'Our ${y + 1} year');
      await t.pump();
      expect(t.widget<FilledButton>(save).onPressed, isNotNull);
      await t.tap(save);
      await t.pumpAndSettle();
      expect(queuedAll(s.db).single.msg(TermsYear.fromBuffer).name, 'Our ${y + 1} year');
      await t.pump(const Duration(seconds: 5));
    });

    testWidgets('a year that would overlap the terms of the school is refused before it is sent, saying which', (t) async {
      final s = yearsSchool(await memorySchool());
      await pumpPage(t, s, const NewYearPage());
      // the first term is moved back over the terms of the year on now
      final d = readYears(s.db).first.terms.first;
      expect(d.number, 1);
      final bad = termProblem(readYears(s.db), yearNumber: DateTime.now().year + 1, number: 1, starts: d.starts + oneDay, ends: d.ends);
      expect(bad, contains('overlaps'));
      expect(termProblem(readYears(s.db), yearNumber: DateTime.now().year, number: 1, starts: d.starts, ends: d.ends, skip: d.id), isNull);
      expect(termProblem(readYears(s.db), yearNumber: 2099, number: 1, starts: 5, ends: 4), contains('after the start'));
      final cur = readYears(s.db).first;
      expect(termProblem(readYears(s.db), yearNumber: cur.number, number: 1, starts: cur.terms[2].ends + oneDay, ends: cur.terms[2].ends + 2 * day, skip: cur.terms[0].id), contains('must come before'));
    });
  });
}
