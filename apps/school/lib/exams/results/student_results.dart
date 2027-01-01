// A student's exams, by term, for the Exams tab of the student's page: each with its total, grade and position (where the person may see them); a tap
// opens the subjects. Staff see it worked out from the marks, a subject teacher only their subjects, a family only what was published on report cards.

import 'dart:async';

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare, Stat;
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import '../../analytics/dataset.dart';
import '../../analytics/engine.dart' show LineScore;
import '../../analytics/load.dart';
import '../../analytics/merit.dart';
import '../../analytics/model.dart';
import '../../analytics/rights.dart';
import '../../analytics/student.dart';
import '../../ui/charts.dart' show Viz;
import '../../ui/kit.dart';
import '../../ui/scope.dart';

class StudentExams extends StatefulWidget {
  const StudentExams({super.key, required this.student, this.term});

  /// Hex ids. [term] limits the list to that term.
  final String student;
  final String? term;
  @override
  State<StudentExams> createState() => _StudentExamsState();
}

class _Line {
  _Line(this.exam, this.term, this.total, this.possible, this.mean, this.grade, this.gradeSwatch, this.position, this.of, this.subjects);
  final AExam exam;
  final ATerm? term;
  final int? total, possible, mean;
  final String? grade;

  /// The swatch the grade is shown in.
  final int? gradeSwatch;
  final int? position, of;

  /// name, shown mark, grade, the swatch of the grade
  final List<(String, String, String?, int?)> subjects;
}

class _StudentExamsState extends State<StudentExams> {
  List<_Line>? _lines;
  bool _denied = false;
  StreamSubscription<Set<String>>? _sub;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final s = School.of(context);
    _sub = s.db.changes.listen((t) {
      if (t.any(analysisTables.contains) && mounted) _load();
    });
    _load();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final s = School.of(context);
    final an = Analytics.of(s.db);
    await an.datasetLater();
    if (!mounted) return;
    final ds = an.dataset;
    final reach = an.keep('reach|${s.me}|${identityHashCode(s.access)}', () => reachOf(s.access, ds));
    final out = <_Line>[];
    var denied = false;
    final id = widget.student;
    if (reach.ownChild(id) && !reach.staff) {
      for (final p in familyHistory(ds, id)) {
        final scale = ds.scaleOf(p.grade.id);
        out.add(_Line(p.exam, ds.term(p.exam.term), null, null, p.mean, p.bandLabel, scale.swatchByLabel(p.bandLabel), p.rank, p.rank == null ? null : p.cohort, [
          for (final e in p.subjects.entries) (p.names[e.key] ?? e.key, pc(e.value), p.subjectBands[e.key], scale.swatchByLabel(p.subjectBands[e.key])),
        ]..sort((a, b) => a.$1.compareTo(b.$1))));
      }
    } else if (reach.staff) {
      for (final p in an.lens.history(id)) {
        final g = an.lens.grade(p.exam.id, p.grade.id);
        if (g == null) continue;
        final e = p.entry;
        final whole = reach.seesClass(e.cls);
        final only = reach.subjectsIn[e.cls];
        if (!whole && (only == null || only.isEmpty)) continue;
        final lines = [for (final l in e.lines.entries) if (whole || only!.contains(l.key)) l];
        final sub = [
          for (final l in lines)
            (ds.subject(l.key)?.name ?? '', _mark(g.subjects[l.key]?.outOf, l.value), l.value.band?.label, l.value.band == null ? null : g.scale.swatchOf(l.value.band!)),
        ]..sort((a, b) => a.$1.compareTo(b.$1));
        final t = whole ? totalOf(g, e) : (total: null, possible: null);
        out.add(_Line(p.exam, ds.term(p.exam.term), t.total, t.possible, whole ? e.mean : null, whole ? e.band?.label : null, whole && e.band != null ? g.scale.swatchOf(e.band!) : null, whole ? e.rank : null, whole && e.rank != null ? e.cohort : null, sub));
      }
    } else {
      denied = true;
    }
    out.sort((a, b) => b.exam.starts.compareTo(a.exam.starts));
    setState(() {
      _lines = [for (final l in out) if (widget.term == null || l.exam.term == widget.term) l];
      _denied = denied;
    });
  }

  static String _mark(int? outOf, LineScore l) => outOf == null ? pc(l.score) : '${l.got} / $outOf';

  @override
  Widget build(BuildContext context) {
    final v = Viz.of(context);
    final lines = _lines;
    if (lines == null) return const Padding(padding: EdgeInsets.all(24), child: Center(child: ExSpinner()));
    if (_denied) return const Note('You may not see the exam results of this student.', tint: Tint.muted);
    if (lines.isEmpty) return const Note('No exam results yet.', tint: Tint.muted);
    final out = <Widget>[];
    ATerm? last;
    var first = true;
    for (final l in lines) {
      if (first || last?.id != l.term?.id) {
        out.add(Padding(padding: EdgeInsets.only(top: first ? 0 : 18, bottom: 8), child: Text(l.term?.name ?? 'Other', style: Ex.heading(size: 15, color: v.muted))));
        last = l.term;
        first = false;
      }
      out.add(Padding(padding: const EdgeInsets.only(bottom: 8), child: _ExamRow(l)));
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: out);
  }
}


class _ExamRow extends StatefulWidget {
  const _ExamRow(this.line);
  final _Line line;
  @override
  State<_ExamRow> createState() => _ExamRowState();
}

class _ExamRowState extends State<_ExamRow> {
  bool _open = false;
  @override
  Widget build(BuildContext context) {
    final v = Viz.of(context);
    final l = widget.line;
    final date = DateFormat('d MMM').format(DateTime.fromMillisecondsSinceEpoch(l.exam.starts));
    final bits = [
      if (l.total != null) 'Total ${meritNumber(l.total)} of ${meritNumber(l.possible)}',
      if (l.mean != null) 'mean ${pc(l.mean, digits: 1)}',
      if (l.position != null) 'position ${l.position}${l.of == null ? '' : ' of ${l.of}'}',
    ];
    return Container(
      decoration: BoxDecoration(color: v.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: v.grid)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            expanded: _open,
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: l.subjects.isEmpty ? null : () => setState(() => _open = !_open),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 56),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(l.exam.name, style: Ex.text(size: 15, weight: FontWeight.w700, color: v.ink)),
                            Text([date, ...bits].join(' · '), style: Ex.text(size: 13, color: v.muted, height: 1.35)),
                          ],
                        ),
                      ),
                      if (l.grade != null) GradeChip(l.grade!, swatchNumber: l.gradeSwatch),
                      if (l.grade != null) const SizedBox(width: 4),
                      if (l.subjects.isNotEmpty) Icon(_open ? LucideIcons.chevronUp : LucideIcons.chevronDown, size: 18, color: v.muted),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (_open)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
              child: Column(
                children: [
                  Container(height: 1, color: v.grid),
                  for (final s in l.subjects)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          Expanded(child: Text(s.$1, style: Ex.text(size: 14, color: v.ink))),
                          Text(s.$2, style: Ex.text(size: 14, weight: FontWeight.w600, color: v.ink)),
                          SizedBox(width: 56, child: s.$3 == null ? null : Align(alignment: Alignment.centerRight, child: GradeChip(s.$3!, swatchNumber: s.$4, small: true))),
                        ],
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
