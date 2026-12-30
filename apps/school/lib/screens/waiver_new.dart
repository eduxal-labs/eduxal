// A new waiver on one page: what is taken off, how long it lasts and the students who get it (one or several). The reason is
// optional. Each student gets their own waiver, so one can be ended without touching the others; it counts once approved.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/db.dart';
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/kit.dart';
import '../ui/person_row.dart';
import '../ui/scope.dart';
import 'fees_edit.dart' show centsOf;
import 'office_a_common.dart' show FormCard, FormGuard;
import 'office_b_common.dart';
import 'office_b_fees.dart' show waiverKinds;

/// How long a waiver may last: a term, one or more school years, or until someone ends it.
const waiverLengths = [('term', 'This term only'), ('1', 'This school year'), ('2', '2 years'), ('3', '3 years'), ('4', '4 years'), ('5', '5 years'), ('always', 'Until it is removed')];

/// How long a waiver lasts, in words.
String waiverLasts(Db db, Map<String, Object?> w) {
  String? term(Object? id) => id == null ? null : db.value('SELECT name FROM terms WHERE id = ?', [id]) as String?;
  if (w['ends'] != null) {
    final a = term(w['starts']), b = term(w['ends']);
    return hexOf(w['starts']) == hexOf(w['ends']) ? '${a ?? 'One term'} only' : '${a ?? 'A term'} to ${b ?? 'a later term'}';
  }
  final from = db.value('SELECT year FROM terms WHERE id = ?', [w['starts']]) as int?, last = w['last'] as int?;
  if (last != null) return from == null || from == last ? 'Year $last' : 'Years $from to $last';
  return 'Until removed';
}

class NewWaiverPage extends StatefulWidget {
  const NewWaiverPage({super.key, this.student, this.term});
  final StudentHit? student;

  /// The term to start from (hex), when opened inside one.
  final String? term;
  @override
  State<NewWaiverPage> createState() => _NewWaiverPageState();
}

class _NewWaiverPageState extends State<NewWaiverPage> {
  final _form = GlobalKey<FormState>();
  late final _v = <String, Object?>{'kind': '0', 'line': 'all', 'lasts': 'term', 'starts': widget.term};
  late final List<StudentHit> _who = [?widget.student];
  bool _percent = true;
  bool _dirty = false;

  void _set(String k, Object? v) => setState(() {
    _v[k] = v;
    _dirty = true;
  });

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final terms = s.db.select('SELECT id, name FROM terms ORDER BY starts DESC');
    final lines = [for (final r in s.db.select('SELECT DISTINCT name FROM fees ORDER BY name')) r['name'] as String];
    final kind = '${_v['kind']}';
    final sponsors = s.db.select('SELECT id, name FROM sponsors WHERE closed = 0 ORDER BY name');
    Widget f(FieldSpec spec) => FieldInput(key: ValueKey(spec.name), spec: spec, value: _v[spec.name], onChanged: (v) => _set(spec.name, v));
    final money = FormCard(
      title: 'Waiver',
      top: isWide(context) ? 18 : 0,
      children: [
        f(FieldSpec('kind', 'Kind', type: FieldType.select, required: true, options: [for (var i = 0; i < waiverKinds.length; i++) ('$i', waiverKinds[i])])),
        Segments<bool>(items: const [(true, 'Percent'), (false, 'Amount')], value: _percent, onChanged: (v) => setState(() => _percent = v)),
        if (_percent)
          f(const FieldSpec('percent', 'Percent off', type: FieldType.number, required: true, placeholder: '1 to 100'))
        else
          f(const FieldSpec('amount', 'Amount off each invoice', type: FieldType.money, required: true)),
        f(FieldSpec('line', 'Comes off', type: FieldType.select, required: true, options: [('all', 'The whole invoice'), for (final l in lines) (l, l)])),
        f(const FieldSpec('lasts', 'Lasts', type: FieldType.select, required: true, options: waiverLengths)),
        f(FieldSpec('starts', 'From', type: FieldType.select, required: true, options: [for (final t in terms) (hexOf(t['id']), t['name'] as String)])),
        if (kind == '2' || kind == '3' || kind == '4') ...[
          if (sponsors.isNotEmpty) f(FieldSpec('backer', 'Sponsor', type: FieldType.select, options: [('', 'No sponsor record'), for (final r in sponsors) (hexOf(r['id']), r['name'] as String)])),
          if (sponsors.isEmpty || '${_v['backer'] ?? ''}'.isEmpty) f(const FieldSpec('sponsor', 'Sponsor named', max: 80)),
        ],
        f(const FieldSpec('reason', 'Reason', type: FieldType.textarea, max: 500)),
      ],
    );
    final people = Group(
      title: 'Students',
      count: _who.length,
      top: 22,
      empty: 'Add the students who get it.',
      trailing: IconButton.outlined(key: const Key('waiver-add-student'), tooltip: 'Add a student', onPressed: _add, icon: const Icon(LucideIcons.userPlus, size: 18)),
      children: [
        for (final h in _who)
          Item(
            icon: Icons.person_outline,
            leading: PersonPhoto(kind: PersonKind.student, id: h.id, name: h.name, size: 36),
            title: h.name,
            meta: h.line,
            trailing: IconButton(tooltip: 'Remove ${h.name}', icon: const Icon(Icons.close, size: 20, color: kMuted), onPressed: () => setState(() => _who.remove(h))),
          ),
      ],
    );
    return FormGuard(
      form: _form,
      dirty: _dirty,
      child: DrillPage(
        title: 'New waiver',
        subtitle: 'It comes off invoices once approved',
        action: 'Create',
        onAction: () => _save(s),
        children: [money, people],
      ),
    );
  }

  Future<void> _add() async {
    final h = await pickStudent(context, title: 'Who gets this waiver?', exclude: {for (final w in _who) w.id});
    if (h == null || !mounted) return;
    setState(() {
      _who.add(h);
      _dirty = true;
    });
  }

  void _save(SchoolCtx s) {
    if (!(_form.currentState?.validate() ?? false)) return;
    String? text(String k) {
      final t = '${_v[k] ?? ''}'.trim();
      return t.isEmpty ? null : t;
    }

    final percent = _percent ? int.tryParse(text('percent') ?? '') : null;
    if (_percent && (percent == null || percent < 1 || percent > 100)) return toast('The percent is a whole number from 1 to 100.', bad: true);
    final amount = _percent ? null : centsOf(text('amount'));
    if (!_percent && (amount == null || amount < 1)) return toast('Type an amount above zero.', bad: true);
    if (_who.isEmpty) return toast('Add the students who get it.', bad: true);
    final kind = int.parse('${_v['kind']}'), starts = bytesOf('${_v['starts']}'), lasts = '${_v['lasts']}';
    final year = s.db.value('SELECT year FROM terms WHERE id = ?', [starts]) as int?;
    final years = int.tryParse(lasts);
    final last = years == null || year == null ? null : year + years - 1;
    final ends = lasts == 'term' ? starts : null;
    final line = text('line') == 'all' ? null : text('line'), reason = text('reason');
    final backer = kind >= 2 && text('backer') != null ? bytesOf(text('backer')!) : null;
    final sponsor = kind >= 2 ? (backer != null ? (s.db.first('SELECT name FROM sponsors WHERE id = ?', [backer])?['name'] as String?) : text('sponsor')) : null;
    // Awards for several students are asked for together (and approved by someone else); where the role has no such action, one request each, as before.
    if (s.access.anywhere('waivers', 'award')) {
      final entries = [for (final h in _who) (id: newId(), h: h)];
      s.sync.act(
        'waivers',
        'award',
        WaiversAward(batch: newId(), kind: Int64(kind), percent: percent == null ? null : Int64(percent), amount: amount == null ? null : Int64(amount), line: line, backer: backer, starts: starts, ends: ends, last: last == null ? null : Int64(last), reason: reason ?? waiverKinds[kind.clamp(0, 4)], entries: [for (final e in entries) WaiversAward_EntriesItem(id: e.id, student: bytesOf(e.h.id))]),
        what: 'Asked for ${_who.length == 1 ? 'an award' : '${_who.length} awards'}',
        local: (l) {
          for (final e in entries) {
            l.put('waivers', {'id': e.id, 'student': bytesOf(e.h.id), 'kind': kind, 'percent': percent, 'amount': amount, 'line': line, 'sponsor': sponsor, 'starts': starts, 'ends': ends, 'reason': reason ?? waiverKinds[kind.clamp(0, 4)], 'last': last, 'staff': null, 'created': DateTime.now().millisecondsSinceEpoch, 'ended': null, 'backer': backer, 'asker': s.meBytes});
          }
        },
      );
    } else {
      for (final h in _who) {
        final id = newId();
        s.sync.act(
          'waivers',
          'create',
          WaiversCreate(id: id, student: bytesOf(h.id), kind: Int64(kind), percent: percent == null ? null : Int64(percent), amount: amount == null ? null : Int64(amount), line: line, sponsor: sponsor, starts: starts, ends: ends, reason: reason, last: last == null ? null : Int64(last), backer: backer),
          what: 'Asked for a waiver for ${h.name}',
          local: (l) => l.put('waivers', {'id': id, 'student': bytesOf(h.id), 'kind': kind, 'percent': percent, 'amount': amount, 'line': line, 'sponsor': sponsor, 'starts': starts, 'ends': ends, 'reason': reason ?? '', 'last': last, 'staff': null, 'created': DateTime.now().millisecondsSinceEpoch, 'ended': null}),
        );
      }
    }
    done('${_who.length == 1 ? 'Waiver' : '${_who.length} waivers'} added, waiting for approval.', offline: !s.sync.online);
    Navigator.of(context).pop(true);
  }
}
