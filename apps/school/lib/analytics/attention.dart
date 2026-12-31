// Who needs attention, by fixed rules on the numbers (nothing guessed): each student on a list has the reason in numbers and a
// suggestion for the next step. The thresholds are written here once and said on the page.

import 'dataset.dart';
import 'engine.dart';
import 'model.dart';
import 'series.dart';

enum Why {
  fell('Fell most'),
  rose('Rose most'),
  close('Close to the next grade'),
  oneWeak('Strong, but weak in one subject'),
  failing('Below the pass line in several subjects'),
  missed('Missed papers');

  const Why(this.title);
  final String title;

  /// The title for an exam: nothing is sat in a consolidated exam or a year average, so nothing is missed in one.
  String titleIn(GradeResult g) => this == Why.missed && g.blend ? 'A mark could not be worked out' : title;
}

/// A mean fall or rise of at least this (hundredths) is worth a list.
const moveLine = 500;

/// "A few marks": within this of the next grade's line.
const closeLine = 300;

/// A subject this far under the student's own mean is the weak one.
const dipLine = 2000;

/// The pass line the page uses to say failing: 40%.
const passLine = 4000;

class Flag {
  Flag(this.why, this.student, this.reason, this.suggestion, this.weight, {this.subjects = const []});
  final Why why;
  final StudentExam student;

  /// Plain words with the numbers.
  final String reason;
  final String suggestion;

  /// Larger = more pressing; the list is sorted by it.
  final double weight;
  final List<String> subjects;
}

class Attention {
  Attention(this.byClass);

  /// class id -> why -> flags, most pressing first
  final Map<String, Map<Why, List<Flag>>> byClass;

  List<Flag> all(Why why) => [for (final c in byClass.values) ...?c[why]]..sort((a, b) => b.weight.compareTo(a.weight));
  int count(Why why, {String? cls}) => cls == null ? all(why).length : (byClass[cls]?[why]?.length ?? 0);
  int get total => {for (final c in byClass.values) for (final l in c.values) for (final f in l) f.student.student.id}.length;
}

String _signed(int h) => signed(h);

/// The lists for a grade in one exam. [before] is the exam before for the grade (without it there is no fell or rose list).
Attention attentionFor(Dataset ds, GradeResult g, {GradeResult? before, String? onlyClass, bool Function(String subject)? sees}) {
  final out = <String, Map<Why, List<Flag>>>{};
  final change = studentChange(g, before);
  String name(String subject) => ds.subject(subject)?.name ?? '';
  void add(Flag f) {
    ((out[f.student.cls] ??= {})[f.why] ??= []).add(f);
  }

  for (final s in g.students) {
    if (onlyClass != null && s.cls != onlyClass) continue;
    final visible = [for (final e in s.lines.entries) if (sees == null || sees(e.key)) e];
    final mean = s.mean;
    final d = change[s.student.id];
    if (mean != null && d != null && d <= -moveLine) {
      final worst = [for (final e in visible) (e.key, before == null ? null : _before(ds, before, s.student.id, e.key), e.value.score)]
        ..removeWhere((x) => x.$2 == null);
      worst.sort((a, b) => (a.$3 - a.$2!).compareTo(b.$3 - b.$2!));
      final named = [for (final w in worst.take(2)) '${name(w.$1)} ${_signed(w.$3 - w.$2!)}'];
      add(Flag(Why.fell, s, 'Mean ${pc(mean - d)} to ${pc(mean)} (${_signed(d)} points)${named.isEmpty ? '' : '; most in ${named.join(', ')}'}',
          'Talk with the student and ask the teachers of ${named.isEmpty ? 'the subjects that fell' : worst.take(2).map((w) => name(w.$1)).join(' and ')} what changed.', -d.toDouble(),
          subjects: [for (final w in worst.take(2)) w.$1]));
    }
    if (mean != null && d != null && d >= moveLine) {
      add(Flag(Why.rose, s, 'Mean ${pc(mean - d)} to ${pc(mean)} (${_signed(d)} points)', 'Say well done, and ask what helped so it can be kept up.', d.toDouble()));
    }
    if (mean != null) {
      final gap = g.scale.toNext(mean);
      final next = g.scale.find(mean) == null ? null : g.scale.above(g.scale.find(mean)!);
      if (gap != null && next != null && gap > 0 && gap <= closeLine) {
        final weak = [...visible]..sort((a, b) => a.value.score.compareTo(b.value.score));
        final easy = weak.isEmpty ? null : weak.first;
        add(Flag(Why.close, s, 'Mean ${pc(mean, digits: 1)}, ${(gap / 100).toStringAsFixed(1)} points under ${next.label}',
            easy == null ? 'A little more in any subject lifts the grade.' : 'A few more marks in ${name(easy.key)} (now ${pc(easy.value.score)}) would lift the grade.', (closeLine - gap).toDouble(),
            subjects: [if (easy != null) easy.key]));
      }
      // strong in general but weak in one subject
      if (mean >= g.stat.mean && visible.length >= 3) {
        final dips = [for (final e in visible) if (mean - e.value.score >= dipLine) e];
        if (dips.length == 1) {
          final e = dips.first;
          add(Flag(Why.oneWeak, s, 'Mean ${pc(mean)}, but ${name(e.key)} ${pc(e.value.score)} (${_signed(e.value.score - mean)} from the mean)',
              'Ask the ${name(e.key)} teacher whether it is one topic or the whole subject, and plan a few extra sessions.', (mean - e.value.score).toDouble(), subjects: [e.key]));
        }
      }
    }
    final failing = [for (final e in visible) if (e.value.score < passLine) e];
    if (failing.length >= 3 || (failing.length >= 2 && failing.length * 2 >= visible.length && visible.isNotEmpty)) {
      add(Flag(Why.failing, s, '${failing.length} of ${visible.length} subjects under ${pc(passLine)}: ${failing.map((e) => '${name(e.key)} ${pc(e.value.score)}').join(', ')}',
          'Meet the family. Choose the one or two subjects to lift first, and ask for help from the class teacher.', failing.length * 1000 + (passLine * failing.length - failing.fold<int>(0, (a, e) => a + e.value.score)) / 100,
          subjects: [for (final e in failing) e.key]));
    }
    if (s.misses.isNotEmpty && g.blend) {
      // nothing is sat: too little of the exams it is made of is there
      final words = [for (final m in s.misses) name(m.subject)];
      add(Flag(Why.missed, s, 'No mark could be worked out in ${words.take(4).join(', ')}${words.length > 4 ? ' and more' : ''}: too little of the exams it is made of is there',
          'Look at the exams it is made of: a mark may still be missing, or the student may need a second chance.', s.misses.length.toDouble()));
    } else if (s.misses.isNotEmpty) {
      final words = [for (final m in s.misses) '${name(m.subject)}${m.absent ? ' (absent)' : ' (no mark yet)'}'];
      add(Flag(Why.missed, s, '${s.misses.length == 1 ? 'Missed a paper' : 'Missed ${s.misses.length} papers'}: ${words.take(4).join(', ')}${words.length > 4 ? ' and more' : ''}',
          s.missing > 0 ? 'Enter the missing marks, or say the student was absent.' : 'Arrange a catch-up sitting; a mean without these papers does not tell the whole story.', s.misses.length + (s.missing > 0 ? 0.5 : 0)));
    }
  }
  for (final c in out.values) {
    for (final l in c.values) {
      l.sort((a, b) => b.weight.compareTo(a.weight));
    }
  }
  return Attention(out);
}

int? _before(Dataset ds, GradeResult before, String student, String subject) {
  final key = subjectKey(ds.subject(subject)?.name ?? '');
  final b = before.byStudent[student];
  if (b == null) return null;
  for (final e in b.lines.entries) {
    if (subjectKey(ds.subject(e.key)?.name ?? '') == key) return e.value.score;
  }
  return null;
}
