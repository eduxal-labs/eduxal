// Joint subjects: one lesson at one time for several classes of a grade and several teachers (ABC: Arabic, Business and Computer for Form 4 Blue, Green
// and Yellow). Each student takes ONE member (a subject with its teacher and maybe a room); students of the classes mix; a subject may have two
// teachers, and then its students are divided between them. On the timetable it is one lesson. This file makes, shows and changes them, and sets who
// takes which member, with a clear warning for a student who has not chosen yet.

import 'dart:typed_data';

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/db.dart';
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../sync/school.dart' show SchoolSync;
import '../ui/kit.dart';
import '../ui/scope.dart';
import '../ui/swatches.dart';
import 'office_b_common.dart' show Field;
import 'specialties.dart' show chooseTeacher;

class MemberRow {
  MemberRow(this.id, this.subject, this.subjectName, this.teacher, this.teacherName, this.room, this.takers);
  final String id;
  final String subject;
  final String subjectName;
  final String teacher;
  final String teacherName;
  final String? room;
  final int takers;
}

class JointRow {
  JointRow({
    required this.id,
    required this.grade,
    required this.name,
    required this.colour,
    required this.weekly,
    required this.doubles,
    required this.classes,
    required this.members,
    required this.missing,
  });
  final String id;
  final String grade;
  final String name;
  final int colour;
  final int weekly;
  final int doubles;
  final List<({String id, String name})> classes;
  final List<MemberRow> members;

  /// Students of its classes who have not chosen a member yet (nobody has to, when there is only one member).
  final int missing;
}

List<JointRow> loadJoints(Db db, String grade) {
  if (!db.hasTable('joints')) return const [];
  final colours = Colours.of(db);
  final out = <JointRow>[];
  for (final j in db.select('SELECT id, grade, name, weekly, doubles FROM joints WHERE grade = ? ORDER BY name', [bytesOf(grade)])) {
    final id = hexOf(j['id']);
    final classes = [
      for (final c in db.select('SELECT s.id, s.name FROM joint_classes jc JOIN streams s ON s.id = jc.stream WHERE jc.joint = ? ORDER BY s.name', [j['id']]))
        (id: hexOf(c['id']), name: (c['name'] as String?) ?? ''),
    ];
    final takers = <String, int>{};
    for (final r in db.select('SELECT member, count(*) AS n FROM joint_students WHERE joint = ? GROUP BY member', [j['id']])) {
      takers[hexOf(r['member'])] = (r['n'] as int?) ?? 0;
    }
    final members = [
      for (final m in db.select(
        'SELECT m.id, m.subject, m.teacher, m.room, su.name AS sname, u.name AS tname FROM joint_members m LEFT JOIN subjects su ON su.id = m.subject LEFT JOIN users u ON u.id = m.teacher WHERE m.joint = ? ORDER BY su.name, u.name',
        [j['id']],
      ))
        MemberRow(
          hexOf(m['id']),
          hexOf(m['subject']),
          (m['sname'] as String?) ?? '',
          hexOf(m['teacher']),
          (m['tname'] as String?) ?? '',
          m['room'] as String?,
          takers[hexOf(m['id'])] ?? 0,
        ),
    ];
    var missing = 0;
    if (members.length > 1) {
      missing = db.count(
        '''SELECT count(DISTINCT p.student) FROM placements p JOIN joint_classes jc ON jc.stream = p.stream
           WHERE jc.joint = ? AND p."left" IS NULL AND NOT EXISTS (SELECT 1 FROM joint_students js WHERE js.joint = jc.joint AND js.student = p.student)''',
        [j['id']],
      );
    }
    out.add(
      JointRow(
        id: id,
        grade: hexOf(j['grade']),
        name: (j['name'] as String?) ?? '',
        colour: colours.joint[id] ?? 0,
        weekly: (j['weekly'] as int?) ?? 0,
        doubles: (j['doubles'] as int?) ?? 0,
        classes: classes,
        members: members,
        missing: missing,
      ),
    );
  }
  return out;
}

String _lessons(int weekly, int doubles) => doubles == 0 ? '$weekly a week' : '$weekly a week, $doubles of them doubles';

/// The joint subjects of a grade as plain rows (inside the open grade of Settings > Academics > Subjects), with the way to make one.
class JointRows extends StatelessWidget {
  const JointRows({super.key, required this.grade, required this.joints, required this.may});
  final String grade;
  final List<JointRow> joints;
  final bool may;
  @override
  Widget build(BuildContext context) {
    if (joints.isEmpty && !may) return const SizedBox.shrink();
    final rows = <Widget>[
      for (final j in joints)
        Item(
          icon: Icons.join_outlined,
          leading: SwatchDot(j.colour, size: 30, letter: j.name.isEmpty ? null : j.name[0].toUpperCase()),
          title: j.name,
          meta: '${j.classes.map((c) => c.name).join(', ')} · ${j.members.map((m) => m.subjectName).toSet().join(', ')}',
          tag: j.missing > 0 ? '${j.missing} to choose' : null,
          tagTint: Tint.amber,
          chevron: true,
          onTap: () => go(context, JointPage(id: j.id)),
        ),
      if (may)
        Item(
          icon: Icons.add,
          title: 'Make a joint subject',
          meta: 'One lesson for several classes and teachers at once',
          tint: Tint.teal,
          onTap: () => go(context, JointEditPage(grade: grade)),
        ),
    ];
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(padding: const EdgeInsets.fromLTRB(16, 0, 8, 6), child: GroupTitle('Joint subjects · ${joints.length}')),
          for (final r in rows) ...[const Divider(height: 1, thickness: 1, color: kLine), r],
        ],
      ),
    );
  }
}

/// One joint subject: its classes, its members, and who takes which.
class JointPage extends StatelessWidget {
  const JointPage({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final may = s.access.anywhere('joints', 'edit');
    return SchoolWatch<JointRow?>(
      tables: const {'joints', 'joint_members', 'joint_classes', 'joint_students', 'streams', 'subjects', 'users', 'placements'},
      query: (db, s) {
        final g = db.value('SELECT grade FROM joints WHERE id = ?', [bytesOf(id)]);
        return g == null ? null : loadJoints(db, hexOf(g)).where((j) => j.id == id).firstOrNull;
      },
      builder: (context, j) {
        if (j == null) {
          return const DrillPage(
            title: 'Joint subject',
            children: [
              SizedBox(height: 14),
              Note('This joint subject is gone.', tint: Tint.muted),
            ],
          );
        }
        return DrillPage(
          title: j.name, named: true,
          subtitle: 'Joint subject · ${_lessons(j.weekly, j.doubles)}',
          actions: [
            if (may)
              Tip(
                icon: Icons.edit_outlined,
                label: 'Edit',
                onPressed: () => go(context, JointEditPage(grade: j.grade, joint: j)),
              ),
          ],
          children: [
            const SizedBox(height: 12),
            if (j.missing > 0)
              Note(
                '${j.missing} student${j.missing == 1 ? ' has' : 's have'} not chosen yet. They are in no subject of ${j.name} until they do.',
                tint: Tint.amber,
              ),
            Group(
              title: 'Classes',
              top: 14,
              children: [for (final c in j.classes) Item(icon: Icons.groups_outlined, title: c.name)],
            ),
            Group(
              title: 'Members · each student takes one',
              top: 22,
              children: [
                for (final m in j.members)
                  Item(
                    icon: Icons.book_outlined,
                    title: m.subjectName,
                    meta: [m.teacherName, if (m.room != null) m.room!, '${m.takers} student${m.takers == 1 ? '' : 's'}'].join(' · '),
                  ),
              ],
            ),
            if (j.members.length > 1)
              Group(
                title: 'Students',
                top: 22,
                children: [
                  Item(
                    icon: Icons.person_search_outlined,
                    title: 'Who takes which',
                    meta: j.missing > 0 ? '${j.missing} to choose' : 'Everyone has chosen',
                    chevron: true,
                    onTap: () => go(context, JointStudentsPage(id: j.id)),
                  ),
                ],
              ),
            if (s.access.anywhere('joints', 'remove'))
              Group(
                title: 'Change',
                top: 22,
                children: [
                  Item(
                    icon: Icons.delete_outline,
                    title: 'Remove this joint subject',
                    meta: 'Its lessons leave the timetable drafts. Only when no class has marks for it.',
                    tint: Tint.red,
                    onTap: () => _remove(context, s, j),
                  ),
                ],
              ),
          ],
        );
      },
    );
  }

  Future<void> _remove(BuildContext context, SchoolCtx s, JointRow j) async {
    final yes = await confirm(
      context,
      title: 'Remove ${j.name}?',
      body: 'Its members, its classes and the choices of the students go. Its lessons leave the timetable drafts.',
      yes: 'Remove',
      danger: true,
    );
    if (!yes || !context.mounted) return;
    s.sync.act(
      'joints',
      'remove',
      JointsRemove(id: bytesOf(j.id)),
      what: 'Remove the joint subject ${j.name}',
      local: (l) {
        final members = {for (final m in j.members) m.id};
        for (final a in s.db.select('SELECT id, member FROM allocations WHERE member IS NOT NULL')) {
          if (!members.contains(hexOf(a['member']))) continue;
          for (final sl in s.db.select('SELECT id FROM slots WHERE allocation = ?', [a['id']])) {
            l.remove('slots', {'id': sl['id']});
          }
          l.remove('allocations', {'id': a['id']});
        }
        for (final m in j.members) {
          l.remove('joint_members', {'id': bytesOf(m.id)});
        }
        for (final c in j.classes) {
          l.remove('joint_classes', {'joint': bytesOf(j.id), 'stream': bytesOf(c.id)});
        }
        l.remove('joints', {'id': bytesOf(j.id)});
      },
    );
    Navigator.of(context).maybePop();
  }
}

// ---------- who takes which member ----------

class JointStudentsPage extends StatelessWidget {
  const JointStudentsPage({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final may = s.access.anywhere('joints', 'assign');
    return SchoolWatch<({JointRow? joint, List<({String id, String name, String cls, String? member})> students})>(
      tables: const {'joints', 'joint_members', 'joint_classes', 'joint_students', 'streams', 'subjects', 'users', 'placements', 'students'},
      query: (db, s) {
        final g = db.value('SELECT grade FROM joints WHERE id = ?', [bytesOf(id)]);
        final j = g == null ? null : loadJoints(db, hexOf(g)).where((x) => x.id == id).firstOrNull;
        final students = [
          for (final r in db.select(
            '''SELECT st.id, st.name, c.name AS cls, js.member FROM placements p JOIN joint_classes jc ON jc.stream = p.stream JOIN streams c ON c.id = p.stream JOIN students st ON st.id = p.student
               LEFT JOIN joint_students js ON js.joint = jc.joint AND js.student = p.student WHERE jc.joint = ? AND p."left" IS NULL ORDER BY c.name, st.name''',
            [bytesOf(id)],
          ))
            (id: hexOf(r['id']), name: (r['name'] as String?) ?? '', cls: (r['cls'] as String?) ?? '', member: r['member'] == null ? null : hexOf(r['member'])),
        ];
        return (joint: j, students: students);
      },
      builder: (context, d) {
        final j = d.joint;
        if (j == null) {
          return const DrillPage(
            title: 'Who takes which',
            children: [
              SizedBox(height: 14),
              Note('This joint subject is gone.', tint: Tint.muted),
            ],
          );
        }
        String label(MemberRow m) => '${m.subjectName} · ${m.teacherName}';
        final without = [
          for (final st in d.students)
            if (st.member == null) st.id,
        ];
        return DrillPage(
          title: 'Who takes which',
          subtitle: j.name,
          children: [
            const SizedBox(height: 12),
            if (without.isNotEmpty)
              Group(
                title: '${without.length} without a choice',
                top: 6,
                children: [
                  if (may)
                    Item(
                      icon: Icons.person_outline,
                      title: 'Choose for all of them',
                      meta: 'Give them one member at once',
                      tint: Tint.teal,
                      chevron: true,
                      onTap: () => chooseMember(context, s, j, without),
                    ),
                ],
              ),
            for (final cls in {for (final st in d.students) st.cls})
              Group(
                title: cls,
                top: 18,
                children: [
                  for (final st in d.students.where((x) => x.cls == cls))
                    Item(
                      icon: Icons.person_outline,
                      title: st.name,
                      meta: st.member == null ? 'No choice yet' : label(j.members.firstWhere((m) => m.id == st.member, orElse: () => j.members.first)),
                      tag: st.member == null ? 'Choose' : null,
                      tagTint: Tint.amber,
                      chevron: may,
                      onTap: may ? () => chooseMember(context, s, j, [st.id]) : null,
                    ),
                ],
              ),
          ],
        );
      },
    );
  }

}

/// Asks which member these students take, and sets it.
Future<void> chooseMember(BuildContext context, SchoolCtx s, JointRow j, List<String> students) async {
    final m = await openSheet<String>(
      context,
      title: students.length == 1 ? 'Which one?' : 'Which one for ${students.length} students?',
      builder: (c) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final m in j.members) Item(icon: Icons.book_outlined, title: m.subjectName, meta: m.teacherName, onTap: () => Navigator.of(c).pop(m.id)),
        ],
      ),
    );
    if (m == null) return;
    assignMembers(s.sync, j, [for (final st in students) (st, m)]);
}

/// Says which member students take, on this device first and then at the school.
void assignMembers(SchoolSync sync, JointRow j, List<(String student, String? member)> rows) {
  final now = DateTime.now().millisecondsSinceEpoch;
  sync.act(
    'joints',
    'assign',
    JointsAssign(
      id: bytesOf(j.id),
      rows: [for (final r in rows) JointsAssign_RowsItem(student: bytesOf(r.$1), member: r.$2 == null ? null : bytesOf(r.$2!))],
    ),
    what: rows.length == 1 ? 'Choose a member of ${j.name} for a student' : 'Choose a member of ${j.name} for ${rows.length} students',
    local: (l) {
      for (final r in rows) {
        if (r.$2 == null) {
          l.remove('joint_students', {'joint': bytesOf(j.id), 'student': bytesOf(r.$1)});
        } else {
          l.put('joint_students', {'joint': bytesOf(j.id), 'student': bytesOf(r.$1), 'member': bytesOf(r.$2!), 'created': now});
        }
      }
    },
  );
}

// ---------- making and changing one ----------

class _Member {
  _Member(this.id, this.subject, this.teacher, this.room);
  String id;
  String? subject;
  String? teacher;
  String? room;
}

/// The form for a joint subject: new, or [joint] to change.
class JointEditPage extends StatefulWidget {
  const JointEditPage({super.key, required this.grade, this.joint});
  final String grade;
  final JointRow? joint;
  @override
  State<JointEditPage> createState() => _JointEditPageState();
}

class _JointEditPageState extends State<JointEditPage> {
  late final name = TextEditingController(text: widget.joint?.name ?? '');
  late int weekly = widget.joint?.weekly ?? 3;
  late int doubles = widget.joint?.doubles ?? 0;
  late int? colour = widget.joint?.colour;
  late final Set<String> classes = {for (final c in widget.joint?.classes ?? const <({String id, String name})>[]) c.id};
  late final List<_Member> members = [for (final m in widget.joint?.members ?? const <MemberRow>[]) _Member(m.id, m.subject, m.teacher, m.room)];
  String? error;

  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  Widget _stepper(String label, int value, int min, int max, ValueChanged<int> set) => Item(
    icon: Icons.schedule,
    title: label,
    trailing: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Tip(icon: LucideIcons.minus, label: 'Less', size: 18, onPressed: value > min ? () => set(value - 1) : null),
        SizedBox(
          width: 34,
          child: Text(
            '$value',
            textAlign: TextAlign.center,
            style: Ex.text(size: 16, weight: FontWeight.w700),
          ),
        ),
        Tip(icon: Icons.add, label: 'More', size: 18, onPressed: value < max ? () => set(value + 1) : null),
      ],
    ),
  );

  Future<void> _member(SchoolCtx s, [int? at]) async {
    final subjects = [
      for (final r in s.db.select('SELECT id, name FROM subjects WHERE grade = ? ORDER BY name', [bytesOf(widget.grade)]))
        (hexOf(r['id']), (r['name'] as String?) ?? '', null as String?),
    ];
    final cur = at == null ? null : members[at];
    final subject = await pickOne<String>(context, title: 'Which subject?', options: subjects);
    if (subject == null || !mounted) return;
    final subjectName = subjects.firstWhere((x) => x.$1 == subject).$2;
    final teacher = await chooseTeacher(context, subject: subjectName, current: cur?.teacher);
    if (teacher == null || !mounted) return;
    var room = cur?.room ?? '';
    final ok = await openForm(
      context,
      title: 'Room',
      intro: 'Where this member meets. Leave it empty if it does not matter.',
      submit: 'Done',
      fields: [FieldSpec('room', 'Room', value: room, max: 60)],
      onSubmit: (v) async => room = v.text('room') ?? '',
    );
    if (!ok) return;
    setState(() {
      if (at == null) {
        members.add(_Member(hexOf(newId()), subject, teacher, room.isEmpty ? null : room));
      } else {
        cur!
          ..subject = subject
          ..teacher = teacher
          ..room = room.isEmpty ? null : room;
      }
    });
  }

  Future<void> _save(SchoolCtx s) async {
    final n = name.text.trim();
    if (n.isEmpty) return setState(() => error = 'Give the joint subject a name.');
    if (classes.isEmpty) return setState(() => error = 'Choose the classes that take it together.');
    if (members.isEmpty || members.any((m) => m.subject == null || m.teacher == null)) {
      return setState(() => error = 'Add at least one subject with its teacher.');
    }
    if (doubles * 2 > weekly) return setState(() => error = 'The doubles use more lessons than the week has.');
    final old = widget.joint;
    if (old == null) {
      _make(s, n);
    } else {
      final now = {for (final m in members) m.id};
      final outClasses = [
        for (final c in old.classes)
          if (!classes.contains(c.id)) c.name,
      ];
      final outMembers = [
        for (final m in old.members)
          if (!now.contains(m.id)) '${m.subjectName} · ${m.teacherName}',
      ];
      if (outClasses.isNotEmpty || outMembers.isNotEmpty) {
        final yes = await confirm(
          context,
          title: 'Take ${[...outClasses, ...outMembers].join(', ')} out of ${old.name}?',
          body: 'Their lessons of ${old.name} leave the timetables, and the choices of their students go.',
          yes: 'Take out',
          danger: true,
        );
        if (!yes || !mounted) return;
      }
      _change(s, old, n);
    }
    Navigator.of(context).maybePop();
  }

  void _make(SchoolCtx s, String n) {
    final id = newId(), now = DateTime.now().millisecondsSinceEpoch;
    final cls = classes.toList();
    final allocs = [
      for (final c in cls)
        for (final m in members) (id: newId(), stream: c, member: m.id),
    ];
    s.sync.act(
      'joints',
      'make',
      JointsMake(
        id: id,
        grade: bytesOf(widget.grade),
        name: n,
        colour: colour == null ? null : Int64(colour!),
        weekly: Int64(weekly),
        doubles: Int64(doubles),
        classes: [for (final c in cls) bytesOf(c)],
        members: [for (final m in members) JointsMake_MembersItem(id: bytesOf(m.id), subject: bytesOf(m.subject!), teacher: bytesOf(m.teacher!), room: m.room)],
        allocs: [for (final a in allocs) JointsMake_AllocsItem(id: a.id, stream: bytesOf(a.stream), member: bytesOf(a.member))],
      ),
      what: 'Make the joint subject $n',
      local: (l) {
        l.put('joints', {
          'id': id,
          'grade': bytesOf(widget.grade),
          'name': n,
          'colour': colour,
          'weekly': weekly,
          'doubles': doubles,
          'created': now,
          'updated': now,
        });
        for (final c in cls) {
          l.put('joint_classes', {'joint': id, 'stream': bytesOf(c), 'created': now});
        }
        for (final m in members) {
          l.put('joint_members', {
            'id': bytesOf(m.id),
            'joint': id,
            'subject': bytesOf(m.subject!),
            'teacher': bytesOf(m.teacher!),
            'room': m.room,
            'created': now,
          });
        }
        for (final a in allocs) {
          final m = members.firstWhere((x) => x.id == a.member);
          l.put('allocations', {
            'id': a.id,
            'stream': bytesOf(a.stream),
            'subject': bytesOf(m.subject!),
            'teacher': bytesOf(m.teacher!),
            'weekly': 0,
            'doubles': 0,
            'created': now,
            'member': bytesOf(m.id),
          });
        }
      },
    );
  }

  void _change(SchoolCtx s, JointRow old, String n) {
    final sync = s.sync;
    if (n != old.name || colour != old.colour || weekly != old.weekly || doubles != old.doubles) {
      sync.act(
        'joints',
        'edit',
        JointsEdit(
          id: bytesOf(old.id),
          name: n != old.name ? n : null,
          colour: colour != old.colour && colour != null ? Int64(colour!) : null,
          weekly: weekly != old.weekly ? Int64(weekly) : null,
          doubles: doubles != old.doubles ? Int64(doubles) : null,
        ),
        what: 'Change the joint subject $n',
        local: (l) => l.put('joints', {'id': bytesOf(old.id), 'name': n, 'colour': colour, 'weekly': weekly, 'doubles': doubles}),
      );
    }
    final was = {for (final c in old.classes) c.id};
    if (!(was.length == classes.length && was.containsAll(classes))) {
      final added = [
        for (final c in classes)
          if (!was.contains(c)) c,
      ];
      final keep = [for (final m in old.members) m.id];
      final allocs = [
        for (final c in added)
          for (final m in keep) (id: newId(), stream: c, member: m),
      ];
      sync.act(
        'joints',
        'classes',
        JointsClasses(
          id: bytesOf(old.id),
          classes: [for (final c in classes) bytesOf(c)],
          allocs: [for (final a in allocs) JointsClasses_AllocsItem(id: a.id, stream: bytesOf(a.stream), member: bytesOf(a.member))],
        ),
        what: 'Change the classes of ${old.name}',
        local: (l) {
          final now = DateTime.now().millisecondsSinceEpoch;
          for (final c in was) {
            if (!classes.contains(c)) l.remove('joint_classes', {'joint': bytesOf(old.id), 'stream': bytesOf(c)});
          }
          for (final c in added) {
            l.put('joint_classes', {'joint': bytesOf(old.id), 'stream': bytesOf(c), 'created': now});
          }
          for (final a in allocs) {
            final m = old.members.firstWhere((x) => x.id == a.member);
            l.put('allocations', {
              'id': a.id,
              'stream': bytesOf(a.stream),
              'subject': bytesOf(m.subject),
              'teacher': bytesOf(m.teacher),
              'weekly': 0,
              'doubles': 0,
              'created': now,
              'member': bytesOf(m.id),
            });
          }
        },
      );
    }
    final now = {for (final m in members) m.id};
    void takeOut() {
      for (final m in old.members) {
        if (!now.contains(m.id)) {
          sync.act(
            'joints',
            'unmember',
            JointsUnmember(id: bytesOf(old.id), member: bytesOf(m.id)),
            what: 'Take ${m.subjectName} out of ${old.name}',
            local: (l) => l.remove('joint_members', {'id': bytesOf(m.id)}),
          );
        }
      }
    }

    // a joint subject always keeps a member: when every one it had goes, the new ones come first
    final last = !old.members.any((m) => now.contains(m.id));
    if (!last) takeOut();
    for (final m in members) {
      final o = old.members.where((x) => x.id == m.id).firstOrNull;
      if (o != null && o.subject == m.subject && o.teacher == m.teacher && o.room == m.room) continue;
      final classesNow = classes.toList();
      final allocs = o == null ? [for (final c in classesNow) (id: newId(), stream: c)] : const <({Uint8List id, String stream})>[];
      sync.act(
        'joints',
        'member',
        JointsMember(
          id: bytesOf(old.id),
          member: bytesOf(m.id),
          subject: bytesOf(m.subject!),
          teacher: bytesOf(m.teacher!),
          room: m.room,
          allocs: [for (final a in allocs) JointsMember_AllocsItem(id: a.id, stream: bytesOf(a.stream), member: bytesOf(m.id))],
        ),
        what: 'Change a member of ${old.name}',
        local: (l) {
          final stamp = DateTime.now().millisecondsSinceEpoch;
          l.put('joint_members', {
            'id': bytesOf(m.id),
            'joint': bytesOf(old.id),
            'subject': bytesOf(m.subject!),
            'teacher': bytesOf(m.teacher!),
            'room': m.room,
            'created': stamp,
          });
          for (final a in allocs) {
            l.put('allocations', {
              'id': a.id,
              'stream': bytesOf(a.stream),
              'subject': bytesOf(m.subject!),
              'teacher': bytesOf(m.teacher!),
              'weekly': 0,
              'doubles': 0,
              'created': stamp,
              'member': bytesOf(m.id),
            });
          }
        },
      );
    }
    if (last) takeOut();
  }

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<({List<({String id, String name})> streams, Map<String, String> subjects, Map<String, String> teachers, Set<int> taken})>(
      tables: const {'streams', 'subjects', 'users', 'joints'},
      query: (db, s) => (
        streams: [
          for (final r in db.select('SELECT id, name FROM streams WHERE grade = ? AND closed IS NULL ORDER BY name', [bytesOf(widget.grade)]))
            (id: hexOf(r['id']), name: (r['name'] as String?) ?? ''),
        ],
        subjects: {
          for (final r in db.select('SELECT id, name FROM subjects WHERE grade = ?', [bytesOf(widget.grade)])) hexOf(r['id']): (r['name'] as String?) ?? '',
        },
        teachers: {
          for (final r in db.select('SELECT u.id, u.name FROM users u JOIN teachers t ON t.user = u.id')) hexOf(r['id']): (r['name'] as String?) ?? '',
        },
        taken: {
          for (final j in db.select('SELECT colour FROM joints WHERE grade = ?', [bytesOf(widget.grade)]))
            if (j['colour'] != null) j['colour'] as int,
        },
      ),
      builder: (context, d) {
        colour ??= freeSwatch([...Colours.of(s.db).subject.values, ...d.taken]);
        return DrillPage(
          title: widget.joint == null ? 'A joint subject' : 'Change ${widget.joint!.name}',
          subtitle: 'One lesson for all its classes and teachers',
          action: 'Save',
          onAction: () => _save(s),
          children: [
            const SizedBox(height: 12),
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Note(error!, tint: Tint.red),
              ),
            Field(
              label: 'Name',
              child: ExTextField(
                controller: name,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(hintText: 'ABC'),
              ),
            ),
            const SizedBox(height: 12),
            Group(
              title: 'Look and weekly lessons',
              top: 6,
              children: [
                ColourRow(value: colour, onChanged: (i) => setState(() => colour = i), taken: d.taken),
                _stepper(
                  'Lessons a week',
                  weekly,
                  1,
                  40,
                  (v) => setState(() {
                    weekly = v;
                    if (doubles * 2 > weekly) doubles = weekly ~/ 2;
                  }),
                ),
                _stepper('Of them doubles', doubles, 0, 20, (v) => setState(() => doubles = v.clamp(0, weekly ~/ 2))),
              ],
            ),
            Group(
              title: 'Classes that take it together',
              top: 22,
              children: [
                for (final c in d.streams)
                  SwitchRow(c: c, on: classes.contains(c.id), onChanged: (v) => setState(() => v ? classes.add(c.id) : classes.remove(c.id))),
              ],
            ),
            Group(
              title: 'Members · a subject with its teacher · each student takes one',
              top: 22,
              children: [
                for (var i = 0; i < members.length; i++)
                  Item(
                    icon: Icons.book_outlined,
                    title: members[i].subject == null ? 'Choose a subject' : (d.subjects[members[i].subject] ?? 'Subject'),
                    meta: [d.teachers[members[i].teacher] ?? 'Choose a teacher', if (members[i].room != null) members[i].room!].join(' · '),
                    trailing: Tip(icon: Icons.delete_outline, label: 'Remove', size: 18, danger: true, onPressed: () => setState(() => members.removeAt(i))),
                    onTap: () => _member(s, i),
                  ),
                Item(
                  icon: Icons.add,
                  title: 'Add a subject with its teacher',
                  meta: 'Two teachers for one subject divide its students',
                  tint: Tint.teal,
                  onTap: () => _member(s),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

/// A class in the list of classes: a real switch (it is a setting of the joint subject).
class SwitchRow extends StatelessWidget {
  const SwitchRow({super.key, required this.c, required this.on, required this.onChanged});
  final ({String id, String name}) c;
  final bool on;
  final ValueChanged<bool> onChanged;
  @override
  Widget build(BuildContext context) => Item(
    icon: Icons.groups_outlined,
    title: c.name,
    tint: on ? Tint.teal : Tint.muted,
    onTap: () => onChanged(!on),
    trailing: ExSwitch(value: on, onChanged: onChanged),
  );
}
