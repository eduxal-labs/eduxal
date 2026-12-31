// Who needs attention: students who fell most, rose most, are close below the next grade, are strong but weak in one subject, are under the
// pass line in several subjects, or missed papers; each with the reason in numbers and a suggestion, as lists by class. A teacher who sees
// only some subjects gets only what those subjects say.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare, Stat;
import 'package:material_ui/material_ui.dart' hide Icons;

import '../../ui/charts.dart';
import '../../ui/kit.dart';
import '../attention.dart';
import '../model.dart';
import 'common.dart';
import 'env.dart';

class AttentionPart extends StatefulWidget {
  const AttentionPart(this.env, {super.key});
  final Env env;
  @override
  State<AttentionPart> createState() => _AttentionPartState();
}

class _AttentionPartState extends State<AttentionPart> {
  final _open = <String>{};

  @override
  Widget build(BuildContext context) {
    final env = widget.env, c = env.c, sel = env.sel;
    final e = sel.exam, gid = sel.grade;
    if (e == null || gid == null) return const SizedBox.shrink();
    final g = c.lens.grade(e, gid);
    if (g == null) return const SizedBox.shrink();
    final v = Viz.of(context);
    final beforeExam = c.lens.before(e, gid);
    final prev = beforeExam == null ? null : c.lens.grade(beforeExam.id, gid);
    final classes = [for (final k in c.classes(gid)) if (sel.cls == null || k.id == sel.cls) k];
    final whole = [for (final k in classes) if (c.reach.seesClass(k.id)) k];
    final partial = [for (final k in classes) if (!c.reach.seesClass(k.id) && c.reach.touchesClass(k.id)) k];
    final att = attentionFor(c.ds, g, before: prev);
    final children = <Widget>[const SizedBox(height: 14)];
    children.add(Note(
      'These lists come from fixed rules: a fall or rise of ${(moveLine / 100).round()} points or more, a mean within ${(closeLine / 100).round()} points of the next grade, a subject ${(dipLine / 100).round()} points under the student\'s own mean, a subject under ${pc(passLine)}.',
      tint: Tint.muted,
      icon: LucideIcons.listChecks,
    ));
    var any = false;
    for (final why in Why.values) {
      final sections = <Widget>[];
      var count = 0;
      for (final k in whole) {
        final flags = att.byClass[k.id]?[why] ?? const <Flag>[];
        if (flags.isEmpty) continue;
        count += flags.length;
        final key = '${why.name}|${k.id}';
        final all = _open.contains(key);
        final shown = all ? flags : flags.take(5).toList();
        sections.add(
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('${k.name} · ${students(flags.length)}', style: Ex.text(size: 13, weight: FontWeight.w700, color: v.muted)),
                for (final f in shown) _FlagTile(f: f, env: env),
                if (flags.length > 5)
                  TextButton(
                    style: TextButton.styleFrom(minimumSize: const Size(44, 44)),
                    onPressed: () => setState(() => all ? _open.remove(key) : _open.add(key)),
                    child: Text(all ? 'Show fewer' : 'Show all ${flags.length}'),
                  ),
              ],
            ),
          ),
        );
      }
      if (sections.isEmpty) continue;
      any = true;
      children.add(Block(title: '${why.titleIn(g)} · $count', about: why == Why.missed && g.blend ? 'Too little is there in the exams this one is made of.' : _about(why), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: sections)));
    }
    // a teacher: the students under the pass line in the subjects they see
    for (final k in partial) {
      final cr = g.classes[k.id];
      if (cr == null) continue;
      final rows = <Widget>[];
      for (final sub in c.subjects(e, gid, cls: k.id)) {
        final low = [for (final s in cr.students) if ((s.lines[sub.id]?.score ?? 10000) < passLine) s]..sort((a, b) => a.lines[sub.id]!.score.compareTo(b.lines[sub.id]!.score));
        if (low.isEmpty) continue;
        rows.add(Text('${sub.name} · ${students(low.length)} under ${pc(passLine)}', style: Ex.text(size: 13, weight: FontWeight.w700, color: v.muted)));
        for (final s in low.take(8)) {
          rows.add(Item(icon: LucideIcons.user, tint: Tint.red, title: s.student.name, meta: '${sub.name} ${pc(s.lines[sub.id]!.score)}. Look at the topics this student missed and give practice on them.'));
        }
      }
      if (rows.isNotEmpty) {
        any = true;
        children.add(Block(title: 'Under the pass line · ${k.name}', about: 'In the subjects you teach.', child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: rows)));
      }
    }
    if (!any) children.add(Padding(padding: const EdgeInsets.only(top: 20), child: Note('No student is on any of these lists in ${c.ds.exam(e)!.name}.', tint: Tint.teal, icon: LucideIcons.circleCheck)));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children);
  }

  String _about(Why w) => switch (w) {
    Why.fell => 'The mean went down by ${(moveLine / 100).round()} points or more since the exam before.',
    Why.rose => 'The mean went up by ${(moveLine / 100).round()} points or more since the exam before.',
    Why.close => 'A few marks under the next grade.',
    Why.oneWeak => 'A mean at or above the grade\'s, but one subject ${(dipLine / 100).round()} points or more under it.',
    Why.failing => 'Three subjects under ${pc(passLine)}, or half of their subjects (two at least).',
    Why.missed => 'A paper with no mark: absent, or not entered yet.',
  };
}

class _FlagTile extends StatelessWidget {
  const _FlagTile({required this.f, required this.env});
  final Flag f;
  final Env env;
  @override
  Widget build(BuildContext context) {
    final v = Viz.of(context);
    return InkWell(
      onTap: () => env.open(PageTab.student, student: f.student.student.id, cls: f.student.cls),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(f.student.student.name, style: Ex.text(size: 14.5, weight: FontWeight.w700, color: v.ink)),
              const SizedBox(height: 2),
              Text(f.reason, style: Ex.text(size: 13.5, color: v.ink, height: 1.4)),
              const SizedBox(height: 2),
              Text('Next: ${f.suggestion}', style: Ex.text(size: 13, color: v.muted, height: 1.4)),
            ],
          ),
        ),
      ),
    );
  }
}
