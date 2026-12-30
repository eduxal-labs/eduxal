// The status of a piece of work is worked out, never set by hand: Draft, Ready, Scanning, Marking, To review, Done, Released. And what the
// students' rows say: score, scan mark (all pages, n of m, none, needs a person, reading), absent.
import 'dart:convert';

import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/screens/classes_data.dart';
import 'package:eduxal_school/ui/scope.dart';
import 'package:eduxal_school/work/state.dart';
import 'package:eduxal_school/work/work_page.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'support/class_school.dart';
import 'support/harness.dart' show pumpPage;

final item = hexOf(cid(70));
const _all = [('assessments', 'list'), ('assessments', 'view'), ('results', 'view'), ('results', 'scan'), ('results', 'score'), ('results', 'release'), ('results', 'absent'), ('results', 'accept'), ('answers', 'mark')];

/// A class of three, and a work that is accepted (or a draft).
Future<SchoolCtx> school({bool draft = false}) async {
  final s = await classSchool(role: 'teacher', grants: _all, work: false, girls: 2, boys: 1, history: false);
  final now = DateTime.now().millisecondsSinceEpoch;
  ins(s.db, 'assessments', {'id': cid(70), 'allocation': cid(40), 'item': cid(31), 'kind': 0, 'title': 'Fractions quiz', 'marks': 20, 'due': now + day, 'created': now, 'updated': now, 'shared': 0, if (!draft) 'accepted': now});
  return s;
}

void page(SchoolCtx s, int student, int n, int of, {int status = 1, int? problem, String cuts = '[["aa","bb"]]'}) {
  final now = DateTime.now().millisecondsSinceEpoch;
  ins(s.db, 'sheets', {'id': cid(500 + student * 10 + n), 'scan': cid(900 + student), 'item': cid(70), 'student': cid(100 + student), 'page': n, 'pages': of, 'questions': 1, 'marks': 20, 'cuts': cuts, 'status': status, 'problem': problem, 'staff': cid(3), 'created': now, 'updated': now});
}

void result(SchoolCtx s, int student, int score, {int status = 1, bool released = false}) {
  final now = DateTime.now().millisecondsSinceEpoch;
  ins(s.db, 'results', {'student': cid(100 + student), 'item': cid(70), 'kind': 0, 'score': score, 'marker': 1, 'status': status, 'updated': now, 'released': released ? now : null});
}

WorkStatus statusOf2(SchoolCtx s) => workState(s.db, workById(s.db, s.access, item)!).status;
WorkState state(SchoolCtx s) => workState(s.db, workById(s.db, s.access, item)!);

void main() {
  group('the status', () {
    test('Draft: the questions are not accepted', () async {
      final s = await school(draft: true);
      expect(statusOf2(s), WorkStatus.draft);
    });
    test('Ready: accepted, and nothing has come in', () async {
      expect(statusOf2(await school()), WorkStatus.ready);
    });
    test('Scanning: some pages are in, some papers are not whole', () async {
      final s = await school();
      page(s, 0, 1, 2);
      expect(statusOf2(s), WorkStatus.scanning);
      final st = state(s);
      expect(st.rows.first.mark, ScanMark.partial);
      expect(st.rows.first.markWords, '1 of 2');
      expect(st.rows.first.missing, [2]);
      expect(missingWords(st.rows), ['Student 1: page 2 of 2']);
    });
    test('Marking: every paper is whole, and the marks are on their way', () async {
      final s = await school();
      for (final i in [0, 1, 2]) {
        page(s, i, 1, 1);
      }
      expect(statusOf2(s), WorkStatus.marking);
      expect(state(s).rows.every((r) => r.mark == ScanMark.complete), isTrue);
    });
    test('To review: a mark the AI was not sure of, or a page nobody could place', () async {
      final s = await school();
      for (final i in [0, 1, 2]) {
        page(s, i, 1, 1, status: 2);
        result(s, i, 12);
      }
      ins(s.db, 'answers', {'student': cid(100), 'item': cid(70), 'question': cid(8), 'score': 1, 'marks': 2, 'unsure': 1, 'updated': 1});
      expect(statusOf2(s), WorkStatus.toReview);
      expect(state(s).progress.toReview, 1);
    });
    test('To review: a page that needs a person', () async {
      final s = await school();
      ins(s.db, 'sheets', {'id': cid(800), 'scan': cid(801), 'item': cid(70), 'status': 3, 'problem': 2, 'staff': cid(3), 'created': 1, 'updated': 1});
      final st = state(s);
      expect(st.status, WorkStatus.toReview);
      expect(st.toSort, hasLength(1));
    });
    test('Done: every student who sat it has a score', () async {
      final s = await school();
      for (final i in [0, 1, 2]) {
        result(s, i, 10 + i);
      }
      final st = state(s);
      expect(st.status, WorkStatus.done);
      expect(st.progress.marked, 3);
      expect(st.progress.average, 11);
      expect(st.rows.first.scoreWords, '10/20');
    });
    test('Released: every score has gone to the guardians', () async {
      final s = await school();
      for (final i in [0, 1, 2]) {
        result(s, i, 10, released: true);
      }
      expect(statusOf2(s), WorkStatus.released);
    });
    test('a student who was away is out of the count; one with a page was there', () async {
      final s = await school();
      ins(s.db, 'absences', {'student': cid(100), 'item': cid(70), 'staff': cid(3), 'created': 1});
      ins(s.db, 'absences', {'student': cid(101), 'item': cid(70), 'staff': cid(3), 'created': 1});
      page(s, 1, 1, 1);
      result(s, 2, 15);
      final st = state(s);
      expect(st.rows[0].mark, ScanMark.absent);
      expect(st.rows[1].mark, ScanMark.complete, reason: 'a page was scanned, so not absent');
      expect(st.progress.present, 2);
      result(s, 1, 9);
      expect(state(s).status, WorkStatus.done, reason: 'everyone who sat it has a score');
    });
    test('the scan mark: reading, and a page that needs a person', () async {
      final s = await school();
      page(s, 0, 1, 2, status: 0, cuts: '[]');
      page(s, 1, 1, 1, status: 3, problem: 1);
      final st = state(s);
      expect(st.rows[0].mark, ScanMark.busy);
      expect(st.rows[1].mark, ScanMark.problem);
      expect(st.rows[2].mark, ScanMark.none);
    });
    test('a work from before drafts is accepted, and different', () async {
      final s = await classSchool(role: 'teacher', grants: _all, work: false, girls: 1, boys: 0, history: false);
      ins(s.db, 'assessments', {'id': cid(70), 'allocation': cid(40), 'item': cid(31), 'kind': 0, 'title': 'Old', 'marks': 20, 'created': 1, 'updated': 1});
      final w = workById(s.db, s.access, item)!;
      expect(w.draft, isFalse);
      expect(w.shared, isFalse);
      expect(workState(s.db, w).status, WorkStatus.ready);
    });
    test('the filters of the students say what they mean', () async {
      final s = await school();
      page(s, 0, 1, 2);
      result(s, 2, 14);
      final rows = state(s).rows;
      expect([for (final r in rows) if (Show.matches(Show.notScanned, r)) r.name], ['Student 2']);
      expect([for (final r in rows) if (Show.matches(Show.missing, r)) r.name], ['Student 1']);
      expect([for (final r in rows) if (Show.matches(Show.done, r)) r.name], ['Student 3']);
    });
  });

  group('the page', () {
    for (final (label, size) in [('320', const Size(320, 700)), ('390', const Size(390, 844)), ('1024', const Size(1024, 800)), ('1280', const Size(1280, 800))]) {
      for (final text in [1.0, 2.0]) {
        testWidgets('at $label with text size ${text.toInt()}, full and empty, nothing overflows', (t) async {
          final s = await school();
          for (final i in [0, 1]) {
            page(s, i, 1, 2);
          }
          result(s, 2, 12);
          await pumpPage(t, s, WorkPage(item: item), size: size, text: text);
          expect(find.byKey(const Key('workStatus')), findsOneWidget);
          expect(find.text('Scanning'), findsOneWidget);
          expect(t.takeException(), isNull);
          final empty = await school();
          await pumpPage(t, empty, WorkPage(item: item), size: size, text: text);
          expect(find.text('Ready'), findsOneWidget);
          expect(t.takeException(), isNull);
        });
      }
    }

    testWidgets('each status shows in words, and the header says what the work is', (t) async {
      final s = await school(draft: true);
      await pumpPage(t, s, WorkPage(item: item));
      expect(find.text('Draft'), findsOneWidget);
      expect(find.text('Different for each student'), findsOneWidget);
      expect(find.text('20 marks'), findsOneWidget);
      expect(find.text('Check the questions'), findsOneWidget);
      expect(find.byTooltip('Scan'), findsNothing, reason: 'nothing to scan until the questions are accepted');
      final done = await school();
      for (final i in [0, 1, 2]) {
        result(done, i, 10);
      }
      await pumpPage(t, done, WorkPage(item: item));
      expect(find.text('Done'), findsOneWidget);
      expect(find.byTooltip('Release'), findsOneWidget, reason: 'it may be released now');
    });
  });
}
