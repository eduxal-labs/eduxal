// The question papers of an exam: marks exactly as set, a spread over topics and levels, no question twice in the exam (not across papers, not across
// versions), the same papers for the same input; made from what each paper covers, checked and accepted before they are printed; the PDF has the QR codes.
import 'dart:typed_data';
import 'dart:ui' show Size;

import 'package:eduxal_core/content.dart';
import 'package:eduxal_school/content/store.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/exams/exam_compose.dart';
import 'package:eduxal_school/exams/exam_data.dart';
import 'package:eduxal_school/exams/exam_papers.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/harness.dart';
import 'exam_school.dart';
import 'kit.dart';

String qid(int i) => '6763a1f0a1b2c3d4e5f6${(0x100 + i).toRadixString(16).padLeft(4, '0')}';
const ver = '6763a1f0a1b2c3d4e5f6aa01';

/// A bank: every topic has 14 questions of 1 to 5 marks at the three levels. The ids are made from the topic so that they never meet.
class Bank extends ContentStore {
  Bank() : super('s');
  static int base(String topic) => (int.parse(topic.substring(20), radix: 16) & 0xff) * 100;
  @override
  Future<TopicContent> topic(String topic) async => TopicContent(const [], [for (var i = 0; i < 90; i++) Published(id: qid(base(topic) + i), version: ver, marks: 1 + i % 5, difficulty: i % 3, lesson: i % 2 == 0 ? hexOf(X.lessonA1) : hexOf(X.lessonA2))]);
  @override
  Future<Question> question(String id, String version) async => Question.of({
    'stem': 'Question ${id.substring(20)}: work it out',
    'parts': [
      {'text': 'Part', 'marks': 1 + (int.parse(id.substring(20), radix: 16) - 0x100) % 5, 'answer': 'answer', 'rubric': [{'marks': 1, 'point': 'point'}]},
    ],
  });
  @override
  Future<Uint8List?> media(String lesson, String media) async => null;
}

void main() {
  List<Q> pool(int topics, {int per = 14, String prefix = 't'}) => [
    for (var t = 0; t < topics; t++)
      for (var i = 0; i < per; i++) Q(id: qid(t * 100 + i + (prefix == 'u' ? 5000 : 0)), version: ver, marks: 1 + i % 5, difficulty: i % 3, topic: '$prefix$t'),
  ];

  test('the marks add up to exactly what the paper is out of, whatever the marks', () {
    for (final marks in [10, 20, 25, 40, 50, 60, 100]) {
      final c = composePaper(pool: pool(4), marks: marks, versions: 1, used: {});
      expect(c.versions.single.marks, marks, reason: '$marks');
      expect(c.exact, isTrue);
      expect(c.words, isEmpty);
    }
  });

  test('a spread over the topics and over the levels', () {
    final c = composePaper(pool: pool(4), marks: 60, versions: 1, used: {});
    final s = spread(c.versions.single);
    expect(s.topics.length, 4, reason: 'every topic has questions on the paper');
    final most = s.topics.values.reduce((a, b) => a > b ? a : b), least = s.topics.values.reduce((a, b) => a < b ? a : b);
    expect(most - least, lessThanOrEqualTo(12));
    expect(s.levels.every((n) => n > 0), isTrue, reason: 'easy, medium and hard are all met: ${s.levels}');
  });

  test('no question is used twice in the exam: not in another paper and not in another version', () {
    final used = <String>{};
    final seen = <String>{};
    for (var paper = 0; paper < 3; paper++) {
      final c = composePaper(pool: pool(3, per: 30), marks: 30, versions: 2, used: used, seed: paper + 1);
      for (final v in c.versions) {
        for (final q in v.questions) {
          expect(seen.add(q.id), isTrue, reason: 'question used twice');
        }
      }
    }
    expect(seen, used);
  });

  test('the same input gives the same papers; a pool that is too small is said', () {
    List<String> ids(int seed) => [for (final q in composePaper(pool: pool(3), marks: 30, versions: 1, used: {}, seed: seed).versions.single.questions) q.id];
    expect(ids(1), ids(1));
    expect(ids(1), isNot(ids(2)));
    final small = composePaper(pool: pool(1, per: 3), marks: 100, versions: 2, used: {}, name: 'Form 4 Maths');
    expect(small.exact, isFalse);
    expect(small.words.first, contains('Form 4 Maths'));
    expect(small.words.length, 2, reason: 'the second version has nothing left: ${small.words}');
  });

  testWidgets('papers made from what each covers, checked, accepted, and printed with codes', (t) async {
    final saved = contentStoreFor;
    contentStoreFor = (_) => Bank();
    addTearDown(() => contentStoreFor = saved);
    final (s, who) = await examSchool();
    final exam = await autoExam(s);
    // two papers of Form 4 cover the same topic: no question may be on both
    final said = await t.runAsync(() => makeExamPapers(s, exam, versions: 2));
    expect(said!.every((w) => w.contains('covers nothing')), isTrue, reason: '$said');
    final papers = [for (final p in examPapers(s.db, exam)) if (versionsOfPaper(s.db, p.id).lists.isNotEmpty) p];
    expect(papers.length, 4, reason: 'Mathematics and Science of both grades... those that cover something');
    final used = <String>{};
    for (final p in papers) {
      final v = versionsOfPaper(s.db, p.id);
      expect(v.lists.length, 2, reason: p.title);
      expect(v.students.length, s.db.count('SELECT count(*) FROM picks WHERE item = ?', [bytesOf(p.id)]));
      for (final l in v.lists) {
        for (final q in l) {
          expect(used.add(q.question), isTrue, reason: 'a question twice in the exam');
        }
      }
    }
    final maths = papers.firstWhere((p) => p.title == 'Mathematics' && p.grade == hexOf(X.form4));
    final lists = versionsOfPaper(s.db, maths.id);
    // neighbours in a class have different versions
    expect([for (final k in who['Blue']!.take(4)) lists.students[hexOf(k)]], [0, 1, 0, 1]);
    expect(queued(s.db).where((q) => q.$1 == 'exam_work.compose').length, papers.length);
    // accepted only by checking: the page shows every question with its answer, and Accept sends the acceptance
    await pumpPage(t, s, CheckExamPaperPage(exam: exam, paper: maths.id), size: const Size(500, 3000), settle: false);
    for (var i = 0; i < 20; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await t.pump();
    }
    expect(find.textContaining('Out of 100 marks, as set'), findsOneWidget);
    expect(find.text('Version A'), findsOneWidget);
    expect(find.text('Accept the questions'), findsWidgets);
    await t.tap(find.text('Accept the questions').last);
    await t.pumpAndSettle();
    await t.tap(find.text('Accept').last);
    await t.pumpAndSettle();
    expect(s.db.value('SELECT accepted FROM papers WHERE id = ?', [bytesOf(maths.id)]), isNotNull);
    expect(queued(s.db).last.$1, 'exam_work.accept');
    await t.pump(const Duration(seconds: 8));
    // the printed paper: one for each student, with QR codes
    final pdf = (await t.runAsync(() => examPaperPdf(s, exam, maths)))!;
    expect(String.fromCharCodes(pdf.take(5)), '%PDF-');
    expect(pdf.length, greaterThan(20000));
    final scheme = (await t.runAsync(() => examPaperPdf(s, exam, maths, scheme: true)))!;
    expect(scheme.length, greaterThan(2000));
  });

  testWidgets('a paper that is accepted is not made again; one that covers nothing says so', (t) async {
    final saved = contentStoreFor;
    contentStoreFor = (_) => Bank();
    addTearDown(() => contentStoreFor = saved);
    final (s, _) = await examSchool();
    final exam = await autoExam(s);
    final art = examPapers(s.db, exam).firstWhere((p) => p.title == 'Art');
    final said = await t.runAsync(() => makeExamPapers(s, exam, papers: [art.id]));
    expect(said!.single, contains('covers nothing'));
    final maths = examPapers(s.db, exam).firstWhere((p) => p.title == 'Mathematics' && p.grade == hexOf(X.form4));
    await t.runAsync(() => makeExamPapers(s, exam, papers: [maths.id]));
    s.db.execute('UPDATE papers SET accepted = 1 WHERE id = ?', [bytesOf(maths.id)]);
    final again = await t.runAsync(() => makeExamPapers(s, exam, papers: [maths.id]));
    expect(again!.single, contains('is accepted'));
  });
}
