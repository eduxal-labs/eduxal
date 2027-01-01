// The exam types on the pages: the choice of type, a consolidated exam and a year average made from other exams (weights, missing marks, circles, counting twice), the marks and
// what is behind each, typing the school's own, a supplementary exam with its list, the lists of exams with their type, what depends on an exam, and the report card.

import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/exams/auto_exam.dart';
import 'package:eduxal_school/exams/blend_page.dart';
import 'package:eduxal_school/exams/blend_setup.dart';
import 'package:eduxal_school/exams/exam_data.dart';
import 'package:eduxal_school/exams/kept_page.dart';
import 'package:eduxal_school/exams/new_exam.dart';
import 'package:eduxal_school/exams/report_parts.dart';
import 'package:eduxal_school/exams/plan.dart';
import 'package:eduxal_school/exams/steps_page.dart';
import 'package:eduxal_school/exams/supp_setup.dart';
import 'package:eduxal_school/exams/types_data.dart';
import 'package:eduxal_school/screens/children_screens.dart' as child;
import 'package:eduxal_school/screens/office_exams.dart' show ExamsArea, ExamsPart;
import 'package:eduxal_core/eduxal_core.dart' show Tip;
import 'package:eduxal_school/ui/filters.dart' show FilterState;
import 'package:eduxal_school/ui/kit.dart' show Item, forgetOpenDialogs;
import 'package:eduxal_school/ui/scope.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/page_name.dart';

import '../support/grants.dart';
import '../support/harness.dart';
import 'exam_school.dart';
import 'kit.dart';
import 'types_kit.dart';

Finder _field(String key) => find.descendant(of: find.byKey(ValueKey<String>(key)), matching: find.byType(EditableText));

String _hex(Object? b) => hexOf(b);

Map<String, Object?> _mark(SchoolCtx s, String exam, int kid, TypesSchool t, Object subject) => s.db.first('SELECT * FROM exam_marks WHERE exam = ? AND student = ? AND subject = ?', [bytesOf(exam), t.kid(kid), subject])!;

void main() {
  changingASource();
  rightsAndPlans();
  setUp(() {
    FilterState.forgetAll();
    forgetOpenDialogs();
  });
  testWidgets('a new exam asks who makes it, then what kind it is: four choices that each say what they are', (t) async {
    final (s, _) = await examSchool();
    await pumpPage(t, s, NewExamPage(term: hx(X.term), termName: 'Term 1'));
    await t.tap(find.text('The app makes it'));
    await t.pumpAndSettle();
    expect(find.text('What kind of exam is it?'), findsOneWidget);
    for (final type in [typeWritten, typeConsolidated, typeSupplementary, typeYear]) {
      expect(find.text(typeName(type)), findsOneWidget);
      expect(find.text(typeLine(type)), findsOneWidget);
    }
    await t.tap(find.text('Written test'));
    await t.pumpAndSettle();
    expect(find.byType(ExamStepsPage), findsOneWidget, reason: 'a written test the app makes is the steps it always was');
    // each type opens its own pages, for both kinds
    for (final (kind, type, title) in [
      (kindKept, typeConsolidated, 'New consolidated exam'),
      (kindAutomatic, typeConsolidated, 'New consolidated exam'),
      (kindKept, typeYear, 'New year average'),
      (kindAutomatic, typeYear, 'New year average'),
      (kindKept, typeSupplementary, 'New supplementary exam'),
      (kindAutomatic, typeSupplementary, 'New supplementary exam'),
    ]) {
      await t.pumpWidget(const SizedBox());
      await pumpPage(t, s, NewExamTypePage(term: hx(X.term), termName: 'Term 1', kind: kind));
      await t.tap(find.text(typeName(type)));
      await t.pumpAndSettle();
      expect(pageNamed(title), findsWidgets, reason: '$type, kind $kind');
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 8));
    }
  });

  testWidgets('a consolidated exam: pick the exams, equal weights at first, then 20, 30 and 50 percent; the marks are worked out at once', (t) async {
    final x = await typesSchool();
    await pumpPage(t, x.s, BlendSetupPage(term: hx(X.term), termName: 'Term 1'), size: const Size(390, 2400));
    expect(pageNamed('New consolidated exam'), findsOneWidget);
    expect(find.text('Nothing is sat in this exam, so it has no papers, dates or exam timetable.'), findsOneWidget);
    await t.enterText(find.byType(EditableText).first, 'Term 1 result');
    for (final n in ['Opener', 'Mid term', 'End term']) {
      await t.tap(find.text(n));
      await t.pump();
    }
    expect(find.text('Together 100%.'), findsOneWidget);
    expect((t.widget<EditableText>(_field('weight-${x.openerHex}')).controller.text), '33.34');
    expect((t.widget<EditableText>(_field('weight-${x.midHex}')).controller.text), '33.33');
    // 20 + 30 + 40 does not add up
    await t.enterText(_field('weight-${x.openerHex}'), '20');
    await t.enterText(_field('weight-${x.midHex}'), '30');
    await t.enterText(_field('weight-${x.endHex}'), '40');
    await t.pump();
    expect(find.textContaining('Together 90%'), findsOneWidget);
    await t.tap(find.text('Create'));
    await t.pumpAndSettle();
    expect(find.textContaining('must add up to 100%'), findsWidgets);
    expect(queued(x.s.db), isEmpty, reason: 'nothing was sent');
    await t.enterText(_field('weight-${x.endHex}'), '50');
    await t.pump();
    await t.tap(find.text('Create'));
    await t.pumpAndSettle();
    expect(queued(x.s.db).map((q) => q.$1), ['exam_work.start', 'exam_work.sources']);
    final e = x.s.db.first('SELECT * FROM exams WHERE name = ?', ['Term 1 result'])!;
    expect((e['type'], e['kind'], e['status']), (typeConsolidated, kindAutomatic, 3));
    final id = _hex(e['id']);
    expect(sourcesOf(x.s.db, id).map((s) => s.weight), [2000, 3000, 5000]);
    // 20/30/50 of the opener, mid term and end term: (8000*2000 + 7000*3000 + 7500*5000) / 10000 = 7450; 5300; and 8625 where the opener has no mark, scaled; 2500 from the end alone
    expect([for (var i = 0; i < 4; i++) _mark(x.s, id, i, t_(x), X.maths4)['mark']], [7450, 5300, 8625, 2500]);
    expect(_mark(x.s, id, 2, t_(x), X.maths4)['flags'], flagScaled);
    expect(find.byType(BlendExamPage), findsOneWidget, reason: 'the new exam opens on its page');
    await t.pump(const Duration(seconds: 8));
  });

  testWidgets('a year average begins with the exam of each term that counts, and an exam of another year cannot be chosen', (t) async {
    final x = await typesSchool();
    final t2 = nextId(), t3 = nextId();
    final year = DateTime.now().year;
    insertRow(x.s.db, 'terms', {'id': t2, 'year': year, 'number': 2, 'name': 'Term 2', 'starts': 1, 'ends': 2, 'created': 1});
    insertRow(x.s.db, 'terms', {'id': t3, 'year': year + 1, 'number': 1, 'name': 'Next year', 'starts': 1, 'ends': 2, 'created': 1});
    final cons = blendExam(x, 'Term 1 result');
    final e2 = writtenExam(x.s.db, 'End 2', {0: {'maths': 7000}}, x.who, term: t2, starts: 50);
    writtenExam(x.s.db, 'Later year', {0: {'maths': 7000}}, x.who, term: t3, starts: 60);
    x.s.db.touch({'terms'});
    await pumpPage(t, x.s, BlendSetupPage(term: _hex(t2), termName: 'Term 2', type: typeYear), size: const Size(390, 2400));
    expect(pageNamed('New year average'), findsOneWidget);
    expect(find.text('Later year'), findsNothing);
    expect((t.widget<EditableText>(_field('weight-${_hex(cons)}')).controller.text), '50');
    expect(_field('weight-${_hex(e2)}'), findsOneWidget);
    expect(find.textContaining('Term 1'), findsWidgets);
    // the consolidated exam of Term 1 stands for the term, not the three exams it is made of
    expect(_field('weight-${x.openerHex}'), findsNothing);
    await t.pump(const Duration(seconds: 8));
  });

  testWidgets('what counts a source twice is said, and goes on only when the school says so', (t) async {
    final x = await typesSchool();
    final cons = blendExam(x, 'Term 1 result');
    await pumpPage(t, x.s, BlendSetupPage(term: hx(X.term), termName: 'Term 1'), size: const Size(390, 2400));
    await t.enterText(find.byType(EditableText).first, 'Twice');
    await t.tap(find.text('Term 1 result'));
    await t.pump();
    await t.tap(find.text('Opener'));
    await t.pump();
    expect(find.textContaining('Opener would be counted twice'), findsOneWidget);
    expect(find.text('Count it twice anyway'), findsOneWidget);
    await t.tap(find.text('Create'));
    await t.pumpAndSettle();
    expect(queued(x.s.db), isEmpty);
    expect(find.textContaining('Switch on "Count it twice anyway"'), findsOneWidget);
    await t.tap(find.text('Count it twice anyway'));
    await t.pump();
    await t.tap(find.text('Create'));
    await t.pumpAndSettle();
    expect(queued(x.s.db).map((q) => q.$1), ['exam_work.start', 'exam_work.sources']);
    expect(ruleOf(x.s.db, _hex(x.s.db.first('SELECT id FROM exams WHERE name = ?', ['Twice'])!['id']))!.agreed, isTrue);
    expect(cons.isNotEmpty, isTrue);
    await t.pump(const Duration(seconds: 8));
  });

  testWidgets('a consolidated exam cannot be made of an exam built on it, and exams of different years or curricula are not offered together', (t) async {
    final x = await typesSchool();
    final cons = blendExam(x, 'Term 1 result');
    final top = nextId();
    insertRow(x.s.db, 'exams', {'id': top, 'name': 'On top', 'term': X.term, 'starts': 1, 'ends': 2, 'status': 3, 'staff': X.office, 'created': 1, 'updated': 1, 'kind': 1, 'type': 2});
    insertRow(x.s.db, 'exam_rules', {'exam': top, 'type': 2, 'staff': X.office, 'created': 1, 'updated': 1});
    insertRow(x.s.db, 'exam_sources', {'exam': top, 'source': cons, 'weight': 5000, 'position': 0});
    insertRow(x.s.db, 'exam_sources', {'exam': top, 'source': x.end, 'weight': 5000, 'position': 1});
    x.s.db.touch({'exams', 'exam_rules', 'exam_sources'});
    // changing the first one: the exam built on it is not offered, so no circle can be made
    await pumpPage(t, x.s, BlendSetupPage(exam: _hex(cons)), size: const Size(390, 2400));
    expect(find.text('On top'), findsNothing);
    expect(find.text('Opener'), findsWidgets);
    await t.pump(const Duration(seconds: 8));
  });

  testWidgets('the page of a consolidated exam: what it is made of, how many marks, the marks by class with what is behind each; an automatic one is not typed in', (t) async {
    final x = await typesSchool();
    final cons = _hex(blendExam(x, 'Term 1 result'));
    localWork(x, cons, kept: false);
    await pumpPage(t, x.s, BlendExamPage(exam: cons), size: const Size(390, 1900));
    expect(find.text('Consolidated exam · Term 1'), findsOneWidget);
    expect(find.text('Follows its exams'), findsOneWidget);
    expect(find.text('20%'), findsOneWidget);
    expect(find.text('30%'), findsOneWidget);
    expect(find.text('50%'), findsOneWidget);
    expect(find.textContaining('The app works out every mark from the exams you choose'), findsOneWidget);
    expect(find.text('Paste or import'), findsNothing, reason: 'the app works the marks out');
    await t.tap(find.text('See marks'));
    await t.pumpAndSettle();
    expect(find.text('74.5%'), findsOneWidget);
    expect(find.text('53%'), findsOneWidget);
    expect(find.text('86.3%'), findsOneWidget);
    expect(find.text('scaled'), findsWidgets);
    await t.tap(find.bySemanticsLabel(RegExp('Blue Kid 1, Mathematics: 74.5%')));
    await t.pumpAndSettle();
    expect(find.text('Made of'), findsOneWidget);
    expect(find.textContaining('Opener: 80% × 20%'), findsNothing);
    expect(find.text('80% × 20%'), findsOneWidget);
    expect(find.text('70% × 30%'), findsOneWidget);
    expect(find.text('75% × 50%'), findsOneWidget);
    expect(find.byKey(const ValueKey('own-mark')), findsNothing, reason: 'an automatic exam has no mark to type');
    await t.pump(const Duration(seconds: 8));
  });

  testWidgets('record keeping: the school types its own mark, the page keeps what the exams give beside it and who changed it; taking it back lets the worked out one count', (t) async {
    final x = await typesSchool();
    final cons = _hex(blendExam(x, 'Term 1 kept', kind: kindKept));
    localWork(x, cons, kept: true);
    await pumpPage(t, x.s, BlendMarksPage(exam: cons, stream: hx(X.blue)), size: const Size(500, 1200));
    expect(find.text('74.5%'), findsOneWidget);
    await t.tap(find.bySemanticsLabel(RegExp('Blue Kid 1, Mathematics: 74.5%')));
    await t.pumpAndSettle();
    await t.enterText(_field('own-mark'), '82');
    await t.tap(find.text('Save my mark'));
    await t.pumpAndSettle();
    expect(queued(x.s.db).map((q) => q.$1), ['exam_work.mark']);
    var m = _mark(x.s, cons, 0, x, X.maths4);
    await t.pump(const Duration(seconds: 6));
    expect((m['mark'], m['worked'], m['changed']), (8200, 7450, 1));
    expect(m['staff'], x.s.meBytes);
    await t.tap(find.bySemanticsLabel(RegExp('Blue Kid 1, Mathematics: 82%')));
    await t.pumpAndSettle();
    expect(find.text('The exams give'), findsOneWidget);
    expect(find.text('74.5%'), findsWidgets);
    expect(find.textContaining('Changed by'), findsOneWidget);
    await t.ensureVisible(find.text('Use what the exams give'));
    await t.pumpAndSettle();
    await t.tap(find.text('Use what the exams give'));
    await t.pumpAndSettle();
    m = _mark(x.s, cons, 0, x, X.maths4);
    expect((m['mark'], m['changed']), (7450, 0));
    expect(queued(x.s.db).map((q) => q.$1), ['exam_work.mark', 'exam_work.mark']);
    await t.pump(const Duration(seconds: 8));
  });

  testWidgets('somebody who may only look sees the marks and the parts, with nothing to change', (t) async {
    final x = await typesSchool();
    final cons = _hex(blendExam(x, 'Term 1 kept', kind: kindKept));
    localWork(x, cons, kept: true);
    final look = holding(x.s, [('exams', 'list', null), ('exam_marks', 'view', null)]);
    await pumpPage(t, look, BlendExamPage(exam: cons), size: const Size(390, 1900));
    expect(find.text('See marks'), findsOneWidget);
    for (final w in ['Paste or import', 'Set up', 'Finish', 'Delete', 'Work out again']) {
      expect(find.text(w), findsNothing, reason: w);
    }
    await t.tap(find.text('See marks'));
    await t.pumpAndSettle();
    await t.tap(find.bySemanticsLabel(RegExp('Blue Kid 1, Mathematics: 74.5%')));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('own-mark')), findsNothing);
    expect(find.text('Save my mark'), findsNothing);
    await t.pump(const Duration(seconds: 8));
  });

  testWidgets('a published exam keeps its marks: the page says how many differ from the exams now, and works them out again when asked', (t) async {
    final x = await typesSchool();
    final cons = _hex(blendExam(x, 'Term 1 result', status: 4));
    localWork(x, cons, kept: false);
    // the end term mark of Blue 1 changes after the exam was finished: what the exams give moves, the mark stays
    x.s.db.execute('UPDATE exam_marks SET worked = 8300 WHERE exam = ? AND student = ? AND subject = ?', [bytesOf(cons), x.kid(0), X.maths4]);
    x.s.db.touch({'exam_marks'});
    await pumpPage(t, x.s, BlendExamPage(exam: cons), size: const Size(390, 1900));
    expect(find.textContaining('1 mark in the exams has changed since this was finished'), findsOneWidget);
    await t.tap(find.text('Work out again'));
    await t.pumpAndSettle();
    await t.tap(find.text('Work out again').last);
    await t.pumpAndSettle();
    expect(queued(x.s.db).map((q) => q.$1), ['exam_work.rework']);
    expect(_mark(x.s, cons, 0, x, X.maths4)['mark'], 8300);
    await t.pump(const Duration(seconds: 8));
  });

  testWidgets('an exam others are built on says so on its page, and cannot be deleted without being taken out of them', (t) async {
    final x = await typesSchool();
    final cons = _hex(blendExam(x, 'Term 1 result'));
    await pumpPage(t, x.s, KeptExamPage(exam: x.midHex), size: const Size(390, 1900));
    expect(find.text('USED BY'), findsOneWidget);
    expect(find.text('Term 1 result'), findsOneWidget);
    expect(find.textContaining('follows this change'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    // a consolidated exam that something is built on cannot be deleted either
    final top = nextId();
    insertRow(x.s.db, 'exams', {'id': top, 'name': 'On top', 'term': X.term, 'starts': 1, 'ends': 2, 'status': 3, 'staff': X.office, 'created': 1, 'updated': 1, 'kind': 1, 'type': 2});
    insertRow(x.s.db, 'exam_rules', {'exam': top, 'type': 2, 'staff': X.office, 'created': 1, 'updated': 1});
    insertRow(x.s.db, 'exam_sources', {'exam': top, 'source': bytesOf(cons), 'weight': 5000, 'position': 0});
    x.s.db.touch({'exams', 'exam_rules', 'exam_sources'});
    await pumpPage(t, x.s, BlendExamPage(exam: cons), size: const Size(390, 1900));
    await t.tap(find.text('Delete'));
    await t.pumpAndSettle();
    expect(find.text('It cannot be deleted'), findsOneWidget);
    expect(find.textContaining('On top'), findsWidgets);
    expect(queued(x.s.db), isEmpty);
    await t.pump(const Duration(seconds: 8));
  });

  testWidgets('the list of exams shows each exam with its type, and can be filtered by it', (t) async {
    final x = await typesSchool();
    blendExam(x, 'Term 1 result');
    blendExam(x, 'Year', type: typeYear);
    final supp = nextId();
    insertRow(x.s.db, 'exams', {'id': supp, 'name': 'Retake', 'term': X.term, 'starts': 40, 'ends': 41, 'status': 3, 'staff': X.office, 'created': 1, 'updated': 1, 'kind': 2, 'type': 3});
    x.s.db.touch({'exams'});
    await pumpPage(t, x.s, const ExamsArea(part: ExamsPart.exams), size: const Size(1280, 900));
    expect(find.textContaining('Written test'), findsWidgets);
    expect(find.textContaining('Consolidated exam · worked out by the app'), findsOneWidget);
    expect(find.textContaining('Year average · worked out by the app'), findsOneWidget);
    expect(find.textContaining('Supplementary exam'), findsOneWidget);
    expect(find.text('Follows its exams'), findsNWidgets(2));
    FilterState.of('exams').set('type', '$typeYear');
    await t.pumpAndSettle();
    expect(find.text('Year'), findsOneWidget);
    expect(find.text('Term 1 result'), findsNothing);
    expect(find.text('Opener'), findsNothing);
    await t.pump(const Duration(seconds: 8));
  });

  testWidgets('a report card names its type and shows how each mark was worked out', (t) async {
    final x = await typesSchool();
    final cons = _hex(blendExam(x, 'Term 1 result'));
    localWork(x, cons, kept: false);
    final r = nextId();
    insertRow(x.s.db, 'reports', {'id': r, 'student': x.kid(0), 'term': X.term, 'exam': bytesOf(cons), 'stream': X.blue, 'mean': 7375, 'status': 1, 'published': 5, 'updated': 5});
    insertRow(x.s.db, 'lines', {'report': r, 'subject': X.maths4, 'score': 7450});
    insertRow(x.s.db, 'lines', {'report': r, 'subject': X.english4, 'score': 7300});
    x.s.db.touch({'reports', 'lines'});
    await pumpPage(t, x.s, child.ReportPage(kid: _hex(x.kid(0))), size: const Size(390, 2000));
    expect(find.textContaining('Consolidated exam · Blue Kid 1'), findsOneWidget);
    expect(find.text('Made of Opener (20%), Mid term (30%), End term (50%).'), findsOneWidget);
    expect(find.text('HOW THE MARKS WERE WORKED OUT'), findsOneWidget);
    expect(find.textContaining('Opener: 80% × 20%'), findsOneWidget);
    expect(find.textContaining('End term: 75% × 50%'), findsOneWidget);
    final parts = cardParts(x.s.db, exam: cons, student: _hex(x.kid(0)), type: typeConsolidated, subjects: [(_hex(X.maths4), 'Mathematics')]);
    expect(parts.single.lines.length, 3);
    await t.pump(const Duration(seconds: 8));
  });

  testWidgets('a supplementary exam: the app proposes who sits it, the school changes the list, only those are in the fill table, and it counts as the school chose', (t) async {
    final x = await typesSchool();
    final db = x.s.db;
    // Blue 3 was absent in the End term maths; Blue 4 got 25%; Blue 2 (50%) is not under the mark
    final pm = nextId();
    insertRow(db, 'papers', {'id': pm, 'exam': x.end, 'grade': X.form4, 'subject': X.maths4, 'marks': 100});
    insertRow(db, 'exam_entries', {'student': x.kid(4), 'paper': pm, 'absent': 1, 'staff': X.office, 'at': 1, 'changes': 1});
    db.touch({'papers', 'exam_entries'});
    await pumpPage(t, x.s, SuppSetupPage(term: hx(X.term), termName: 'Term 1', kind: kindKept), size: const Size(390, 3000));
    expect(pageNamed('New supplementary exam'), findsOneWidget);
    await t.enterText(find.byType(EditableText).first, 'End term retake');
    await t.tap(find.text('Choose the exam'));
    await t.pumpAndSettle();
    await t.tap(find.text('End term').last);
    await t.pumpAndSettle();
    // proposed: Blue 5 (absent), Blue 4 (25%) and the ones with no mark in Mathematics of a finished exam are not (this exam is still open)
    expect(find.text('Blue Kid 5'), findsOneWidget);
    expect(find.text('Blue Kid 4'), findsOneWidget);
    expect(find.text('Blue Kid 2'), findsNothing);
    expect(find.textContaining('Was absent'), findsOneWidget);
    expect(find.textContaining('Below 50%'), findsWidgets);
    // the school takes Blue 5 off and adds Blue 2
    await t.tap(find.descendant(of: find.ancestor(of: find.text('Blue Kid 5'), matching: find.byType(Item)), matching: find.byType(Tip)));
    await t.pump();
    expect(find.text('Blue Kid 5'), findsNothing);
    await t.tap(find.text('Create'));
    await t.pumpAndSettle();
    expect(queued(db).map((q) => q.$1), ['exam_work.start', 'exam_work.extra', 'exam_work.papers']);
    final e = db.first('SELECT * FROM exams WHERE name = ?', ['End term retake'])!;
    expect((e['type'], e['kind'], e['status']), (typeSupplementary, kindKept, 3));
    final id = _hex(e['id']);
    final rule = ruleOf(db, id)!;
    expect((rule.base, rule.count, rule.below), (x.endHex, countBetter, 5000));
    expect(examTakers(db, id).map((k) => k.student), [_hex(x.kid(3))]);
    expect(db.count('SELECT count(*) FROM papers WHERE exam = ?', [e['id']]), 1);
    expect(find.byType(KeptExamPage), findsOneWidget);
    expect(find.text('A SECOND CHANCE'), findsOneWidget);
    expect(find.textContaining('The better of the two marks counts'), findsOneWidget);
    expect(find.textContaining('1 student and subject on the list'), findsOneWidget);
    // the table of what is in only has the one who sits: 0 of 1 for Blue and nothing for the rest
    expect(find.text('0/1'), findsOneWidget);
    expect(find.text('0/6'), findsNothing);
    await t.pump(const Duration(seconds: 8));
  });

  testWidgets('a supplementary exam the app makes goes on in steps with no step for the grades, only for the students on its list', (t) async {
    final x = await typesSchool();
    final db = x.s.db;
    final supp = nextId();
    insertRow(db, 'exams', {'id': supp, 'name': 'Retake', 'term': X.term, 'starts': 1, 'ends': 2, 'status': 0, 'staff': X.office, 'created': 1, 'updated': 1, 'kind': 1, 'type': 3});
    insertRow(db, 'exam_setups', {'exam': supp, 'kind': 1, 'step': 0, 'staff': X.office, 'created': 1, 'updated': 1});
    insertRow(db, 'exam_rules', {'exam': supp, 'type': 3, 'base': x.end, 'count': 1, 'below': 5000, 'cap': 5000, 'staff': X.office, 'created': 1, 'updated': 1});
    insertRow(db, 'exam_takers', {'exam': supp, 'student': x.kid(3), 'subject': X.maths4, 'why': 2, 'staff': X.office, 'created': 1});
    db.touch({'exams', 'exam_setups', 'exam_rules', 'exam_takers'});
    await pumpPage(t, x.s, ExamStepsPage(exam: _hex(supp)), size: const Size(1280, 900));
    expect(find.textContaining('Step 1 of 7'), findsOneWidget);
    expect(find.textContaining('Grades'), findsNothing, reason: 'the grades are those of the exam it is a second chance for');
    expect(find.textContaining('Subjects and papers'), findsWidgets);
    await t.tap(find.textContaining('Subjects and papers').first);
    await t.pumpAndSettle();
    expect(find.text('Mathematics'), findsWidgets);
    expect(find.text('English'), findsNothing, reason: 'nobody sits English');
    await t.pump(const Duration(seconds: 8));
  });

  testWidgets('the automatic supplementary exam is placed in the exam timetable for its list only', (t) async {
    final x = await typesSchool();
    final db = x.s.db;
    final supp = nextId();
    insertRow(db, 'exams', {'id': supp, 'name': 'Retake', 'term': X.term, 'starts': 1, 'ends': 2, 'status': 0, 'staff': X.office, 'created': 1, 'updated': 1, 'kind': 1, 'type': 3});
    insertRow(db, 'exam_setups', {'exam': supp, 'kind': 1, 'step': 0, 'staff': X.office, 'created': 1, 'updated': 1});
    insertRow(db, 'exam_rules', {'exam': supp, 'type': 3, 'base': x.end, 'count': 1, 'below': 5000, 'cap': 5000, 'staff': X.office, 'created': 1, 'updated': 1});
    insertRow(db, 'exam_takers', {'exam': supp, 'student': x.kid(3), 'subject': X.maths4, 'why': 2, 'staff': X.office, 'created': 1});
    insertRow(db, 'exam_takers', {'exam': supp, 'student': x.kid(1), 'subject': X.maths4, 'why': 3, 'staff': X.office, 'created': 1});
    db.touch({'exams', 'exam_setups', 'exam_rules', 'exam_takers'});
    await pumpPage(t, x.s, AutoExamPage(exam: _hex(supp)), size: const Size(1280, 900));
    expect(find.text('Supplementary exam'), findsWidgets);
    expect(find.textContaining('only for the students on the list'), findsOneWidget);
    expect(find.text('A SECOND CHANCE'), findsOneWidget);
    await t.pump(const Duration(seconds: 8));
  });
}

void changingASource() {
  testWidgets('typing a result of an exam others are built on says what depends on it before it is sent', (t) async {
    final (s, _) = await examSchool();
    final exam = keptExam(s.db);
    final top = nextId();
    insertRow(s.db, 'exams', {'id': top, 'name': 'Term result', 'term': X.term, 'starts': 1, 'ends': 2, 'status': 3, 'staff': X.office, 'created': 1, 'updated': 1, 'kind': 1, 'type': 2});
    insertRow(s.db, 'exam_rules', {'exam': top, 'type': 2, 'staff': X.office, 'created': 1, 'updated': 1});
    insertRow(s.db, 'exam_sources', {'exam': top, 'source': bytesOf(exam), 'weight': 5000, 'position': 0});
    s.db.touch({'exams', 'exam_rules', 'exam_sources'});
    await pumpPage(t, s, KeptResultsPage(exam: exam, stream: hx(X.blue)), size: const Size(390, 900));
    await t.tap(find.bySemanticsLabel(RegExp('Blue Kid 5, English')));
    await t.pump();
    await t.enterText(find.byType(EditableText).last, '48');
    await t.testTextInput.receiveAction(TextInputAction.next);
    await t.pump();
    await t.tap(find.text('Save 1 change'));
    await t.pumpAndSettle();
    expect(find.text('Other exams use this one'), findsOneWidget);
    expect(find.textContaining('Term result (consolidated exam)'), findsOneWidget);
    expect(find.textContaining('follows this change'), findsOneWidget);
    expect(queued(s.db), isEmpty, reason: 'nothing is sent before the person agrees');
    await t.tap(find.text('Do not save yet'));
    await t.pumpAndSettle();
    expect(queued(s.db), isEmpty);
    await t.tap(find.text('Save 1 change'));
    await t.pumpAndSettle();
    await t.tap(find.text('Save').last);
    await t.pumpAndSettle();
    expect(queued(s.db).map((q) => q.$1), ['exam_work.enter']);
    await t.pump(const Duration(seconds: 8));
  });
}

void rightsAndPlans() {
  testWidgets('only the kinds of exam a person may make are offered: a written test to whoever may start an exam, the others where they hold the rights', (t) async {
    final (s, _) = await examSchool();
    final old = holding(s, [('exam_work', 'start', null)]);
    await pumpPage(t, old, NewExamTypePage(term: hx(X.term), termName: 'Term 1', kind: kindKept));
    expect(find.text('Written test'), findsOneWidget);
    for (final type in [typeConsolidated, typeSupplementary, typeYear]) {
      expect(find.text(typeName(type)), findsNothing, reason: typeName(type));
    }
    await t.pumpWidget(const SizedBox());
    final some = holding(s, [('exam_work', 'start', null), ('exam_work', 'sources', null)]);
    await pumpPage(t, some, NewExamTypePage(term: hx(X.term), termName: 'Term 1', kind: kindKept));
    expect(find.text('Consolidated exam'), findsOneWidget);
    expect(find.text('Year average'), findsOneWidget);
    expect(find.text('Supplementary exam'), findsNothing);
    await t.pump(const Duration(seconds: 3));
  });

  testWidgets('the exam timetable of a supplementary exam holds only the students on its list', (t) async {
    final x = await typesSchool();
    final db = x.s.db;
    final supp = nextId();
    insertRow(db, 'exams', {'id': supp, 'name': 'Retake', 'term': X.term, 'starts': 1, 'ends': 2, 'status': 0, 'staff': X.office, 'created': 1, 'updated': 1, 'kind': 1, 'type': 3});
    insertRow(db, 'exam_rules', {'exam': supp, 'type': 3, 'base': x.end, 'count': 1, 'below': 5000, 'cap': 5000, 'staff': X.office, 'created': 1, 'updated': 1});
    insertRow(db, 'exam_takers', {'exam': supp, 'student': x.kid(3), 'subject': X.maths4, 'why': 2, 'staff': X.office, 'created': 1});
    insertRow(db, 'exam_takers', {'exam': supp, 'student': x.kid(1), 'subject': X.maths4, 'why': 3, 'staff': X.office, 'created': 1});
    db.touch({'exams', 'exam_rules', 'exam_takers'});
    final plan = suppPlan(db, _hex(supp), termNumber: 1);
    expect(plan.suppExam, _hex(supp));
    expect(plan.grades, [_hex(X.form4)], reason: 'the grade of the students on the list');
    expect([for (final s in plan.subjects[_hex(X.form4)]!) s.name], ['Mathematics'], reason: 'only the subject somebody sits');
    expect(plan.leftOut, contains(_hex(X.green)), reason: 'a class with nobody on the list does not sit');
    final input = buildInput(db, plan, starts: DateTime.utc(2027, 2, 1).millisecondsSinceEpoch, ends: DateTime.utc(2027, 2, 12).millisecondsSinceEpoch);
    expect(input.papers.length, 1);
    expect(input.papers.single.students, {_hex(x.kid(3)), _hex(x.kid(1))}, reason: 'two students, not the class');
    expect(input.classes.map((c) => c.id), [_hex(X.blue)]);
    // the same plan, kept and read again, still says whose exam it is
    expect(ExamPlan.decode(plan.encode()).suppExam, _hex(supp));
  });
}

/// The marks the device works out when the exam is made (the school's replace them): done here from the rows in the school.
void localWork(TypesSchool x, String exam, {required bool kept}) {
  final db = x.s.db;
  final r = ruleOf(db, exam)!;
  final now = DateTime.now().millisecondsSinceEpoch;
  for (final e in blendMarks(db, sourcesOf(db, exam), missing: r.missing, least: r.least).entries) {
    final p = e.key.split('|');
    insertRow(db, 'exam_marks', {
      'exam': bytesOf(exam),
      'student': bytesOf(p[0]),
      'subject': bytesOf(p[1]),
      'mark': e.value.worked,
      'worked': e.value.worked,
      'parts': '[${[for (final q in e.value.parts) '["${q.source}",${q.mark},${q.weight},null]'].join(',')}]',
      'flags': e.value.flags,
      'changed': 0,
      'changes': 0,
      'updated': now,
    });
  }
  db.touch({'exam_marks'});
}

TypesSchool t_(TypesSchool x) => x;
