// Step 3 of an automatic exam: for each grade the subjects the school teaches there; for each subject its papers (those the curriculum has for this term,
// or the school's own: Paper 1, Paper 2, Practical), the time and the marks of each. Good values are filled in; one grade's can be copied to the others.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/ids.dart';
import '../screens/office_b_common.dart' show Field, sheet;
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'grade_fold.dart';
import 'plan.dart';
import 'steps_ctl.dart';

/// The line a closed grade shows: how many subjects, what they are out of, how long, and how many differ from that.
String planSummary(List<PlanSubject> all) {
  final on = [for (final s in all) if (s.on) s];
  if (all.isEmpty) return 'No subjects';
  if (on.isEmpty) return 'No subject chosen';
  final marks = <int, int>{}, minutes = <int, int>{};
  for (final s in on) {
    for (final p in s.papers) {
      marks[p.marks] = (marks[p.marks] ?? 0) + 1;
      minutes[p.minutes] = (minutes[p.minutes] ?? 0) + 1;
    }
  }
  int common(Map<int, int> m) => m.entries.reduce((a, b) => b.value > a.value ? b : a).key;
  final m = common(marks), t = common(minutes);
  final differ = on.where((s) => s.papers.length > 1 || s.papers.any((p) => p.marks != m || p.minutes != t)).length;
  final left = all.length - on.length;
  return [plural(on.length, 'subject'), 'out of $m, $t min${differ > 0 ? '; $differ differ' : ''}', if (left > 0) '$left left out'].join(', ');
}

class SubjectsStep extends StatefulWidget {
  const SubjectsStep(this.c, {super.key});
  final StepsCtl c;

  @override
  State<SubjectsStep> createState() => _SubjectsStepState();
}

class _SubjectsStepState extends State<SubjectsStep> {
  StepsCtl get c => widget.c;
  final _marks = <String, TextEditingController>{};
  final _minutes = <String, TextEditingController>{};

  @override
  void dispose() {
    for (final x in [..._marks.values, ..._minutes.values]) {
      x.dispose();
    }
    super.dispose();
  }

  TextEditingController _m(String key) => _marks.putIfAbsent(key, () => TextEditingController(text: '100'));
  TextEditingController _t(String key) => _minutes.putIfAbsent(key, () => TextEditingController(text: '120'));

  /// Every paper of these grades takes this number of marks (or minutes).
  void _apply(Iterable<String> grades, TextEditingController from, {required bool marks}) {
    final v = int.tryParse(from.text.trim());
    if (v == null || v < (marks ? 1 : 5) || v > (marks ? 1000 : 600)) return toast(marks ? 'Type a number from 1 to 1000.' : 'Type the minutes, from 5 to 600.', bad: true);
    for (final g in grades) {
      for (final sub in c.plan.subjects[g] ?? const <PlanSubject>[]) {
        for (final p in sub.papers) {
          marks ? p.marks = v : p.minutes = v;
        }
      }
    }
    c.changed();
  }

  String _summary(PlanSubject s) => s.papers.map((p) => '${p.name.isEmpty ? 'One paper' : p.name} · ${p.marks} marks · ${p.minutes} min').join('   ');

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final names = {for (final g in gradesWithClasses(s.db)) g.$1: g.$2};
    if (c.plan.grades.isEmpty) return const Note('Choose the grades first.', tint: Tint.amber, icon: Icons.warning_amber_rounded);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Note('The subjects the school teaches in each grade. For each paper say how long it lasts and how many marks it has.', tint: Tint.muted),
        const SizedBox(height: 14),
        CardList([
          AllOutOfRow(label: 'All subjects out of', controller: _m('all'), onApply: () => _apply(c.plan.grades, _m('all'), marks: true)),
          AllOutOfRow(label: 'All papers last (minutes)', controller: _t('all'), onApply: () => _apply(c.plan.grades, _t('all'), marks: false)),
        ]),
        // the grades are listed closed, each with one line of what is set in it; a tap opens one and closes the other
        GradeFolds(
          top: 14,
          items: [
            for (final g in c.plan.grades)
              GradeFoldItem(
                id: g,
                title: names[g] ?? 'Grade',
                summary: planSummary(c.plan.subjects[g] ?? const []),
                body: (context) => foldRows([
                  AllOutOfRow(label: 'All ${names[g] ?? 'Grade'} subjects out of', controller: _m(g), onApply: () => _apply([g], _m(g), marks: true)),
                  AllOutOfRow(label: 'All ${names[g] ?? 'Grade'} papers last (minutes)', controller: _t(g), onApply: () => _apply([g], _t(g), marks: false)),
                  if ((c.plan.subjects[g] ?? const []).isEmpty) Padding(padding: const EdgeInsets.all(16), child: Text('The school teaches no subject here yet.', style: Ex.text(size: 14, color: kMuted))),
                  for (final sub in c.plan.subjects[g] ?? const <PlanSubject>[])
                    Item(
                      icon: sub.on ? Icons.check_box : Icons.check_box_outline_blank,
                      tint: sub.on ? Tint.teal : Tint.muted,
                      title: sub.name,
                      meta: sub.on ? _summary(sub) : 'Not in this exam',
                      trailing: sub.on ? Tip(icon: Icons.edit_outlined, label: 'Edit', hint: 'Papers, time and marks', onPressed: () => _edit(context, g, sub)) : null,
                      onTap: () {
                        sub.on = !sub.on;
                        c.changed();
                      },
                    ),
                  if (c.plan.grades.length > 1)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Padding(padding: const EdgeInsets.fromLTRB(8, 4, 8, 4), child: Tip(icon: Icons.copy_outlined, label: 'Copy', hint: '${names[g] ?? 'Grade'}: copy these papers to other grades', onPressed: () => _copy(context, g, names))),
                    ),
                ]),
              ),
          ],
        ),
      ],
    );
  }

  Future<void> _copy(BuildContext context, String from, Map<String, String> names) async {
    final others = [for (final g in c.plan.grades) if (g != from) g];
    final picked = await sheet<List<String>>(
      context,
      title: 'Copy to other grades',
      builder: (x) => _CopySheet(names: names, others: others),
    );
    if (picked == null || picked.isEmpty) return;
    final n = copyPapers(School.of(context).db, c.plan, from, picked);
    c.changed();
    toast(n == 0 ? 'No subject has the same name in those grades.' : 'Copied to ${plural(n, 'subject')}.');
  }

  Future<void> _edit(BuildContext context, String grade, PlanSubject sub) async {
    if (!context.mounted) return;
    final ok = await sheet<bool>(context, title: sub.name, builder: (x) => PaperEditor(subject: sub, onGone: (id) => c.plan.cover.remove(id), onNew: (id) => c.plan.cover[id] = c.plan.cover[sub.papers.first.id]?.copy() ?? Cover()));
    if (ok == true) c.changed();
  }
}

class _CopySheet extends StatefulWidget {
  const _CopySheet({required this.names, required this.others});
  final Map<String, String> names;
  final List<String> others;
  @override
  State<_CopySheet> createState() => _CopySheetState();
}

class _CopySheetState extends State<_CopySheet> {
  late final _on = {...widget.others};
  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text('Subjects with the same name get these papers.', style: Ex.text(size: 14, color: kMuted)),
      const SizedBox(height: 8),
      for (final g in widget.others)
        Item(
          icon: _on.contains(g) ? Icons.check_box : Icons.check_box_outline_blank,
          tint: _on.contains(g) ? Tint.teal : Tint.muted,
          title: widget.names[g] ?? 'Grade',
          onTap: () => setState(() => _on.contains(g) ? _on.remove(g) : _on.add(g)),
        ),
      const SizedBox(height: 14),
      FilledButton(style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)), onPressed: _on.isEmpty ? null : () => Navigator.of(context).pop(_on.toList()), child: const Text('Copy')),
    ],
  );
}

/// The papers of one subject: name, marks and minutes of each; add one, take one away.
class PaperEditor extends StatefulWidget {
  const PaperEditor({super.key, required this.subject, required this.onGone, required this.onNew});
  final PlanSubject subject;
  final void Function(String paper) onGone;
  final void Function(String paper) onNew;
  @override
  State<PaperEditor> createState() => _PaperEditorState();
}

class _PaperEditorState extends State<PaperEditor> {
  final _name = <String, TextEditingController>{}, _marks = <String, TextEditingController>{}, _minutes = <String, TextEditingController>{};

  void _make(PlanPaper p) {
    _name[p.id] = TextEditingController(text: p.name);
    _marks[p.id] = TextEditingController(text: '${p.marks}');
    _minutes[p.id] = TextEditingController(text: '${p.minutes}');
  }

  @override
  void initState() {
    super.initState();
    widget.subject.papers.forEach(_make);
  }

  @override
  void dispose() {
    for (final x in [..._name.values, ..._marks.values, ..._minutes.values]) {
      x.dispose();
    }
    super.dispose();
  }

  void _read() {
    for (final p in widget.subject.papers) {
      p.name = _name[p.id]!.text.trim();
      p.marks = (int.tryParse(_marks[p.id]!.text.trim()) ?? p.marks).clamp(1, 1000);
      p.minutes = (int.tryParse(_minutes[p.id]!.text.trim()) ?? p.minutes).clamp(5, 600);
    }
  }

  void _add() {
    _read();
    final list = widget.subject.papers;
    if (list.length == 1 && list.first.name.isEmpty) {
      list.first.name = 'Paper 1';
      _name[list.first.id]!.text = 'Paper 1';
    }
    final base = list.isEmpty ? null : list.last;
    final p = PlanPaper(id: hexOf(newId()), name: 'Paper ${list.length + 1}', marks: base?.marks ?? 100, minutes: base?.minutes ?? 120);
    setState(() {
      list.add(p);
      _make(p);
    });
    widget.onNew(p.id);
  }

  void _remove(PlanPaper p) {
    _read();
    setState(() {
      widget.subject.papers.remove(p);
      if (widget.subject.papers.length == 1 && RegExp(r'^Paper \d$').hasMatch(widget.subject.papers.first.name)) {
        widget.subject.papers.first.name = '';
        _name[widget.subject.papers.first.id]!.text = '';
      }
    });
    widget.onGone(p.id);
  }

  @override
  Widget build(BuildContext context) {
    final list = widget.subject.papers;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final p in list)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (list.length > 1 || p.name.isNotEmpty) Field(label: 'Paper', child: ExTextField(controller: _name[p.id], decoration: const InputDecoration(hintText: 'Paper 1, Practical…'), maxLength: 30)),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: Field(label: 'Marks', child: ExTextField(controller: _marks[p.id], keyboardType: TextInputType.number, maxLength: 4))),
                    const SizedBox(width: 12),
                    Expanded(child: Field(label: 'Minutes', child: ExTextField(controller: _minutes[p.id], keyboardType: TextInputType.number, maxLength: 3))),
                  ],
                ),
                ExSwitchTile(
                  title: Text('A practical', style: Ex.text(size: 15)),
                  value: p.practical,
                  onChanged: (v) => setState(() => p.practical = v),
                ),
                if (list.length > 1) Align(alignment: Alignment.centerLeft, child: Tip(icon: Icons.delete_outline, label: 'Remove this paper', danger: true, onPressed: () => _remove(p))),
              ],
            ),
          ),
        Align(alignment: Alignment.centerLeft, child: Tip(icon: Icons.add, label: 'Another paper', onPressed: _add)),
        const SizedBox(height: 14),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          onPressed: () {
            _read();
            Navigator.of(context).pop(true);
          },
          child: const Text('Done'),
        ),
      ],
    );
  }
}
