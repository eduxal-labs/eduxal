// Each student's paper, chosen on the device from the published question bank: questions on the
// topic (or lesson) being assessed, pitched by the student's mastery, plus some from their weakest
// other topic when "gaps" is on; questions they already answered are left out where possible, except
// for one they did not look confident about, which comes back (toRedo). The choice is seeded by
// student and paper, so printing again gives the same paper while the bank is unchanged. Each
// question's version is pinned on the paper by its QR code, and the choice itself is pinned in the
// school's `picks` (pins.dart): once a student's paper has been made, showing it, printing it again and
// marking it follow the pinned list, not a new choice. [pins] carries those lists in.

import 'dart:math' as math;

import '../data/answers.dart';
import '../data/db.dart';
import '../data/ids.dart';
import 'package:eduxal_core/content.dart';
import 'fit.dart';
import 'paper_pdf.dart';
import 'store.dart';

class Pick {
  Pick(this.student, this.name, this.number, this.klass);
  final String student;
  final String name;
  final String number;
  final String klass;
}

/// A pinned question whose wording is not on this device and could not be fetched.
class ContentMissing implements Exception {
  @override
  String toString() => 'Some of these questions are not on this device yet.';
}

/// One entry of a pinned list: question, version and its lesson when known.
typedef Pinned = ({String question, String version, String? lesson});

/// [topics] are the topics the paper covers (one for an assessment, several for homework);
/// [lesson] narrows an assessment to one lesson. Each paper is out of [marks]: the questions are chosen to add up to it
/// (or to the nearest total below, when the published questions cannot).
Future<List<StudentPaper>> composePapers({
  required Db db,
  required ContentStore store,
  required String item,
  required String subject,
  required List<String> topics,
  String? lesson,
  required List<Pick> students,
  required int marks,
  bool gaps = true,
  Future<List<Published>> Function(String topic)? unreviewed,
  Map<String, List<Pinned>>? pins,
  Set<String>? incomplete,
  bool strict = false,
}) async {
  final pools = <String, List<Published>>{};
  // A Test school may also be given the questions nobody has reviewed yet, each labelled where it is shown.
  Future<List<Published>> pool(String topic) async => pools[topic] ??= [...(await store.topic(topic)).questions, ...?await unreviewed?.call(topic)];
  final main = <Published>[];
  // A paper whose questions are pinned needs no list of what is published: it may be shown offline from what is on the device.
  final allPinned = pins != null && students.every((st) => pins.containsKey(st.student));
  for (final t in topics) {
    try {
      main.addAll((await pool(t)).where((q) => lesson == null || q.lesson == lesson));
    } catch (_) {
      if (!allPinned) rethrow;
    }
  }
  final versions = <String, Question>{};
  Future<PaperQuestion> load(Published p) async => PaperQuestion(p.id, p.version, p.lesson, versions['${p.id}/${p.version}'] ??= await store.question(p.id, p.version), unreviewed: p.unreviewed);

  final out = <StudentPaper>[];
  for (final st in students) {
    final pin = pins?[st.student];
    if (pin != null) {
      final known = {for (final p in pools.values.expand((x) => x)) '${p.id}/${p.version}': p};
      final qs = <PaperQuestion>[];
      for (final q in pin) {
        final p = known['${q.question}/${q.version}'];
        try {
          qs.add(PaperQuestion(q.question, q.version, q.lesson ?? p?.lesson, versions['${q.question}/${q.version}'] ??= await store.question(q.question, q.version), unreviewed: p?.unreviewed ?? false));
        } catch (_) {
          throw ContentMissing();
        }
      }
      out.add(StudentPaper(student: st.student, name: st.name, number: st.number, klass: st.klass, questions: qs));
      continue;
    }
    final rnd = math.Random(_seed('${st.student}$item'));
    final m =
        (db.value('SELECT avg(mastery) FROM progress WHERE student = ? AND item IN (SELECT id FROM topics WHERE subject = ?)', [bytesOf(st.student), bytesOf(subject)]) as num?)
            ?.toDouble() ??
        50;
    final target = m >= 75 ? 2 : (m < 50 ? 0 : 1);
    final seen = {
      for (final r in db.select('SELECT question FROM answers WHERE student = ?', [bytesOf(st.student)])) hexOf(r['question']),
    };
    List<Published> order(List<Published> xs) {
      final keyed = [for (final q in xs) (q, (seen.contains(q.id) ? 10 : 0) + (q.difficulty - target).abs() * 2 + rnd.nextDouble())];
      keyed.sort((a, b) => a.$2.compareTo(b.$2));
      return [for (final k in keyed) k.$1];
    }

    var gapMarks = 0;
    var gapPool = <Published>[];
    if (gaps && topics.length == 1) {
      final weak = db.first(
        'SELECT p.item FROM progress p JOIN topics t ON t.id = p.item WHERE p.student = ? AND t.subject = ? AND t.id != ? AND p.mastery < 60 ORDER BY p.mastery LIMIT 1',
        [bytesOf(st.student), bytesOf(subject), bytesOf(topics.first)],
      );
      if (weak != null) {
        try {
          gapPool = await pool(hexOf(weak['item']));
        } catch (_) {}
        if (gapPool.isNotEmpty) gapMarks = (marks * 0.4).floor();
      }
    }
    // Something to do again, when there is room for new questions beside it.
    final known = {for (final p in [...gapPool, ...main]) p.id: p};
    final again = [for (final q in toRedo(db, st.student)) ?known[q]].where((p) => p.marks > 0 && p.marks * 3 <= marks).take(1).toList();
    int sum(Iterable<Published> xs) => xs.fold(0, (t, p) => t + p.marks);
    List<Published> pick(List<Published> from, int target) => fitMarks(order(from.where((p) => !again.contains(p)).toList()), target, (p) => p.marks);
    var gap = pick(gapPool, gapMarks);
    final fresh = pick(main, marks - sum(again) - sum(gap));
    // The topic's own questions cannot make up the rest exactly: let the gap questions fill what is left.
    final short = marks - sum(again) - sum(fresh);
    if (gap.isNotEmpty && sum(gap) < short) gap = pick(gapPool, short);
    final chosen = [...fresh, ...gap, ...again];
    final qs = <PaperQuestion>[];
    for (final p in chosen) {
      try {
        qs.add(await load(p));
      } catch (_) {
        // not on this device and no internet: leave it out, and say so (such a paper is not pinned)
        if (strict) throw ContentMissing();
        incomplete?.add(st.student);
      }
    }
    out.add(StudentPaper(student: st.student, name: st.name, number: st.number, klass: st.klass, questions: qs));
  }
  return out;
}

int _seed(String s) => s.codeUnits.fold(17, (h, c) => (h * 31 + c) & 0x7fffffff);
