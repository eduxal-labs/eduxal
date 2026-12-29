// Each student's paper, chosen on the device from the published question bank: questions on the
// topic (or lesson) being assessed, pitched by the student's mastery, plus some from their weakest
// other topic when "gaps" is on; questions they already answered are left out where possible, except
// for one they did not look confident about, which comes back (toRedo). The choice is seeded by
// student and paper, so printing again gives the same paper while the bank is unchanged. Each
// question's version is pinned on the paper by its QR code.

import 'dart:math' as math;

import '../data/answers.dart';
import '../data/db.dart';
import '../data/ids.dart';
import 'package:eduxal_core/content.dart';
import 'paper_pdf.dart';
import 'question_list.dart';
import 'store.dart';

class Pick {
  Pick(this.student, this.name, this.number, this.klass);
  final String student;
  final String name;
  final String number;
  final String klass;
}

/// [topics] are the topics the paper covers (one for an assessment, several for homework);
/// [lesson] narrows an assessment to one lesson. [count] questions per student.
Future<List<StudentPaper>> composePapers({
  required Db db,
  required ContentStore store,
  required String item,
  required String subject,
  required List<String> topics,
  String? lesson,
  required List<Pick> students,
  required int count,
  bool gaps = true,
}) async {
  final pools = <String, List<Published>>{};
  // A Test school's topic list already holds the questions nobody has reviewed yet (each labelled), and the school's own questions
  // are in it for staff (the ones this device knows are merged in, so one written offline can be used at once).
  Future<List<Published>> pool(String topic) async => pools[topic] ??= questionsOf(db, await store.topic(topic), topic);
  final main = <Published>[];
  for (final t in topics) {
    main.addAll((await pool(t)).where((q) => lesson == null || q.lesson == lesson));
  }
  final versions = <String, Question>{};
  Future<PaperQuestion> load(Published p) async => PaperQuestion(p.id, p.version, p.lesson, versions['${p.id}/${p.version}'] ??= await store.question(p.id, p.version), unreviewed: p.unreviewed, school: p.school);

  final out = <StudentPaper>[];
  for (final st in students) {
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

    var gapCount = 0;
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
        if (gapPool.isNotEmpty) gapCount = math.min(gapPool.length, (count * 0.4).floor());
      }
    }
    // Something to do again, when there is room for new questions beside it.
    final known = {for (final p in [...gapPool, ...main]) p.id: p};
    final again = count < 3 ? const <Published>[] : [for (final q in toRedo(db, st.student)) ?known[q]].take(1).toList();
    final fresh = order(main.where((p) => !again.contains(p)).toList()).take(count - gapCount - again.length);
    final chosen = [...fresh, ...order(gapPool.where((p) => !again.contains(p)).toList()).take(gapCount), ...again];
    final qs = <PaperQuestion>[];
    for (final p in chosen) {
      try {
        qs.add(await load(p));
      } catch (_) {
        // not on this device and no internet: leave it out
      }
    }
    out.add(StudentPaper(student: st.student, name: st.name, number: st.number, klass: st.klass, questions: qs));
  }
  return out;
}

int _seed(String s) => s.codeUnits.fold(17, (h, c) => (h * 31 + c) & 0x7fffffff);
