// Fees that are not required: which ones a class may take, switching one on or off for a student, and the page where the
// students a structure goes to are chosen. The school's rules are in school/src/actions/fees.ts (structures.publish, choices).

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
import 'office_b_common.dart';
import 'office_b_fees.dart' show structureGrades;

/// Whether nothing in a structure is required, so it goes only to the students chosen for it.
bool chosenOnly(Db db, Object? structure) =>
    db.count('SELECT count(*) FROM fees WHERE structure = ?', [structure]) > 0 && db.count('SELECT count(*) FROM fees WHERE structure = ? AND optional = 0', [structure]) == 0;

/// The active students a structure is for, by name.
List<StudentHit> structureStudents(Db db, Map<String, Object?> st) {
  final on = st['resource'] == 1 ? structureGrades(st) : [st['object']];
  final where = switch (st['resource']) {
    0 || null => '',
    1 => ' AND s.grade IN (${on.map((_) => '?').join(', ')})',
    _ => ' AND s.id = ?',
  };
  final all = st['resource'] == 0 || st['resource'] == null;
  final seen = <String>{};
  return [
    for (final r in db.select(
      '''SELECT t.id, t.name, t.number, s.name AS sname, g.name AS gname FROM students t
         LEFT JOIN placements p ON p.student = t.id AND p."left" IS NULL LEFT JOIN streams s ON s.id = p.stream LEFT JOIN grades g ON g.id = s.grade
         WHERE t.status = 0$where ORDER BY t.name''',
      all ? const [] : on,
    ))
      if (seen.add(hexOf(r['id']))) StudentHit(hexOf(r['id']), (r['name'] as String?) ?? '', (r['number'] as int?) ?? 0, [r['gname'], r['sname']].whereType<String>().join(' ')),
  ];
}

/// The students who take a structure that is not required.
Set<String> takers(Db db, Object? structure) => {
  for (final r in db.select('SELECT DISTINCT c.student FROM choices c JOIN fees f ON f.id = c.fee WHERE f.structure = ?', [structure])) hexOf(r['student']),
};

/// One fee a student may take or leave.
class OptionalFee {
  const OptionalFee(this.fee, this.line, this.name, this.amount, this.term, this.termName);
  final List<int> fee;

  /// Its name on the invoice (what a discount on it names).
  final String line;
  final String name;
  final int amount;
  final List<int> term;
  final String termName;
  String get id => hexOf(fee);
}

/// The fees of published structures that a student of [stream] may take, from terms that are not over.
List<OptionalFee> optionalFees(Db db, String? stream) {
  if (stream == null || stream.isEmpty) return const [];
  final grade = db.value('SELECT grade FROM streams WHERE id = ?', [bytesOf(stream)]);
  if (grade == null) return const [];
  final now = DateTime.now();
  return [
    for (final r in db.select(
      '''SELECT f.id AS fee, f.name AS line, f.amount, s.*, t.name AS tname, (SELECT count(*) FROM fees x WHERE x.structure = s.id) AS n
         FROM fees f JOIN structures s ON s.id = f.structure JOIN terms t ON t.id = s.term
         WHERE f.optional = 1 AND s.status = 1 AND (t.ends > ? OR (s.whole = 1 AND s.year >= ?)) ORDER BY t.starts, s.name, f.position''',
      [now.millisecondsSinceEpoch, now.year],
    ))
      if (switch (r['resource']) {
        1 => structureGrades(r).any((g) => hexOf(g) == hexOf(grade)),
        2 => hexOf(r['object']) == stream,
        _ => true,
      })
        OptionalFee(
          r['fee'] as List<int>,
          r['line'] as String,
          (r['n'] as int) == 1 ? '${r['name']}' : '${r['name']} · ${r['line']}',
          (r['amount'] as int?) ?? 0,
          r['term'] as List<int>,
          r['whole'] == 1 ? 'Whole year ${r['year']}' : '${r['tname']}',
        ),
  ];
}

/// Switches an optional fee on or off for a student. The school makes or changes the invoice.
void takeFee(SchoolCtx s, {required List<int> student, required List<int> fee, required bool on, required String what}) {
  s.sync.act(
    'choices',
    on ? 'in' : 'out',
    on ? ChoicesIn(student: student, fee: fee) : ChoicesOut(student: student, fee: fee),
    what: what,
    local: (l) => on ? l.put('choices', {'student': student, 'fee': fee, 'created': DateTime.now().millisecondsSinceEpoch}) : l.remove('choices', {'student': student, 'fee': fee}),
  );
}

/// Asks for a discount in percent on one optional fee, for the term (or year) of its structure. It counts once approved.
void discountFee(SchoolCtx s, {required List<int> student, required OptionalFee fee, required int percent, required String who}) {
  final id = newId();
  s.sync.act(
    'waivers',
    'create',
    WaiversCreate(id: id, student: student, kind: Int64(0), percent: Int64(percent), line: fee.line, starts: fee.term, ends: fee.term),
    what: 'Asked for $percent% off ${fee.name} for $who',
    local: (l) => l.put('waivers', {
      'id': id,
      'student': student,
      'kind': 0,
      'percent': percent,
      'line': fee.line,
      'starts': fee.term,
      'ends': fee.term,
      'reason': '',
      'created': DateTime.now().millisecondsSinceEpoch,
    }),
  );
}

/// Chooses several students with a switch each; gives back who is on, or null when left without saving.
class ChooseStudentsPage extends StatefulWidget {
  const ChooseStudentsPage({super.key, required this.title, required this.action, required this.students, this.subtitle, this.initial = const {}, this.needOne = true});
  final String title;
  final String action;
  final String? subtitle;
  final List<StudentHit> students;
  final Set<String> initial;
  final bool needOne;
  @override
  State<ChooseStudentsPage> createState() => _ChooseStudentsPageState();
}

class _ChooseStudentsPageState extends State<ChooseStudentsPage> {
  late final Set<String> _on = {for (final h in widget.students) if (widget.initial.contains(h.id)) h.id};
  String _q = '';
  static const _most = 100;

  @override
  Widget build(BuildContext context) {
    final q = _q.trim().toLowerCase();
    final hits = [for (final h in widget.students) if (q.isEmpty || h.name.toLowerCase().contains(q) || '${h.number}'.contains(q) || h.cls.toLowerCase().contains(q)) h];
    final all = hits.isNotEmpty && hits.every((h) => _on.contains(h.id));
    void flip(String id) => setState(() => _on.contains(id) ? _on.remove(id) : _on.add(id));
    return DrillPage(
      title: widget.title,
      subtitle: [?widget.subtitle, '${_on.length} chosen'].join(' · '),
      action: widget.action,
      onAction: widget.needOne && _on.isEmpty ? null : () => Navigator.of(context).pop({..._on}),
      children: [
        const SizedBox(height: 12),
        TextField(
          decoration: box(hint: 'Name, class or admission number').copyWith(prefixIcon: const Icon(Icons.search)),
          onChanged: (v) => setState(() => _q = v),
        ),
        if (hits.length > 1)
          Group(
            title: q.isEmpty ? 'Everyone' : 'Everyone found',
            top: 18,
            children: [
              Item(
                icon: Icons.groups_outlined,
                title: q.isEmpty ? 'All students' : 'All of these',
                meta: plural(hits.length, 'student'),
                trailing: Switch(value: all, onChanged: (v) => setState(() => v ? _on.addAll(hits.map((h) => h.id)) : _on.removeAll(hits.map((h) => h.id)))),
              ),
            ],
          ),
        Group(
          title: 'Students',
          count: hits.length,
          top: 18,
          empty: widget.students.isEmpty ? 'No student is in the grades this is for yet.' : 'No student matches.',
          children: [
            for (final h in hits.take(_most))
              Item(
                key: ValueKey('pick-${h.id}'),
                icon: Icons.person_outline,
                leading: PersonPhoto(kind: PersonKind.student, id: h.id, name: h.name, size: 36),
                title: h.name,
                meta: h.line,
                onTap: () => flip(h.id),
                trailing: Switch(value: _on.contains(h.id), onChanged: (_) => flip(h.id)),
              ),
            if (hits.length > _most) Item(icon: Icons.more_horiz, tint: Tint.muted, title: '${hits.length - _most} more', meta: 'Search to find them'),
          ],
        ),
      ],
    );
  }
}
