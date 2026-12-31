// Making a consolidated exam or a year average: its name and term, the exams it is made of with the weight of each (equal at first, adding up to 100%), and what is done
// with a student who has no mark in one of them. Nothing is sat, so there are no papers, dates of sitting or exam timetable to set. Automatic: the app works every mark out and
// follows the exams until publishing. Record keeping: it starts with the worked out marks and the school types or imports its own.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../screens/office_b_common.dart' show Field;
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'blend_page.dart';
import 'exam_data.dart';
import 'types_data.dart';

const _day = 86400000;

class _Pick {
  _Pick(this.exam, int weight) : weight = TextEditingController(text: weightText(weight));
  final String exam;
  final TextEditingController weight;
}

class BlendSetupPage extends StatefulWidget {
  const BlendSetupPage({super.key, this.term, this.termName, this.type = typeConsolidated, this.kind = kindAutomatic, this.exam});

  /// A new exam for this term; or the exam being changed.
  final String? term;
  final String? termName;
  final int type;
  final int kind;
  final String? exam;

  @override
  State<BlendSetupPage> createState() => _BlendSetupPageState();
}

class _BlendSetupPageState extends State<BlendSetupPage> {
  final _name = TextEditingController();
  final _picks = <_Pick>[];
  String? _term;
  late int _type = widget.type;
  late int _kind = widget.kind;
  var _missing = missingScale;
  var _least = 50;
  var _agree = false;
  var _own = false;
  var _ready = false;
  var _saving = false;
  var _published = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    for (final p in _picks) {
      p.weight.dispose();
    }
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    _ready = true;
    final db = School.of(context).db;
    if (widget.exam != null) {
      final e = db.first('SELECT * FROM exams WHERE id = ?', [bytesOf(widget.exam!)]);
      _name.text = (e?['name'] as String?) ?? '';
      _term = e == null ? null : hexOf(e['term']);
      _type = examTypeOf(e);
      _kind = (e?['kind'] as int?) ?? kindAutomatic;
      _published = ((e?['status'] as int?) ?? 0) >= 4;
      final r = ruleOf(db, widget.exam!);
      _missing = r?.missing ?? missingScale;
      _least = r?.least ?? 50;
      _agree = r?.agreed ?? false;
      _own = true;
      for (final s in sourcesOf(db, widget.exam!)) {
        _picks.add(_Pick(s.exam, s.weight));
      }
    } else {
      _term = widget.term;
      if (_type == typeYear && _term != null) {
        final ids = defaultYearSources(db, term: _term!);
        if (ids.length >= 2) _setPicks(ids);
      }
    }
  }

  void _setPicks(List<String> ids) {
    final keep = {for (final p in _picks) p.exam: p};
    final w = equalWeights(ids.length);
    final next = <_Pick>[];
    for (final (i, id) in ids.indexed) {
      final old = keep.remove(id);
      if (old != null) {
        if (!_own) old.weight.text = weightText(w[i]);
        next.add(old);
      } else {
        next.add(_Pick(id, w[i]));
      }
    }
    for (final p in keep.values) {
      p.weight.dispose();
    }
    _picks
      ..clear()
      ..addAll(next);
    if (!_own) {
      for (final (i, p) in _picks.indexed) {
        p.weight.text = weightText(w[i]);
      }
    }
  }

  void _toggle(String exam) {
    setState(() {
      _error = null;
      final ids = [for (final p in _picks) p.exam];
      ids.contains(exam) ? ids.remove(exam) : ids.add(exam);
      _setPicks(ids);
    });
  }

  void _equal() {
    setState(() {
      _own = false;
      final w = equalWeights(_picks.length);
      for (final (i, p) in _picks.indexed) {
        p.weight.text = weightText(w[i]);
      }
    });
  }

  int get _total => _picks.fold<int>(0, (t, p) => t + (parseWeight(p.weight.text) ?? 0));
  bool get _weightsOk => _picks.every((p) => parseWeight(p.weight.text) != null && parseWeight(p.weight.text)! > 0) && _total == whole;

  Future<void> _save() async {
    final s = School.of(context);
    final db = s.db;
    final name = _name.text.trim();
    if (name.isEmpty) return setState(() => _error = 'Give the exam a name.');
    if (_term == null) return setState(() => _error = 'Choose the term. Add it in Academics if it is not there.');
    final many = _picks.length >= 2;
    if (!many && !(_kind == kindKept && _picks.isEmpty)) return setState(() => _error = _kind == kindKept ? 'Choose two or more exams, or none to type the marks yourselves.' : 'Choose two or more exams.');
    if (many && !_weightsOk) return setState(() => _error = 'The weights must add up to 100%. They add up to ${weightText(_total)}%.');
    final ids = [for (final p in _picks) p.exam];
    final problem = many ? sourceProblem(db, exam: widget.exam, term: _term!, sources: ids) : null;
    if (problem != null) return setState(() => _error = problem);
    final twice = many ? twiceWarning(db, ids) : null;
    if (twice != null && !_agree) return setState(() => _error = '$twice Switch on "Count it twice anyway" to go on, or take one of them out.');
    setState(() {
      _error = null;
      _saving = true;
    });
    final id = widget.exam == null ? newId() : bytesOf(widget.exam!);
    final today = DateTime.now().toUtc();
    final starts = DateTime.utc(today.year, today.month, today.day).millisecondsSinceEpoch;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (widget.exam == null) {
      s.sync.act(
        'exam_work',
        'start',
        ExamWorkStart(id: id, name: name, term: bytesOf(_term!), starts: Int64(starts), ends: Int64(starts + _day - 1), kind: Int64(_kind), type: Int64(_type)),
        what: 'Start the exam $name',
        local: (l) {
          l.put('exams', {'id': id, 'name': name, 'term': bytesOf(_term!), 'starts': starts, 'ends': starts + _day - 1, 'status': 3, 'staff': s.meBytes, 'created': now, 'updated': now, 'kind': _kind, 'type': _type});
          l.put('exam_setups', {'exam': id, 'kind': _kind, 'step': 0, 'staff': s.meBytes, 'created': now, 'updated': now});
        },
      );
    } else {
      final was = db.value('SELECT name FROM exams WHERE id = ?', [id]);
      if (was != name) {
        s.sync.act('exams', 'edit', ExamsEdit(id: id, name: name), what: 'Change the exam $name', local: (l) => l.put('exams', {'id': id, 'name': name, 'updated': now}));
      }
    }
    if (many) {
      final weights = [for (final p in _picks) parseWeight(p.weight.text)!];
      s.sync.act(
        'exam_work',
        'sources',
        ExamWorkSources(
          exam: id,
          sources: [for (final (i, p) in _picks.indexed) ExamWorkSources_SourcesItem(source: bytesOf(p.exam), weight: Int64(weights[i]))],
          missing: Int64(_missing),
          least: Int64(_least),
          agree: _agree ? true : null,
        ),
        what: 'Set what $name is made of',
        local: (l) {
          for (final old in db.select('SELECT source FROM exam_sources WHERE exam = ?', [id])) {
            if (!ids.contains(hexOf(old['source']))) l.remove('exam_sources', {'exam': id, 'source': old['source']});
          }
          l.put('exam_rules', {'exam': id, 'type': _type, 'missing': _missing, 'least': _least, 'agreed': _agree ? 1 : 0, 'staff': s.meBytes, 'created': now, 'updated': now});
          for (final (i, p) in _picks.indexed) {
            l.put('exam_sources', {'exam': id, 'source': bytesOf(p.exam), 'weight': weights[i], 'position': i});
          }
          localBlend(l, db, hexOf(id), kept: _kind == kindKept);
        },
      );
    }
    done(widget.exam == null ? '$name is ready.' : 'Saved.', offline: !s.sync.online);
    if (!mounted) return;
    if (widget.exam == null) {
      goReplace<void, void>(context, BlendExamPage(exam: hexOf(id)));
    } else {
      Navigator.of(context).maybePop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final db = s.db;
    final terms = db.select('SELECT id, name FROM terms ORDER BY starts');
    final choices = _term == null ? const <({String id, String name, int type, int term, String termName, int status})>[] : sourceChoices(db, term: _term!, exam: widget.exam);
    final wide = isWide(context);
    final ids = [for (final p in _picks) p.exam];
    final problem = _picks.length >= 2 && _term != null ? sourceProblem(db, exam: widget.exam, term: _term!, sources: ids) : null;
    final twice = _picks.length >= 2 && problem == null ? twiceWarning(db, ids) : null;
    final year = _type == typeYear;
    final total = _total;
    final form = <Widget>[
      const SizedBox(height: 6),
      if (_published) const Padding(padding: EdgeInsets.only(bottom: 14), child: Note('This exam is published, so what it is made of cannot change. Work its marks out again from its page if the exams it is made of have changed.', tint: Tint.amber, icon: Icons.warning_amber_rounded)),
      Field(
        label: 'Name',
        child: ExTextField(controller: _name, decoration: InputDecoration(hintText: year ? 'For example: Year 2027' : 'For example: Term 1 result'), maxLength: 60, onChanged: (_) => setState(() => _error = null)),
      ),
      ExSelect<String>(
        label: 'Term',
        choices: [for (final t in terms) ExChoice(hexOf(t['id']), (t['name'] as String?) ?? 'Term')],
        value: _term,
        hint: 'Choose the term',
        enabled: widget.exam == null,
        onChanged: (v) => setState(() {
          _term = v;
          if (v != null) {
            final ok = {for (final c in sourceChoices(db, term: v)) c.id};
            _setPicks([for (final p in _picks) if (ok.contains(p.exam)) p.exam]);
          }
        }),
      ),
      const SizedBox(height: 4),
      Text('Nothing is sat in this exam, so it has no papers, dates or exam timetable.', style: Ex.text(size: 12.5, color: kMuted)),
      Group(
        title: year ? 'The exam of each term that counts' : 'The exams it is made of',
        top: 22,
        empty: 'No exam of this year to choose from yet. Exams with results show here.',
        children: [
          for (final c in choices)
            Item(
              icon: ids.contains(c.id) ? Icons.check_box : Icons.check_box_outline_blank,
              tint: ids.contains(c.id) ? Tint.teal : Tint.muted,
              title: c.name,
              meta: '${c.termName}${c.type == typeWritten ? '' : ' · ${typeName(c.type).toLowerCase()}'}',
              onTap: _published ? null : () => _toggle(c.id),
            ),
        ],
      ),
      if (_picks.isNotEmpty) ...[
        Group(
          title: 'How much each counts',
          top: 22,
          trailing: _picks.length > 1 ? Tip(icon: Icons.tune, label: 'Make equal', hint: 'Give every exam the same weight', onPressed: _published ? null : _equal) : null,
          children: [
            for (final p in _picks)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                child: Row(
                  children: [
                    Expanded(child: Text(examNameOf(db, p.exam), style: Ex.text(size: 15, weight: FontWeight.w600), maxLines: 2, overflow: TextOverflow.ellipsis)),
                    const SizedBox(width: 10),
                    SizedBox(
                      width: 112,
                      child: ExTextField(
                        key: ValueKey('weight-${p.exam}'),
                        controller: p.weight,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(suffixText: '%', counterText: ''),
                        maxLength: 6,
                        enabled: !_published,
                        onChanged: (_) => setState(() {
                          _own = true;
                          _error = null;
                        }),
                      ),
                    ),
                  ],
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 6, 14, 12),
              child: Text(
                _picks.length < 2 ? 'Choose another exam.' : (total == whole ? 'Together 100%.' : 'Together ${weightText(total)}%: they must add up to 100%.'),
                style: Ex.text(size: 13.5, weight: FontWeight.w600, color: _picks.length >= 2 && total == whole ? Ex.tealInk : Ex.amberInk),
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),
        Text('When a student has no mark in one of them', style: Ex.heading(size: 16)),
        const SizedBox(height: 10),
        Segments<int>(items: const [(missingScale, 'Count what is there'), (missingAll, 'Every mark is needed')], value: _missing, onChanged: _published ? (_) {} : (v) => setState(() => _missing = v), height: 44),
        const SizedBox(height: 8),
        Text(
          _missing == missingScale
              ? 'No mark is not counted as 0. The weights of the other exams are scaled up, and the mark is marked as such. Exams out of different marks count the same: each is first worked out as a percent.'
              : 'A student with no mark in one of the exams gets no mark in that subject.',
          style: Ex.text(size: 13.5, color: kBody, height: 1.35),
        ),
        if (_missing == missingScale) ...[
          const SizedBox(height: 14),
          ExSelect<int>(
            label: 'Least that must be there',
            choices: [for (final n in [10, 20, 30, 40, 50, 60, 70, 80, 90]) ExChoice(n, '$n% of the weights')],
            value: _least,
            searchAbove: 99,
            enabled: !_published,
            onChanged: (v) => setState(() => _least = v ?? 50),
          ),
          const SizedBox(height: 4),
          Text('When the marks there are fewer than this, the subject has too little to count and gets no mark.', style: Ex.text(size: 13, color: kMuted)),
        ],
      ],
      const SizedBox(height: 18),
      Note(keepingWords(_type, _kind), tint: Tint.muted),
      if (problem != null) Padding(padding: const EdgeInsets.only(top: 12), child: Note(problem, tint: Tint.red, icon: Icons.error_outline)),
      if (twice != null) ...[
        Padding(padding: const EdgeInsets.only(top: 12), child: Note(twice, tint: Tint.amber, icon: Icons.warning_amber_rounded)),
        ExSwitchTile(
          title: Text('Count it twice anyway', style: Ex.text(size: 15, weight: FontWeight.w600)),
          subtitle: Text('The school chooses this knowingly.', style: Ex.text(size: 13, color: kMuted)),
          value: _agree,
          onChanged: (v) => setState(() => _agree = v),
        ),
      ],
      if (_error != null && _error != problem) Padding(padding: const EdgeInsets.only(top: 14), child: Note(_error!, tint: Tint.red, icon: Icons.error_outline)),
      if (wide) Padding(padding: const EdgeInsets.only(top: 22), child: FilledButton(style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)), onPressed: _saving || _published ? null : _save, child: Text(widget.exam == null ? 'Create' : 'Save'))),
    ];
    return DrillPage(
      title: widget.exam == null ? (year ? 'New year average' : 'New consolidated exam') : 'What it is made of',
      subtitle: widget.exam == null ? (_kind == kindAutomatic ? 'The app works out the marks' : 'You keep the marks') : null,
      action: wide ? null : (widget.exam == null ? 'Create' : 'Save'),
      onAction: _saving || _published ? null : _save,
      children: form,
    );
  }
}
