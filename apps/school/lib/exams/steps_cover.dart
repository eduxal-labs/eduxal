// Step 4 of an automatic exam: what each paper covers, as a tree of topics and lessons with checks. At first it is what was taught up to now, when that is
// known; topics of lower grades of the same subject can be added. Beside it: how many good questions there are for the choice, and a clear warning when
// there are too few for the marks.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/ids.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'grade_fold.dart';
import 'plan.dart';
import 'steps_ctl.dart';

/// The good questions a cover has: how many, their marks added up, and by level (0 easy, 1 medium, 2 hard).
class Supply {
  const Supply(this.count, this.marks, this.levels);
  final int count;
  final int marks;
  final List<int> levels;
}

/// What the published questions of the topics and lessons of a cover add up to (a question once, though two choices reach it).
Future<Supply> supplyOf(StepsCtl c, Cover cover) async {
  final seen = <String>{};
  var marks = 0;
  final levels = [0, 0, 0];
  void add(({String id, int marks, String? lesson, int difficulty}) q) {
    if (!seen.add(q.id)) return;
    marks += q.marks;
    levels[q.difficulty.clamp(0, 2)]++;
  }

  for (final t in cover.topics) {
    for (final q in await c.questionsOf(t)) {
      add(q);
    }
  }
  final byTopic = <String, Set<String>>{};
  for (final l in cover.lessons) {
    final t = c.s.db.value('SELECT topic FROM lessons WHERE id = ?', [bytesOf(l)]);
    if (t != null && !cover.topics.contains(hexOf(t))) (byTopic[hexOf(t)] ??= {}).add(l);
  }
  for (final e in byTopic.entries) {
    for (final q in await c.questionsOf(e.key)) {
      if (q.lesson != null && e.value.contains(q.lesson)) add(q);
    }
  }
  return Supply(seen.length, marks, levels);
}

/// The marks the papers that share these topics need (so that no question is asked twice in the exam): this paper's, and those of the same subject in the
/// same grade that cover any of the same topics.
int marksNeeded(StepsCtl c, String paper) {
  final g = c.plan.gradeOfPaper(paper), sub = c.plan.subjectOfPaper(paper);
  final mine = c.plan.cover[paper];
  if (g == null || sub == null || mine == null) return 0;
  var sum = 0;
  for (final p in sub.papers) {
    final other = c.plan.cover[p.id];
    if (p.id == paper || (other != null && (other.topics.any(mine.topics.contains) || other.lessons.any(mine.lessons.contains)))) sum += p.marks;
  }
  return sum;
}

/// One line about the questions behind a cover and how they meet the marks.
class SupplyLine extends StatelessWidget {
  const SupplyLine({super.key, required this.c, required this.paper});
  final StepsCtl c;
  final String paper;
  @override
  Widget build(BuildContext context) {
    final cover = c.plan.cover[paper] ?? Cover();
    final marks = c.plan.allPapers.where((p) => p.id == paper).firstOrNull?.marks ?? 0;
    final need = marksNeeded(c, paper);
    return FutureBuilder<Supply>(
      key: ValueKey('supply-$paper-${cover.topics.length}-${cover.lessons.length}-${(cover.topics.toList()..sort()).join()}${(cover.lessons.toList()..sort()).join()}'),
      future: supplyOf(c, cover),
      builder: (context, snap) {
        if (!snap.hasData) return const Note('Counting the questions…', tint: Tint.muted);
        final v = snap.data!;
        if (cover.isEmpty) return const Note('Choose at least one topic.', tint: Tint.amber, icon: Icons.warning_amber_rounded);
        final short = v.marks < marks;
        final tight = !short && v.marks < need;
        return Note(
          short
              ? 'Only ${v.count} questions with ${v.marks} marks for a paper of $marks marks. Choose more topics, or add topics of lower grades.'
              : tight
              ? '${v.count} questions with ${v.marks} marks. The papers that share these topics need $need marks, and no question is asked twice: it is tight. Add topics.'
              : '${v.count} questions with ${v.marks} marks, enough for $marks marks${need > marks ? ' (and the papers that share these topics, $need in all)' : ''}.',
          tint: short ? Tint.red : (tight ? Tint.amber : Tint.teal),
          icon: short || tight ? Icons.warning_amber_rounded : Icons.check_circle_outline,
        );
      },
    );
  }
}

class CoverStep extends StatelessWidget {
  const CoverStep(this.c, {super.key});
  final StepsCtl c;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final names = {for (final g in gradesWithClasses(s.db)) g.$1: g.$2};
    if (c.plan.grades.isEmpty) return const Note('Choose the grades first.', tint: Tint.amber, icon: Icons.warning_amber_rounded);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Note('What each paper asks about. At first it is what has been taught so far, where that is known. Tap a paper to choose topics and lessons.', tint: Tint.muted),
        // the grades are listed closed, each with how many papers still have nothing chosen; a tap opens one and closes the other
        GradeFolds(
          top: 20,
          items: [
            for (final g in c.plan.grades)
              () {
                final papers = [for (final sub in c.plan.subjects[g] ?? const <PlanSubject>[]) if (sub.on) for (final p in sub.papers) (sub, p)];
                final empty = papers.where((x) => c.plan.cover[x.$2.id]?.isEmpty ?? true).length;
                return GradeFoldItem(
                  id: g,
                  title: names[g] ?? 'Grade',
                  tint: empty > 0 ? Tint.amber : Tint.ink,
                  summary: papers.isEmpty ? 'No paper here' : '${plural(papers.length, 'paper')}${empty == 0 ? ', all with something chosen' : ', $empty with nothing chosen yet'}',
                  body: (context) => foldRows([
                    for (final (sub, p) in papers)
                      Item(
                        icon: (c.plan.cover[p.id]?.isEmpty ?? true) ? Icons.warning_amber_rounded : Icons.checklist,
                        tint: (c.plan.cover[p.id]?.isEmpty ?? true) ? Tint.amber : Tint.ink,
                        title: '${sub.name}${p.name.isEmpty ? '' : ' · ${p.name}'}',
                        meta: '${_meta(c.plan.cover[p.id])} · ${p.marks} marks',
                        chevron: true,
                        onTap: () => go(context, CoveragePage(c: c, paper: p.id)),
                      ),
                  ]),
                );
              }(),
          ],
        ),
      ],
    );
  }

  String _meta(Cover? v) => v == null || v.isEmpty ? 'Nothing chosen yet' : '${plural(v.topics.length, 'topic')}${v.lessons.isEmpty ? '' : ', ${plural(v.lessons.length, 'lesson')}'}';
}

/// The tree of one paper: its subject's topics with their lessons, then those of lower grades.
class CoveragePage extends StatefulWidget {
  const CoveragePage({super.key, required this.c, required this.paper});
  final StepsCtl c;
  final String paper;
  @override
  State<CoveragePage> createState() => _CoveragePageState();
}

class _CoveragePageState extends State<CoveragePage> {
  final _open = <String>{};

  @override
  Widget build(BuildContext context) {
    final c = widget.c, s = School.of(context);
    final grade = c.plan.gradeOfPaper(widget.paper), sub = c.plan.subjectOfPaper(widget.paper);
    final paper = c.plan.allPapers.where((p) => p.id == widget.paper).firstOrNull;
    if (grade == null || sub == null || paper == null) return const DrillPage(title: 'What it covers', children: [Note('This paper is no longer in the plan.', tint: Tint.muted)]);
    final cover = c.plan.cover.putIfAbsent(widget.paper, Cover.new);
    final gradeName = (s.db.value('SELECT name FROM grades WHERE id = ?', [bytesOf(grade)]) as String?) ?? '';
    final sections = <(String, String)>[(sub.subject, '$gradeName ${sub.name}'), for (final (_, gname, sid) in lowerGradesOf(s.db, grade, sub.name)) (sid, 'From $gname')];
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) => DrillPage(
        title: '${sub.name}${paper.name.isEmpty ? '' : ' · ${paper.name}'}', named: true,
        subtitle: '$gradeName · ${paper.marks} marks',
        actions: [
          Tip(icon: Icons.copy_outlined, label: 'Copy', hint: 'Use this for the other papers of ${sub.name}', onPressed: sub.papers.length < 2 ? null : () => _copyToOthers(sub, cover)),
        ],
        children: [
          SupplyLine(c: c, paper: widget.paper),
          const SizedBox(height: 4),
          for (final (i, (subject, title)) in sections.indexed) _section(context, subject, title, cover, lower: i > 0, first: i == 0),
        ],
      ),
    );
  }

  void _copyToOthers(PlanSubject sub, Cover cover) {
    for (final p in sub.papers) {
      if (p.id != widget.paper) widget.c.plan.cover[p.id] = cover.copy();
    }
    widget.c.changed();
    toast('The other papers of ${sub.name} cover the same.');
  }

  Widget _section(BuildContext context, String subject, String title, Cover cover, {required bool lower, required bool first}) {
    final s = School.of(context);
    final c = widget.c;
    final topics = s.db.select('SELECT id, name FROM topics WHERE subject = ? ORDER BY position, name', [bytesOf(subject)]);
    final ids = [for (final t in topics) hexOf(t['id'])];
    final allOn = ids.isNotEmpty && ids.every(cover.topics.contains);
    return Group(
      title: title,
      top: 18,
      empty: lower ? 'This grade has no topics.' : 'This subject has no topics yet.',
      trailing: ids.isEmpty
          ? null
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Tip(
                  icon: allOn ? Icons.check_box : Icons.select_all,
                  label: allOn ? 'None' : 'All',
                  onPressed: () {
                    for (final t in ids) {
                      if (allOn) {
                        cover.topics.remove(t);
                        _lessonsOf(s, t).forEach(cover.lessons.remove);
                      } else {
                        cover.topics.add(t);
                        _lessonsOf(s, t).forEach(cover.lessons.remove);
                      }
                    }
                    c.changed();
                  },
                ),
                if (first)
                  Padding(
                    padding: const EdgeInsets.only(left: 6),
                    child: Tip(
                      icon: Icons.replay_outlined,
                      label: 'Taught',
                      hint: 'What has been taught so far',
                      onPressed: () {
                        final known = taughtSoFar(s.db, subject);
                        cover.topics
                          ..removeAll(ids)
                          ..addAll(known.topics.where(ids.contains));
                        for (final t in ids) {
                          _lessonsOf(s, t).forEach(cover.lessons.remove);
                        }
                        c.changed();
                        toast(known.isEmpty ? 'Nothing is recorded as taught: nothing is chosen.' : 'Chosen: what has been taught so far.');
                      },
                    ),
                  ),
              ],
            ),
      children: [
        for (final t in topics) ..._topic(context, s, cover, hexOf(t['id']), (t['name'] as String?) ?? 'Topic'),
      ],
    );
  }

  List<String> _lessonsOf(SchoolCtx s, String topic) => [for (final l in s.db.select('SELECT id FROM lessons WHERE topic = ? ORDER BY position', [bytesOf(topic)])) hexOf(l['id'])];

  List<Widget> _topic(BuildContext context, SchoolCtx s, Cover cover, String topic, String name) {
    final c = widget.c;
    final lessons = [for (final l in s.db.select('SELECT id, name FROM lessons WHERE topic = ? ORDER BY position, name', [bytesOf(topic)])) (hexOf(l['id']), (l['name'] as String?) ?? 'Lesson')];
    final full = cover.topics.contains(topic);
    final some = !full && lessons.any((l) => cover.lessons.contains(l.$1));
    final open = _open.contains(topic);
    return [
      Item(
        key: ValueKey('topic-$topic'),
        icon: full ? Icons.check_box : (some ? LucideIcons.squareMinus : Icons.check_box_outline_blank),
        tint: full || some ? Tint.teal : Tint.muted,
        title: name,
        meta: lessons.isEmpty ? null : (full ? 'All ${plural(lessons.length, 'lesson')}' : '${lessons.where((l) => cover.lessons.contains(l.$1)).length} of ${lessons.length} lessons'),
        trailing: lessons.isEmpty
            ? null
            : Tip(
                icon: open ? LucideIcons.chevronUp : LucideIcons.chevronDown,
                label: open ? 'Close' : 'Lessons',
                hint: open ? 'Hide the lessons' : 'Choose single lessons',
                onPressed: () => setState(() => open ? _open.remove(topic) : _open.add(topic)),
              ),
        onTap: () {
          if (full || some) {
            cover.topics.remove(topic);
            for (final l in lessons) {
              cover.lessons.remove(l.$1);
            }
          } else {
            cover.topics.add(topic);
          }
          c.changed();
        },
      ),
      if (open)
        for (final l in lessons)
          Padding(
            padding: const EdgeInsets.only(left: 22),
            child: Item(
              key: ValueKey('lesson-${l.$1}'),
              icon: full || cover.lessons.contains(l.$1) ? Icons.check_box : Icons.check_box_outline_blank,
              tint: full || cover.lessons.contains(l.$1) ? Tint.teal : Tint.muted,
              title: l.$2,
              onTap: () {
                if (full) {
                  // one lesson off: the topic becomes the other lessons
                  cover.topics.remove(topic);
                  cover.lessons.addAll([for (final x in lessons) if (x.$1 != l.$1) x.$1]);
                } else if (cover.lessons.contains(l.$1)) {
                  cover.lessons.remove(l.$1);
                } else {
                  cover.lessons.add(l.$1);
                  if (lessons.every((x) => cover.lessons.contains(x.$1))) {
                    cover.topics.add(topic);
                    for (final x in lessons) {
                      cover.lessons.remove(x.$1);
                    }
                  }
                }
                c.changed();
              },
            ),
          ),
    ];
  }
}

/// On the last step: the papers with too few questions for their marks.
class QuestionsCheck extends StatelessWidget {
  const QuestionsCheck(this.c, {super.key, required this.onFix});
  final StepsCtl c;
  final VoidCallback onFix;
  @override
  Widget build(BuildContext context) {
    final papers = [
      for (final g in c.plan.grades)
        for (final s in c.plan.subjects[g] ?? const <PlanSubject>[])
          if (s.on)
            for (final p in s.papers) (s, p),
    ];
    if (papers.isEmpty) return const SizedBox.shrink();
    return FutureBuilder<List<(String, int, int, int)>>(
      future: Future.wait([
        for (final (s, p) in papers)
          supplyOf(c, c.plan.cover[p.id] ?? Cover()).then((v) => ('${s.name}${p.name.isEmpty ? '' : ' ${p.name}'}', p.marks, v.marks, marksNeeded(c, p.id))),
      ]),
      builder: (context, snap) {
        if (!snap.hasData) return const Padding(padding: EdgeInsets.only(top: 20), child: Note('Counting the questions…', tint: Tint.muted));
        final short = [for (final x in snap.data!) if (x.$3 < x.$2) x], tight = [for (final x in snap.data!) if (x.$3 >= x.$2 && x.$3 < x.$4) x];
        if (short.isEmpty && tight.isEmpty) return const Padding(padding: EdgeInsets.only(top: 20), child: Note('There are enough good questions for every paper.', tint: Tint.teal, icon: Icons.check_circle_outline));
        return Group(
          title: 'Questions',
          top: 20,
          children: [
            for (final x in short) Item(icon: Icons.warning_amber_rounded, tint: Tint.red, title: x.$1, meta: 'Only ${x.$3} marks of good questions for ${x.$2} marks', onTap: onFix),
            for (final x in tight) Item(icon: Icons.warning_amber_rounded, tint: Tint.amber, title: x.$1, meta: '${x.$3} marks of questions for papers that need ${x.$4}: tight', onTap: onFix),
          ],
        );
      },
    );
  }
}
