// Changing years and terms from Academics: rename a year, add a term a year lacks, change a term's dates, delete a year (refused and explained when an exam, a fee structure, a
// timetable or a report card uses one of its terms), and a term opens its page with the name Term II 2027.
import 'package:eduxal_school/proto/actions.pb.dart';
import 'package:eduxal_school/screens/academics.dart';
import 'package:eduxal_school/settings/academic/years_data.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/grants.dart';
import '../support/harness.dart';
import 'kit.dart';

void main() {
  final y = DateTime.now().year;

  testWidgets('a year is renamed: one action, the names of its terms follow at once', (t) async {
    final s = yearsSchool(await memorySchool(test: false));
    await pumpPage(t, s, const AcademicsScreen(), size: const Size(390, 2000));
    await t.tap(find.byTooltip('Changes to $y'));
    await t.pumpAndSettle();
    await t.tap(find.text('Rename'));
    await t.pumpAndSettle();
    expect(find.text('Rename $y'), findsOneWidget);
    await t.enterText(find.byType(EditableText).last, '$y-${y + 1}');
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    final q = queuedAll(s.db);
    expect(q.map((x) => x.name), ['terms.year_edit']);
    expect(q.single.msg(TermsYearEdit.fromBuffer).name, '$y-${y + 1}');
    expect(s.db.value('SELECT name FROM years WHERE number = ?', [y]), '$y-${y + 1}');
    expect(s.db.value('SELECT name FROM terms WHERE number = 2 AND year = ?', [y]), 'Term II $y-${y + 1}');
    expect(s.db.value('SELECT number FROM years WHERE number = ?', [y]), y, reason: 'the year number stays: fees, classes and exams keep it');
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets('a name another year has is refused in the form, with the reason', (t) async {
    final s = yearsSchool(await memorySchool(test: false));
    await pumpPage(t, s, const AcademicsScreen(), size: const Size(390, 2000));
    await t.tap(find.byTooltip('Changes to $y'));
    await t.pumpAndSettle();
    await t.tap(find.text('Rename'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(EditableText).last, '${y - 1}');
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    expect(find.text('There is already a year called ${y - 1}.'), findsOneWidget);
    expect(queuedAll(s.db), isEmpty);
  });

  testWidgets('a term a year lacks is added after the last one and the holiday the calendar gives', (t) async {
    final s = await memorySchool(test: false);
    final now = DateTime.now().millisecondsSinceEpoch;
    insertRow(s.db, 'years', {'id': aid(100), 'name': '2031', 'number': 2031, 'starts': DateTime(2031, 1, 6).millisecondsSinceEpoch, 'ends': DateTime(2031, 8, 1).millisecondsSinceEpoch, 'created': now, 'updated': now});
    insertRow(s.db, 'terms', {'id': aid(101), 'year': 2031, 'number': 1, 'name': 'Term I 2031', 'starts': DateTime(2031, 1, 6).millisecondsSinceEpoch, 'ends': DateTime(2031, 4, 6, 23, 59, 59, 999).millisecondsSinceEpoch, 'created': now, 'academic': aid(100)});
    insertRow(s.db, 'terms', {'id': aid(102), 'year': 2031, 'number': 2, 'name': 'Term II 2031', 'starts': DateTime(2031, 5, 5).millisecondsSinceEpoch, 'ends': DateTime(2031, 8, 1, 23, 59, 59, 999).millisecondsSinceEpoch, 'created': now, 'academic': aid(100)});
    s.db.touch({'years', 'terms'});
    await pumpPage(t, s, const AcademicsScreen(), size: const Size(390, 2000));
    await t.tap(find.text('2031'));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Changes to 2031'));
    await t.pumpAndSettle();
    await t.tap(find.text('Add a term'));
    await t.pumpAndSettle();
    expect(find.text('Add Term III to 2031'), findsOneWidget);
    await t.tap(find.text('Add'));
    await t.pumpAndSettle();
    final m = queuedAll(s.db).single.msg(TermsAdd.fromBuffer);
    expect(m.number.toInt(), 3);
    // the second term ended on 1 August; its holiday is 4 weeks, so the third starts on 30 August (the day after 1 August is the 2nd, and 4 weeks on is the 30th) and lasts 10 weeks
    expect(DateTime.fromMillisecondsSinceEpoch(m.starts.toInt()), DateTime(2031, 8, 30));
    expect(DateTime.fromMillisecondsSinceEpoch(m.ends.toInt()).isAfter(DateTime(2031, 11, 1)), isTrue);
    expect(s.db.count('SELECT count(*) FROM terms WHERE academic = ?', [aid(100)]), 3);
    expect(s.db.value('SELECT name FROM terms WHERE number = 3'), 'Term III 2031');
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets('a year that something uses is not deleted, and it says what uses it', (t) async {
    final s = yearsSchool(await memorySchool(test: false));
    final term = aid(102);
    insertRow(s.db, 'exams', {'id': aid(700), 'name': 'Mid term', 'term': term, 'starts': 1, 'ends': 2, 'status': 0, 'staff': aid(1), 'created': 1, 'updated': 1});
    insertRow(s.db, 'structures', {'id': aid(701), 'name': 'Fees', 'term': term, 'due': 1, 'status': 0, 'staff': aid(1), 'created': 1, 'updated': 1});
    s.db.touch({'exams', 'structures'});
    await pumpPage(t, s, const AcademicsScreen(), size: const Size(390, 2000));
    await t.tap(find.byTooltip('Changes to $y'));
    await t.pumpAndSettle();
    await t.tap(find.text('Delete'));
    await t.pumpAndSettle();
    expect(find.text("$y can't be deleted"), findsOneWidget);
    expect(find.textContaining('Term II has 1 exam, 1 fee structure'), findsOneWidget);
    expect(queuedAll(s.db), isEmpty);
  });

  testWidgets('a year nothing uses is deleted with its terms after the person says so', (t) async {
    final s = yearsSchool(await memorySchool(test: false));
    await pumpPage(t, s, const AcademicsScreen(), size: const Size(390, 2000));
    await t.tap(find.text('${y - 1}'));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Changes to ${y - 1}'));
    await t.pumpAndSettle();
    await t.tap(find.text('Delete'));
    await t.pumpAndSettle();
    expect(find.text('Delete ${y - 1} for good?'), findsOneWidget);
    expect(find.textContaining('Its 3 terms go with it'), findsOneWidget);
    await t.tap(find.text('Delete').last);
    await t.pumpAndSettle();
    expect(queuedAll(s.db).map((x) => x.name), ['terms.year_delete']);
    expect(s.db.count('SELECT count(*) FROM years WHERE number = ?', [y - 1]), 0);
    expect(s.db.count('SELECT count(*) FROM terms WHERE year = ?', [y - 1]), 0);
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets('someone who may only look sees no menu on a year or a term; someone who may rename but not delete sees only Rename', (t) async {
    final base = yearsSchool(await memorySchool(test: false, owner: false));
    final look = holding(base, [('terms', 'list', null), ('years', 'list', null)]);
    await pumpPage(t, look, const AcademicsScreen(), size: const Size(390, 2000));
    expect(find.byTooltip('Changes to $y'), findsNothing);
    expect(find.byTooltip('Changes to Term II'), findsNothing);
    expect(find.byTooltip('Create an academic year'), findsNothing);
    final some = holding(base, [('terms', 'list', null), ('years', 'list', null), ('terms', 'year_edit', null)]);
    await pumpPage(t, some, const AcademicsScreen(), size: const Size(390, 2000));
    await t.tap(find.byTooltip('Changes to $y'));
    await t.pumpAndSettle();
    expect(find.text('Rename'), findsOneWidget);
    expect(find.text('Delete'), findsNothing);
    expect(find.text('Add a term'), findsNothing);
  });

  testWidgets('a term opens its page under the name Term II with its year', (t) async {
    final s = yearsSchool(await memorySchool(test: false));
    await pumpPage(t, s, const AcademicsScreen(), size: const Size(390, 2000));
    await t.tap(find.text('Term II'));
    await t.pumpAndSettle();
    expect(find.byType(TermPage), findsOneWidget);
    expect(find.text('Term II $y'), findsWidgets);
    expect(find.textContaining('Current term'), findsOneWidget);
  });

  test('a term is over, current or ahead by its dates alone, and the edges count as current', () {
    final year = YearRow('a', '2027', 2027, 100, 400, real: true);
    final term = YearTerm('t', 1, 200, 300, year);
    expect(term.when(199), When.ahead);
    expect(term.when(200), When.current);
    expect(term.when(300), When.current);
    expect(term.when(301), When.over);
    year.terms.add(term);
    expect(year.current(250), isTrue);
    expect(year.current(350), isTrue, reason: 'between its terms the year is still the current one');
    expect(year.current(401), isFalse);
    expect(year.currentTerm(350), isNull, reason: 'in a holiday no term is current');
    expect(term.title, 'Term I 2027');
  });
}
