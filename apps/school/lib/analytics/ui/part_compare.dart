// Compare: any two or more exams, classes, terms or years, the same students only or all of them.

import 'package:material_ui/material_ui.dart' hide Icons;

import '../../exams/types_data.dart' show typeName;
import '../../ui/charts.dart';
import '../../ui/kit.dart';
import '../compare.dart';
import '../model.dart';
import 'common.dart';
import 'env.dart';

class ComparePart extends StatefulWidget {
  const ComparePart(this.env, {super.key});
  final Env env;
  @override
  State<ComparePart> createState() => _ComparePartState();
}

class _ComparePartState extends State<ComparePart> {
  CompareBy _by = CompareBy.exams;
  List<String> _picked = const [];
  bool _same = false;
  String? _forKey;

  @override
  Widget build(BuildContext context) {
    final env = widget.env, c = env.c, sel = env.sel;
    final gid = sel.grade;
    if (gid == null) return const SizedBox.shrink();
    final v = Viz.of(context);
    final grade = c.ds.grade(gid)!;
    final sees = c.reach.everything || c.reach.seesGrade(gid) ? null : (String k) => c.reach.seesClass(k);
    final examsOfGrade = [for (final e in c.lens.comparable(gid).reversed) if (c.has(e.id, gid)) e];
    final type = c.ds.exam(sel.exam ?? '')?.type ?? 1;
    final terms = [for (final t in {for (final e in examsOfGrade) if (e.written) e.term}) ?c.ds.term(t)]..sort((a, b) => b.starts.compareTo(a.starts));
    final byName = c.lens.examsOfGradeName(grade.name).reversed.toList();
    final classes = c.classes(gid);
    final choices = switch (_by) {
      CompareBy.exams => [for (final e in examsOfGrade) ExChoice(e.id, c.ds.examTitle(e), hint: [?c.ds.term(e.term)?.name, if (!e.written) typeName(e.type)].join(' · '))],
      CompareBy.classes => [for (final k in classes) ExChoice(k.id, k.name)],
      CompareBy.terms => [for (final t in terms) ExChoice(t.id, t.name)],
      CompareBy.years => [for (final e in byName) ExChoice(e.id, '${e.name}, ${c.ds.term(e.term)?.year ?? ''}')],
    };
    // a new kind of comparison starts from its own default picks
    final key = '$_by|$gid|${sel.exam}';
    if (_forKey != key) {
      _forKey = key;
      _picked = switch (_by) {
        // like with like to begin with: a consolidated exam is not put beside its own parts unless somebody asks for it
        CompareBy.exams => [for (final e in examsOfGrade.where((e) => e.type == type).take(3)) e.id],
        CompareBy.classes => [for (final k in classes.take(4)) k.id],
        CompareBy.terms => [for (final t in terms.take(3)) t.id],
        CompareBy.years => [for (final e in byName.where((e) => e.name == c.ds.exam(sel.exam ?? '')?.name).take(3)) e.id],
      };
    }
    final picked = [for (final p in _picked) if (choices.any((x) => x.value == p)) p];
    Comparison? result;
    if (picked.length >= 2) {
      result = switch (_by) {
        CompareBy.exams => compareExams(c.lens, gid, picked, cls: sel.cls, sameOnly: _same, sees: sees),
        CompareBy.classes => compareClasses(c.lens, sel.exam!, gid, picked),
        CompareBy.terms => compareTerms(c.lens, gid, picked, cls: sel.cls, sameOnly: _same, sees: sees),
        CompareBy.years => compareYears(c.lens, grade.name, picked, cls: sel.cls, sees: sees),
      };
    }
    // a line over time joins exams of one type only: a consolidated exam beside its parts would count them twice
    final line = _by == CompareBy.terms || {for (final p in picked) c.ds.exam(p)?.type}.length == 1;
    final scale = c.ds.scaleOf(gid);
    final canSame = _by == CompareBy.exams || _by == CompareBy.terms;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 14),
        Segments<CompareBy>(
          items: const [(CompareBy.exams, 'Exams'), (CompareBy.classes, 'Classes'), (CompareBy.terms, 'Terms'), (CompareBy.years, 'Years')],
          value: _by,
          expand: false,
          onChanged: (b) => setState(() => _by = b),
        ),
        const SizedBox(height: 12),
        ExSelectMany<String>(
          label: switch (_by) { CompareBy.exams => 'Exams to compare', CompareBy.classes => 'Classes to compare', CompareBy.terms => 'Terms to compare', CompareBy.years => 'The same exam in these years' },
          choices: choices,
          values: picked,
          onChanged: (x) => setState(() => _picked = x),
        ),
        if (canSame) ExSwitchTile(title: const Text('The same students only'), subtitle: const Text('Leave out students who are not in every one of these.'), value: _same, onChanged: (x) => setState(() => _same = x)),
        if (result == null || result.rows.length < 2)
          const Padding(padding: EdgeInsets.only(top: 16), child: Note('Choose two or more to see them side by side.', tint: Tint.muted))
        else ...[
          if (result.note != null) Padding(padding: const EdgeInsets.only(top: 12), child: Note(result.note!, tint: Tint.muted)),
          if (result.sameOnly) Padding(padding: const EdgeInsets.only(top: 12), child: Note('${students(result.same)} are in every one of these. Only they are counted.', tint: Tint.teal)),
          if (_by != CompareBy.classes && !line)
            const Padding(padding: EdgeInsets.only(top: 12), child: Note('These are exams of different types. A consolidated exam or a year average is made out of others, so they are not joined in a line over time.', tint: Tint.muted)),
          if (_by != CompareBy.classes && line && result.rows.length >= 2)
            Block(
              title: 'The mean over ${_by == CompareBy.terms ? 'terms' : _by == CompareBy.years ? 'years' : 'exams'}',
              child: LineChart(
                labels: [for (final r in result.rows) r.label],
                series: [LineSeries(sel.cls == null ? grade.name : c.name(sel.cls), [for (final r in result.rows) r.n == 0 ? null : r.stat.mean / 100])],
                yTitle: 'Mean, %',
                summary: 'Mean of ${[for (final r in result.rows) '${r.label} ${pc(r.stat.mean)}'].join(', ')}.',
              ),
            ),
          Block(
            title: 'Side by side',
            about: 'Mean of each, with the middle half of the students and how many were counted.',
            child: HBars(
              rows: [
                for (final r in result.rows)
                  BarRow(r.label, r.n == 0 ? null : r.stat.mean / 100, sub: '${students(r.n)}${r.n == 0 ? '' : ' · middle half ${pc(r.stat.q1)} to ${pc(r.stat.q3)} · middle student ${pc(r.stat.median)}'}', note: r.n == 0 ? '—' : pc(r.stat.mean, digits: 1)),
              ],
              summary: 'Mean of ${[for (final r in result.rows) '${r.label} ${pc(r.stat.mean)}'].join(', ')}.',
            ),
          ),
          Block(
            title: 'Grades',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final r in result.rows) StackRow(label: r.label, sub: students(r.n), parts: bandParts(v, scale, r.bands)),
                const SizedBox(height: 6),
                BandKey(scale),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
