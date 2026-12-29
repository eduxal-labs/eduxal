// Choosing questions so that their marks add up to the marks a paper is out of.

/// Picks from [ranked] (best first) so the marks add up to exactly [target], keeping the best ranked questions that allow it. When no
/// choice adds up to it, the nearest total below it is used, so a paper is never out of more than was asked.
List<T> fitMarks<T>(List<T> ranked, int target, int Function(T) marksOf) {
  if (target <= 0) return [];
  // reach[i][m]: the questions from i on can add up to m.
  final reach = List.generate(ranked.length + 1, (_) => List.filled(target + 1, false));
  reach[ranked.length][0] = true;
  for (var i = ranked.length - 1; i >= 0; i--) {
    final m = marksOf(ranked[i]);
    for (var t = 0; t <= target; t++) {
      reach[i][t] = reach[i + 1][t] || (m > 0 && m <= t && reach[i + 1][t - m]);
    }
  }
  var left = target;
  while (!reach[0][left]) {
    left--;
  }
  final out = <T>[];
  for (var i = 0; i < ranked.length && left > 0; i++) {
    final m = marksOf(ranked[i]);
    if (m > 0 && m <= left && reach[i + 1][left - m]) {
      out.add(ranked[i]);
      left -= m;
    }
  }
  return out;
}
