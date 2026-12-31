// The question papers of an exam, put together from what each paper covers with the published questions: one or more versions of a paper, the marks exactly
// what the paper is out of (or the nearest below, said), a balance over the topics and over the levels (easy, medium, hard), and no question used twice
// in the exam, not in another paper and not in another version. Pure Dart: the pool of questions is given.

import 'dart:math';

import '../content/fit.dart';

/// A published question as the choosing sees it.
class Q {
  const Q({required this.id, required this.version, required this.marks, required this.difficulty, required this.topic, this.lesson});
  final String id;
  final String version;
  final int marks;

  /// 0 easy, 1 medium, 2 hard.
  final int difficulty;
  final String topic;
  final String? lesson;
}

class ComposedVersion {
  const ComposedVersion(this.questions, this.marks);
  final List<Q> questions;
  final int marks;
}

class ComposedPaper {
  const ComposedPaper({required this.versions, required this.target, required this.words});
  final List<ComposedVersion> versions;
  final int target;

  /// What to tell the person: a version that is not out of the marks, a pool too small.
  final List<String> words;
  bool get exact => versions.isNotEmpty && versions.every((v) => v.marks == target);
}

/// The order to take questions in so that every topic and every level is met in turn: topics round and round, and at each turn the level the pattern
/// asks for (medium, easy, medium, hard, ...) where the topic has one, else the nearest.
List<Q> balancedOrder(List<Q> pool, Random rng) {
  final topics = <String, List<Q>>{};
  for (final q in pool) {
    (topics[q.topic] ??= []).add(q);
  }
  final names = topics.keys.toList()..sort();
  for (final t in names) {
    topics[t]!.shuffle(rng);
  }
  const pattern = [1, 0, 1, 2, 1, 0, 1, 2];
  final out = <Q>[];
  var turn = 0;
  while (topics.values.any((l) => l.isNotEmpty)) {
    for (final t in names) {
      final list = topics[t]!;
      if (list.isEmpty) continue;
      final want = pattern[turn % pattern.length];
      var at = list.indexWhere((q) => q.difficulty == want);
      if (at < 0) {
        // the nearest level
        var best = 99;
        for (var i = 0; i < list.length; i++) {
          final d = (list[i].difficulty - want).abs();
          if (d < best) {
            best = d;
            at = i;
          }
        }
      }
      out.add(list.removeAt(at));
    }
    turn++;
  }
  return out;
}

/// Put together [versions] papers each out of [marks], from [pool], leaving out what is in [used] and adding what it takes to [used]. The same inputs and seed give
/// the same papers.
ComposedPaper composePaper({required List<Q> pool, required int marks, required int versions, required Set<String> used, int seed = 1, String name = 'The paper'}) {
  final out = <ComposedVersion>[];
  final words = <String>[];
  for (var v = 0; v < versions; v++) {
    final free = [for (final q in pool) if (!used.contains(q.id) && q.marks > 0) q];
    final ranked = balancedOrder(free, Random(seed * 31 + v * 7 + 1));
    var chosen = fitMarks<Q>(ranked, marks, (q) => q.marks);
    var sum = chosen.fold<int>(0, (a, q) => a + q.marks);
    // the questions that were picked first are kept in the topic order on the paper
    chosen = [...chosen]..sort((a, b) => a.topic != b.topic ? a.topic.compareTo(b.topic) : a.difficulty.compareTo(b.difficulty));
    for (final q in chosen) {
      used.add(q.id);
    }
    out.add(ComposedVersion(chosen, sum));
    if (chosen.isEmpty) {
      words.add('$name${versions > 1 ? ' version ${String.fromCharCode(65 + v)}' : ''} has no question: there are no free questions for what it covers.');
    } else if (sum < marks) {
      words.add('$name${versions > 1 ? ' version ${String.fromCharCode(65 + v)}' : ''} is out of $sum marks, not $marks: the free questions cannot make exactly $marks. Add topics.');
    }
    sum = 0;
  }
  return ComposedPaper(versions: out, target: marks, words: words);
}

/// The version of each student of a class: neighbours in the list differ.
List<int> versionsFor(int students, int versions) => [for (var i = 0; i < students; i++) i % max(1, versions)];

/// Spread of marks over the topics and levels of one version, for showing it: topic to marks, level to count.
({Map<String, int> topics, List<int> levels}) spread(ComposedVersion v) {
  final topics = <String, int>{};
  final levels = [0, 0, 0];
  for (final q in v.questions) {
    topics[q.topic] = (topics[q.topic] ?? 0) + q.marks;
    levels[q.difficulty.clamp(0, 2)]++;
  }
  return (topics: topics, levels: levels);
}
