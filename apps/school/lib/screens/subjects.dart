// Subjects of the school. For a grade: the curriculum's subjects and the school's own (Swimming, Prep, Chess: a name, a colour, and whether it has
// exams and report cards), which are compulsory and which optional (and the groups of optional subjects: "choose 1 of Arabic, Business,
// Computer"), copying that to other grades by the subjects' names, the joint subjects, and who takes which optional subject, for one student, for a
// whole class as a grid, or for several students at once. Everything is written on this device first and sent to the school.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/access.dart';
import '../data/db.dart';
import '../data/ids.dart';
import '../data/takes.dart';
import '../proto/actions.pb.dart';
import '../sync/school.dart' show SchoolSync;
import '../ui/kit.dart';
import '../ui/scope.dart';
import '../ui/swatches.dart';
import '../work/widgets.dart' show IconBtn;
import 'joints_ui.dart';
import 'records_kit.dart' show pickAction;

/// May this person set up subjects (add their own, say which are optional, make joint subjects)?
bool maySetUpSubjects(SchoolCtx s) => mayManageSubjects(s.access);
bool mayManageSubjects(Access a) => a.anywhere('subjects', 'setup') || a.anywhere('subjects', 'add');

class SubjectRow {
  SubjectRow({
    required this.id,
    required this.name,
    required this.own,
    required this.exams,
    required this.colour,
    required this.optional,
    required this.pick,
    required this.takers,
  });
  final String id;
  final String name;
  final bool own;
  final bool exams;
  final int colour;
  final bool optional;
  final String? pick;
  final int takers;
}

class GroupRow {
  GroupRow(this.id, this.name, this.count, this.subjects);
  final String id;
  final String name;
  final int count;
  final List<String> subjects;
}

class GradeData {
  GradeData(this.grades, this.grade, this.subjects, this.groups, this.joints, this.students);
  final List<({String id, String name})> grades;
  final String? grade;
  final List<SubjectRow> subjects;
  final List<GroupRow> groups;
  final List<JointRow> joints;
  final int students;
}

GradeData loadGrade(Db db, String? wanted) {
  final grades = [for (final r in db.select('SELECT id, name FROM grades ORDER BY position, name')) (id: hexOf(r['id']), name: (r['name'] as String?) ?? '')];
  final grade = grades.any((g) => g.id == wanted) ? wanted : grades.firstOrNull?.id;
  if (grade == null) return GradeData(grades, null, const [], const [], const [], 0);
  final colours = Colours.of(db);
  final students = db.count('SELECT count(DISTINCT p.student) FROM placements p JOIN streams s ON s.id = p.stream WHERE p."left" IS NULL AND s.grade = ?', [
    bytesOf(grade),
  ]);
  final takes = <String, int>{};
  for (final r in db.select('SELECT subject, count(*) AS n FROM takes GROUP BY subject')) {
    takes[hexOf(r['subject'])] = (r['n'] as int?) ?? 0;
  }
  final subjects = [
    for (final r in db.select('SELECT id, name, own, exams, colour, optional, pick FROM subjects WHERE grade = ? ORDER BY position, name', [bytesOf(grade)]))
      SubjectRow(
        id: hexOf(r['id']),
        name: (r['name'] as String?) ?? '',
        own: r['own'] == 1,
        exams: r['own'] != 1 || r['exams'] != 0,
        colour: colours.subject[hexOf(r['id'])] ?? 0,
        optional: r['optional'] == 1,
        pick: r['pick'] == null ? null : hexOf(r['pick']),
        takers: takes[hexOf(r['id'])] ?? 0,
      ),
  ];
  final groups = [
    for (final g in db.select('SELECT id, name, count FROM subject_groups WHERE grade = ? ORDER BY name', [bytesOf(grade)]))
      GroupRow(hexOf(g['id']), (g['name'] as String?) ?? '', (g['count'] as int?) ?? 0, [
        for (final s in subjects)
          if (s.pick == hexOf(g['id'])) s.name,
      ]),
  ];
  return GradeData(grades, grade, subjects, groups, loadJoints(db, grade), students);
}

/// The tables an open grade reads.
const subjectWatch = {'grades', 'subjects', 'subject_groups', 'takes', 'placements', 'streams', 'joints', 'joint_members', 'joint_classes', 'joint_students', 'teachers', 'users'};

/// What an open grade shows, each subject marked by where it comes from: the curriculum's, the school's own (a tap changes it: name, colour,
/// exams, optional or not), the joint subjects of several classes; then the groups of optional subjects and who takes what. It sits inside a
/// card of Settings > Academics > Subjects, so its rows are plain.
class GradeSubjects extends StatelessWidget {
  const GradeSubjects({super.key, required this.grade});
  final String grade;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final may = s.access.anywhere('subjects', 'setup'), mayAdd = s.access.anywhere('subjects', 'add');
    final mayTake = s.access.anywhere('takes', 'choose'), mayJoin = s.access.anywhere('joints', 'make'), mayGroup = s.access.anywhere('subject_groups', 'add');
    return SchoolWatch<GradeData>(
      tables: subjectWatch,
      query: (db, s) => loadGrade(db, grade),
      builder: (context, d) {
        final curriculum = [
          for (final x in d.subjects)
            if (!x.own) x,
        ];
        final own = [
          for (final x in d.subjects)
            if (x.own) x,
        ];
        final optional = [
          for (final x in d.subjects)
            if (x.optional) x,
        ];
        final name = d.grades.where((g) => g.id == grade).firstOrNull?.name ?? 'this grade';
        Widget part(String title, List<Widget> rows, {String? empty, Widget? trailing}) => Padding(
          padding: const EdgeInsets.only(top: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 8, 6),
                child: Row(
                  children: [
                    Expanded(child: GroupTitle(title)),
                    ?trailing,
                  ],
                ),
              ),
              if (rows.isEmpty && empty != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: Text(empty, style: Ex.text(size: 14, color: kMuted)),
                ),
              for (final r in rows) ...[const Divider(height: 1, thickness: 1, color: kLine), r],
            ],
          ),
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Divider(height: 1, thickness: 1, color: kLine),
            part('From the curriculum · ${curriculum.length}', [for (final x in curriculum) _subjectRow(context, s, d, x)], empty: 'This grade has no subjects of the curriculum.'),
            part(
              'The school\'s own · ${own.length}',
              [for (final x in own) _subjectRow(context, s, d, x)],
              empty: mayAdd ? 'None yet. Add a subject such as Swimming, Prep or Chess.' : 'None.',
              trailing: mayAdd ? IconBtn(icon: Icons.add, label: 'Add a subject to $name', onPressed: () => addOwnSubject(context, grade)) : null,
            ),
            JointRows(grade: grade, joints: d.joints, may: mayJoin),
            if (d.groups.isNotEmpty || (mayGroup && optional.isNotEmpty))
              part('Groups of optional subjects', [
                for (final grp in d.groups)
                  Item(
                    icon: Icons.join_outlined,
                    title: grp.name,
                    meta: '${grp.count == 0 ? 'Any number' : 'Choose ${grp.count}'} of ${grp.subjects.isEmpty ? 'none yet' : grp.subjects.join(', ')}',
                    chevron: mayGroup,
                    onTap: mayGroup ? () => changeGroup(context, grade, grp) : null,
                  ),
                if (mayGroup) Item(icon: Icons.add, title: 'Add a group', tint: Tint.teal, onTap: () => editGroup(context, grade, null)),
              ]),
            if (mayTake && optional.isNotEmpty)
              part('Who takes what', [
                for (final c in s.db.select('SELECT s.id, s.name FROM streams s WHERE s.grade = ? AND s.closed IS NULL ORDER BY s.name', [bytesOf(grade)]))
                  Item(
                    icon: Icons.groups_outlined,
                    title: (c['name'] as String?) ?? '',
                    meta: 'Choose the optional subjects of each student',
                    chevron: true,
                    onTap: () => go(context, TakesGridPage(stream: hexOf(c['id']))),
                  ),
              ]),
            if (may && d.grades.length > 1)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(onPressed: () => copyToGrades(context, d), icon: const Icon(Icons.copy_outlined, size: 18), label: const Text('Copy compulsory and optional to other grades')),
                ),
              ),
            const SizedBox(height: 8),
          ],
        );
      },
    );
  }
}

/// One subject of a grade: a tap changes it, the small menu at the end copies or removes one the school made.
Widget _subjectRow(BuildContext context, SchoolCtx s, GradeData d, SubjectRow x) {
  final a = s.access;
  final edits = a.anywhere('subjects', 'setup') || (x.own && a.anywhere('subjects', 'edit'));
  final more = [
    if (x.own && d.grades.length > 1 && a.anywhere('subjects', 'spread')) ('spread', 'Copy to other grades'),
    if (x.own && a.anywhere('subjects', 'remove')) ('remove', 'Remove'),
  ];
  return Item(
    icon: Icons.book_outlined,
    leading: SwatchDot(x.colour, size: 30, letter: x.name.isEmpty ? null : x.name[0].toUpperCase()),
    title: x.name,
    tag: x.own ? 'Own' : null,
    tagTint: Tint.teal,
    meta: [if (!x.exams) 'No exams or report cards', if (x.optional) 'Optional · ${x.takers} take it'].join(' · '),
    chevron: edits && more.isEmpty,
    onTap: edits ? () => editSubject(context, x) : null,
    trailing: more.isEmpty
        ? null
        : ExMenu<String>(
            tooltip: 'More about ${x.name}',
            onSelected: (v) => v == 'spread' ? spreadSubject(context, d, x) : removeOwnSubject(context, x),
            items: [for (final (k, label) in more) ExMenuItem(k, label, danger: k == 'remove')],
          ),
  );
}

// ---------- the school's own subjects ----------

/// Adds the school's own subject to [grade], and to any other grades the person ticks (a subject such as Swimming is often the same in several).
Future<void> addOwnSubject(BuildContext context, String grade) async {
  final s = School.of(context);
  var colour = freeSwatch([for (final c in Colours.of(s.db).subject.values) c]);
  final grades = [for (final r in s.db.select('SELECT id, name FROM grades ORDER BY position, name')) (hexOf(r['id']), (r['name'] as String?) ?? '')];
  final ok = await openForm(
    context,
    title: 'A subject of the school',
    intro: 'For a subject that is not in the curriculum, such as Swimming, Prep or Chess. It can be on the timetable, with teachers and lesson registers.',
    submit: 'Add',
    fields: [
      const FieldSpec('name', 'Name', required: true, max: 80),
      FieldSpec(
        'colour',
        'Colour',
        custom: (c, v, set) => ColourRow(
          value: colour,
          onChanged: (i) {
            colour = i;
            set('$i');
          },
        ),
      ),
      if (grades.length > 1) FieldSpec('grades', 'For these grades', type: FieldType.multi, options: grades, value: grade, required: true, hint: 'Tick more grades to add it to all of them at once.'),
      const FieldSpec(
        'exams',
        'Has exams and report cards',
        type: FieldType.checkbox,
        hint: 'Off: only the timetable, teachers and lesson registers. It never shows in exams, marks, report cards or averages.',
      ),
    ],
    onSubmit: (v) async {
      final name = v.text('name') ?? '';
      if (name.isEmpty) throw 'Give the subject a name.';
      final chosen = grades.length > 1 ? v.many('grades') : [grade];
      if (chosen.isEmpty) throw 'Choose a grade.';
      final has = [
        for (final g in chosen)
          if (s.db.count('SELECT count(*) FROM subjects WHERE grade = ? AND lower(name) = ?', [bytesOf(g), name.toLowerCase()]) > 0) grades.firstWhere((x) => x.$1 == g).$2,
      ];
      if (has.isNotEmpty) throw has.length == 1 && chosen.length == 1 ? 'This grade already has a subject with that name.' : '${has.join(', ')} already ${has.length == 1 ? 'has' : 'have'} a subject with that name.';
      for (final g in chosen) {
        saveNewSubject(s.sync, grade: g, name: name, colour: colour, exams: v.flag('exams'));
      }
    },
  );
  if (ok) done('Subject added.', offline: !s.sync.online);
}

/// Adds the school's own subject to a grade, here first and then at the school. Returns its id.
String saveNewSubject(SchoolSync sync, {required String grade, required String name, required int colour, required bool exams}) {
  final id = newId(), pos = ((sync.db.value('SELECT max(position) FROM subjects WHERE grade = ?', [bytesOf(grade)]) as int?) ?? -1) + 1;
  sync.act(
    'subjects',
    'add',
    SubjectsAdd(id: id, grade: bytesOf(grade), name: name, colour: Int64(colour), exams: exams),
    what: 'Add the subject $name',
    local: (l) => l.put('subjects', {'id': id, 'grade': bytesOf(grade), 'name': name, 'position': pos, 'own': 1, 'exams': exams ? 1 : 0, 'colour': colour}),
  );
  return hexOf(id);
}

Future<void> editSubject(BuildContext context, SubjectRow x) async {
  final s = School.of(context);
  final grade = s.db.value('SELECT grade FROM subjects WHERE id = ?', [bytesOf(x.id)]);
  final groups = [
    for (final g in s.db.select('SELECT id, name FROM subject_groups WHERE grade = ? ORDER BY name', [grade])) (hexOf(g['id']), (g['name'] as String?) ?? ''),
  ];
  var colour = x.colour;
  final setsUp = s.access.anywhere('subjects', 'setup'), edits = x.own && s.access.anywhere('subjects', 'edit');
  final ok = await openForm(
    context,
    title: x.name,
    intro: x.own ? null : 'A subject of the curriculum: its name and colour come from Eduxal. Here you say whether students choose it.',
    submit: 'Save',
    fields: [
      if (edits) FieldSpec('name', 'Name', value: x.name, required: true, max: 80),
      if (edits)
        FieldSpec(
          'colour',
          'Colour',
          custom: (c, v, set) => ColourRow(
            value: colour,
            onChanged: (i) {
              colour = i;
              set('$i');
            },
          ),
        ),
      if (edits)
        FieldSpec('exams', 'Has exams and report cards', type: FieldType.checkbox, value: x.exams, hint: 'Off: only timetable, teachers and lesson registers.'),
      if (setsUp)
        FieldSpec(
          'optional',
          'Students choose this subject',
          type: FieldType.checkbox,
          value: x.optional,
          hint: 'On: it is optional, and each student takes it only when chosen for them. Everyone who has it now keeps it until you change it.',
        ),
      if (setsUp && groups.isNotEmpty) FieldSpec('pick', 'Group of optional subjects', type: FieldType.select, value: x.pick ?? '', options: [('', 'None'), ...groups]),
    ],
    onSubmit: (v) async {
      if (setsUp && x.optional && !v.flag('optional') && x.takers > 0) {
        final yes = await confirm(
          context,
          title: 'Everyone takes ${x.name}?',
          body: 'It becomes compulsory for the whole grade, and the list of the ${x.takers} who chose it goes. Marks stay.',
          yes: 'Compulsory',
          danger: true,
        );
        if (!yes) throw 'Nothing was changed.';
      }
      if (edits) {
        final name = v.text('name') ?? x.name;
        if (name != x.name || colour != x.colour || v.flag('exams') != x.exams) {
          final change = <String, Object?>{};
          if (name != x.name) change['name'] = name;
          if (colour != x.colour) change['colour'] = colour;
          if (v.flag('exams') != x.exams) change['exams'] = v.flag('exams') ? 1 : 0;
          s.sync.act(
            'subjects',
            'edit',
            SubjectsEdit(
              id: bytesOf(x.id),
              name: name != x.name ? name : null,
              colour: colour != x.colour ? Int64(colour) : null,
              exams: v.flag('exams') != x.exams ? v.flag('exams') : null,
            ),
            what: 'Change the subject ${x.name}',
            local: (l) => l.put('subjects', {'id': bytesOf(x.id), ...change}),
          );
        }
      }
      if (!setsUp) return;
      final want = v.flag('optional');
      final pick = want && groups.isNotEmpty && (v['pick'] as String? ?? '').isNotEmpty ? v['pick'] as String : null;
      if (want != x.optional || pick != x.pick) {
        setOptional(s.sync, [(x.id, want, pick)], what: want ? '${x.name} becomes optional' : '${x.name} becomes compulsory');
      }
    },
  );
  if (ok) done('Saved.', offline: !s.sync.online);
}

/// Adds a subject the school made to other grades too (a grade that has one by that name keeps its own).
Future<void> spreadSubject(BuildContext context, GradeData d, SubjectRow x) async {
  final s = School.of(context);
  bool has(String grade) => s.db.count('SELECT count(*) FROM subjects WHERE grade = ? AND lower(trim(name)) = ?', [bytesOf(grade), x.name.trim().toLowerCase()]) > 0;
  final others = [
    for (final g in d.grades)
      if (g.id != d.grade && !has(g.id)) g,
  ];
  if (others.isEmpty) return toast('Every other grade already has a subject called ${x.name}.');
  final ok = await openForm(
    context,
    title: 'Copy ${x.name}',
    intro: 'It is added to the grades you choose, with its colour and whether it has exams.',
    submit: 'Copy',
    fields: [
      FieldSpec('to', 'To', type: FieldType.multi, options: [for (final g in others) (g.id, g.name)], required: true),
    ],
    onSubmit: (v) async {
      final to = v.many('to');
      if (to.isEmpty) throw 'Choose a grade.';
      for (final g in to) {
        saveNewSubject(s.sync, grade: g, name: x.name, colour: x.colour, exams: x.exams);
      }
    },
  );
  if (ok) done('Copied.', offline: !s.sync.online);
}

/// Removes a subject the school made (only while nothing uses it).
Future<void> removeOwnSubject(BuildContext context, SubjectRow x) async {
  final s = School.of(context);
  // what the school would refuse is said here at once
  final id = bytesOf(x.id);
  for (final (table, words) in [('allocations', 'a teacher has it in a class'), ('joint_members', 'it is in a joint subject'), ('papers', 'it has exam papers'), ('limits', 'a timetable rule names it')]) {
    if (s.db.count('SELECT count(*) FROM $table WHERE subject = ?', [id]) > 0) {
      return toast('${x.name} cannot be removed yet: $words. Take that away first.', bad: true);
    }
  }
  final yes = await confirm(
    context,
    title: 'Remove ${x.name}?',
    body: 'It goes from this grade. Only a subject nothing uses can be removed.',
    yes: 'Remove',
    danger: true,
  );
  if (!yes) return;
  s.sync.act(
    'subjects',
    'remove',
    SubjectsRemove(id: bytesOf(x.id)),
    what: 'Remove the subject ${x.name}',
    local: (l) => l.remove('subjects', {'id': bytesOf(x.id)}),
  );
}

/// What becomes optional or compulsory, for a grade (all in one grade). Everyone in the grade who has a subject that becomes optional keeps it.
void setOptional(SchoolSync sync, List<(String id, bool optional, String? pick)> rows, {required String what}) {
  sync.act(
    'subjects',
    'setup',
    SubjectsSetup(
      subjects: [for (final r in rows) SubjectsSetup_SubjectsItem(id: bytesOf(r.$1), optional: r.$2, pick: r.$3 == null ? null : bytesOf(r.$3!))],
    ),
    what: what,
    local: (l) {
      final now = DateTime.now().millisecondsSinceEpoch;
      for (final r in rows) {
        final was = sync.db.first('SELECT optional, grade FROM subjects WHERE id = ?', [bytesOf(r.$1)]);
        if (was == null) continue;
        if (r.$2 && was['optional'] != 1) {
          for (final p in sync.db.select(
            'SELECT p.student FROM placements p JOIN streams s ON s.id = p.stream WHERE p."left" IS NULL AND s.closed IS NULL AND s.grade = ?',
            [was['grade']],
          )) {
            l.put('takes', {'student': p['student'], 'subject': bytesOf(r.$1), 'created': now});
          }
        }
        if (!r.$2) {
          for (final t in sync.db.select('SELECT student FROM takes WHERE subject = ?', [bytesOf(r.$1)])) {
            l.remove('takes', {'student': t['student'], 'subject': bytesOf(r.$1)});
          }
        }
        l.put('subjects', {'id': bytesOf(r.$1), 'optional': r.$2 ? 1 : null, 'pick': r.$2 && r.$3 != null ? bytesOf(r.$3!) : null});
      }
    },
  );
}

// ---------- groups of optional subjects ----------

/// A group that is there: change it, or take it away (its subjects stay optional, in no group).
Future<void> changeGroup(BuildContext context, String grade, GroupRow g) async {
  final s = School.of(context);
  final what = !s.access.anywhere('subject_groups', 'remove') ? 'edit' : await pickAction(context, title: g.name, actions: const [('edit', 'Edit'), ('remove', 'Remove')]);
  if (what == null || !context.mounted) return;
  if (what == 'edit') return editGroup(context, grade, g);
  final yes = await confirm(context, title: 'Remove the group ${g.name}?', body: 'Its subjects stay optional, in no group. What students chose stays.', yes: 'Remove', danger: true);
  if (!yes) return;
  s.sync.act(
    'subject_groups',
    'remove',
    SubjectGroupsRemove(id: bytesOf(g.id)),
    what: 'Remove the group ${g.name}',
    local: (l) {
      for (final r in s.db.select('SELECT id FROM subjects WHERE pick = ?', [bytesOf(g.id)])) {
        l.put('subjects', {'id': r['id'], 'pick': null});
      }
      l.remove('subject_groups', {'id': bytesOf(g.id)});
    },
  );
  done('Group removed.', offline: !s.sync.online);
}

Future<void> editGroup(BuildContext context, String grade, GroupRow? g) async {
  final s = School.of(context);
  final ok = await openForm(
    context,
    title: g == null ? 'A group of optional subjects' : g.name,
    intro: 'Students choose some of the subjects in a group, for example 1 of Arabic, Business and Computer. Put a subject in a group when you open it.',
    submit: 'Save',
    fields: [
      FieldSpec('name', 'Name', value: g?.name, required: true, max: 60),
      FieldSpec('count', 'How many to choose (0: as many as they like)', type: FieldType.number, value: '${g?.count ?? 1}'),
    ],
    onSubmit: (v) async {
      final name = v.text('name') ?? '';
      final n = int.tryParse(v.text('count') ?? '') ?? 1;
      if (name.isEmpty) throw 'Give the group a name.';
      if (n < 0 || n > 20) throw 'Choose a number from 0 to 20.';
      if (g == null) {
        final id = newId();
        s.sync.act(
          'subject_groups',
          'add',
          SubjectGroupsAdd(id: id, grade: bytesOf(grade), name: name, count: Int64(n)),
          what: 'Add the group $name',
          local: (l) => l.put('subject_groups', {'id': id, 'grade': bytesOf(grade), 'name': name, 'count': n}),
        );
      } else {
        s.sync.act(
          'subject_groups',
          'edit',
          SubjectGroupsEdit(id: bytesOf(g.id), name: name, count: Int64(n)),
          what: 'Change the group $name',
          local: (l) => l.put('subject_groups', {'id': bytesOf(g.id), 'name': name, 'count': n}),
        );
      }
    },
  );
  if (ok) done('Saved.', offline: !s.sync.online);
}

// ---------- copying to other grades ----------

/// Which subjects of [from] have a subject of the same name in [to]: what a copy would change, and what it would leave (no match).
({List<String> matched, List<String> unmatched}) copyPreview(Db db, String from, String to) {
  final mine = [
    for (final r in db.select('SELECT name, optional FROM subjects WHERE grade = ?', [bytesOf(from)]))
      (name: (r['name'] as String?) ?? '', optional: r['optional'] == 1),
  ];
  final there = {
    for (final r in db.select('SELECT name FROM subjects WHERE grade = ?', [bytesOf(to)])) ((r['name'] as String?) ?? '').trim().toLowerCase(),
  };
  return (
    matched: [
      for (final m in mine)
        if (there.contains(m.name.trim().toLowerCase())) m.name,
    ],
    unmatched: [
      for (final m in mine)
        if (!there.contains(m.name.trim().toLowerCase()) && m.optional) m.name,
    ],
  );
}

Future<void> copyToGrades(BuildContext context, GradeData d) async {
  final s = School.of(context);
  final from = d.grade!;
  final others = [
    for (final g in d.grades)
      if (g.id != from) g,
  ];
  if (others.isEmpty) return toast('There is no other grade to copy to.', bad: true);
  var chosen = const <String>[];
  final ok = await openForm(
    context,
    title: 'Copy to other grades',
    intro:
        'Which subjects are compulsory and which optional, and the groups, are copied by the name of the subject. A subject that another grade does not have is left out, and the list tells you which.',
    submit: 'Copy',
    fields: [
      FieldSpec('to', 'To', type: FieldType.multi, options: [for (final g in others) (g.id, g.name)], required: true),
    ],
    onSubmit: (v) async {
      final to = v.many('to');
      if (to.isEmpty) throw 'Choose a grade.';
      chosen = to.toList();
      for (final g in to) {
        for (final r in s.db.select('SELECT id, name, optional, pick FROM subjects WHERE grade = ?', [bytesOf(from)])) {
          final match = s.db.first('SELECT id, optional FROM subjects WHERE grade = ? AND lower(name) = ?', [
            bytesOf(g),
            ((r['name'] as String?) ?? '').trim().toLowerCase(),
          ]);
          if (match == null) continue;
          // the group by name, made in the other grade when it has none
          String? pick;
          if (r['optional'] == 1 && r['pick'] != null) {
            final src = s.db.first('SELECT name, count FROM subject_groups WHERE id = ?', [r['pick']]);
            final have = s.db.first('SELECT id FROM subject_groups WHERE grade = ? AND lower(name) = ?', [
              bytesOf(g),
              ((src?['name'] as String?) ?? '').toLowerCase(),
            ]);
            if (have != null) {
              pick = hexOf(have['id']);
            } else if (src != null) {
              final id = newId();
              s.sync.act(
                'subject_groups',
                'add',
                SubjectGroupsAdd(id: id, grade: bytesOf(g), name: src['name'] as String, count: Int64((src['count'] as int?) ?? 1)),
                what: 'Add the group ${src['name']}',
                local: (l) => l.put('subject_groups', {'id': id, 'grade': bytesOf(g), 'name': src['name'], 'count': src['count']}),
              );
              pick = hexOf(id);
            }
          }
          if ((match['optional'] == 1) != (r['optional'] == 1) || pick != null) {
            setOptional(s.sync, [(hexOf(match['id']), r['optional'] == 1, pick)], what: 'Copy ${r['name']} to the other grade');
          }
        }
      }
    },
  );
  if (!ok || !context.mounted) return;
  final left = <String>{};
  for (final g in chosen) {
    left.addAll(copyPreview(s.db, from, g).unmatched);
  }
  done(left.isEmpty ? 'Copied.' : 'Copied. No subject of that name in some of those grades: ${left.join(', ')}.', offline: !s.sync.online);
}

// ---------- who takes what ----------

/// The optional subjects of a grade, and who takes them, for a class: a grid of students by subjects.
class TakesGridPage extends StatelessWidget {
  const TakesGridPage({super.key, required this.stream});
  final String stream;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<({String name, List<SubjectRow> subjects, List<({String id, String name})> students, Set<String> has, Map<String, GroupRow> groups})>(
      tables: const {'subjects', 'takes', 'placements', 'students', 'streams', 'subject_groups', 'joint_members', 'joint_classes', 'joint_students'},
      query: (db, s) {
        final st = db.first('SELECT name, grade FROM streams WHERE id = ?', [bytesOf(stream)]);
        final d = loadGrade(db, st == null ? null : hexOf(st['grade']));
        final students = [
          for (final r in db.select(
            'SELECT st.id, st.name FROM placements p JOIN students st ON st.id = p.student WHERE p.stream = ? AND p."left" IS NULL ORDER BY st.name',
            [bytesOf(stream)],
          ))
            (id: hexOf(r['id']), name: (r['name'] as String?) ?? ''),
        ];
        return (
          name: (st?['name'] as String?) ?? 'Class',
          subjects: [
            for (final x in d.subjects)
              if (x.optional) x,
          ],
          students: students,
          has: {for (final t in db.select('SELECT student, subject FROM takes')) '${hexOf(t['student'])}|${hexOf(t['subject'])}'},
          groups: {for (final g in d.groups) g.id: g},
        );
      },
      builder: (context, d) {
        final wide = isWide(context);
        final may = s.access.can('takes', 'choose', [(scope: Scope.stream, object: stream)]);
        Widget cell(String student, SubjectRow x) {
          final on = d.has.contains('$student|${x.id}');
          return SizedBox(
            width: 92,
            height: 48,
            child: Semantics(
              button: true,
              toggled: on,
              label: x.name,
              child: InkWell(
                onTap: !may ? null : () => chooseSubjects(s.sync, [student], add: on ? const [] : [x.id], remove: on ? [x.id] : const []),
                child: Center(
                  child: on
                      ? Icon(Icons.check_circle, color: swatch(x.colour), size: 26)
                      : const Icon(Icons.radio_button_unchecked, color: Color(0xFFB9BDCB), size: 26),
                ),
              ),
            ),
          );
        }

        String? problem(String student) {
          for (final g in d.groups.values) {
            if (g.count == 0) continue;
            final mine = [
              for (final x in d.subjects)
                if (x.pick == g.id && d.has.contains('$student|${x.id}')) x,
            ].length;
            if (mine != g.count) return mine < g.count ? 'Choose ${g.count - mine} more of ${g.name}' : '${g.name}: ${mine - g.count} too many';
          }
          return null;
        }

        return DrillPage(
          title: 'Who takes what',
          subtitle: d.name,
          children: [
            const SizedBox(height: 12),
            if (d.subjects.isEmpty) const Note('This grade has no optional subjects. Open a subject and say that students choose it.', tint: Tint.muted),
            if (d.subjects.isNotEmpty)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        SizedBox(width: wide ? 240 : 150),
                        for (final x in d.subjects)
                          SizedBox(
                            width: 92,
                            child: InkWell(
                              onTap: !may ? null : () => _everyone(context, s, d.students, x),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                                child: Column(
                                  children: [
                                    SwatchDot(x.colour, size: 14),
                                    const SizedBox(height: 4),
                                    Text(
                                      x.name,
                                      textAlign: TextAlign.center,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: Ex.text(size: 12.5, weight: FontWeight.w700),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    for (final st in d.students)
                      Container(
                        decoration: const BoxDecoration(
                          border: Border(top: BorderSide(color: kLine)),
                        ),
                        child: Row(
                          children: [
                            SizedBox(
                              width: wide ? 240 : 150,
                              child: Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      st.name,
                                      style: Ex.text(size: 14, weight: FontWeight.w600),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    if (problem(st.id) case final p?) Text(p, style: Ex.text(size: 11.5, color: Ex.amberInk), maxLines: 2),
                                  ],
                                ),
                              ),
                            ),
                            for (final x in d.subjects) cell(st.id, x),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }

  /// A subject's heading: everybody in the class takes it, or nobody does.
  Future<void> _everyone(BuildContext context, SchoolCtx s, List<({String id, String name})> students, SubjectRow x) async {
    final all = await openSheet<bool>(
      context,
      title: x.name,
      builder: (c) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Item(icon: Icons.check_circle, title: 'Everyone in the class takes it', tint: Tint.teal, onTap: () => Navigator.of(c).pop(true)),
          Item(icon: Icons.cancel_outlined, title: 'Nobody in the class takes it', onTap: () => Navigator.of(c).pop(false)),
        ],
      ),
    );
    if (all == null) return;
    chooseSubjects(s.sync, [for (final st in students) st.id], add: all ? [x.id] : const [], remove: all ? const [] : [x.id]);
  }
}

/// Chooses optional subjects for one student or many: on this device first, then at the school. Dropping a subject keeps their old marks.
void chooseSubjects(SchoolSync sync, List<String> students, {List<String> add = const [], List<String> remove = const []}) {
  final now = DateTime.now().millisecondsSinceEpoch;
  sync.act(
    'takes',
    'choose',
    TakesChoose(students: [for (final x in students) bytesOf(x)], add: [for (final x in add) bytesOf(x)], remove: [for (final x in remove) bytesOf(x)]),
    what: students.length == 1 ? 'Change the optional subjects of a student' : 'Change the optional subjects of ${students.length} students',
    local: (l) {
      for (final st in students) {
        for (final a in add) {
          l.put('takes', {'student': bytesOf(st), 'subject': bytesOf(a), 'created': now});
        }
        for (final r in remove) {
          l.remove('takes', {'student': bytesOf(st), 'subject': bytesOf(r)});
        }
      }
    },
  );
}

/// On a student's page: the subjects of their grade, always there for a student in a class. Those who may change them get an Edit button:
/// every subject of the grade with a check for those the student takes, added and removed and saved once. A joint subject offers its choice
/// of member. A subject everybody in the grade takes can be taken off for one student by someone who sets up subjects: it then becomes
/// optional in the grade (the others keep it, their work and marks stay) and is taken off for this student.
class StudentSubjects extends StatelessWidget {
  const StudentSubjects({super.key, required this.student, this.bare = false});
  final String student;

  /// Inside the student page's Subjects tab: no title of its own, and each subject names its teacher.
  final bool bare;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final stream = s.db.value('SELECT stream FROM placements WHERE student = ? AND "left" IS NULL LIMIT 1', [bytesOf(student)]);
    final chain = <Place>[(scope: Scope.student, object: student), if (stream != null) (scope: Scope.stream, object: hexOf(stream))];
    final may = s.access.can('takes', 'choose', chain), mayJoin = s.access.can('joints', 'assign', chain);
    return SchoolWatch<StudentSubjectsData?>(
      tables: const {'subjects', 'takes', 'placements', 'streams', 'joints', 'joint_members', 'joint_classes', 'joint_students', 'subject_groups', 'grades'},
      query: (db, s) => loadStudentSubjects(db, student),
      builder: (context, d) {
        // in no class now: no subjects to show
        if (d == null) return const SizedBox.shrink();
        final mayEdit = may && (d.plain.isNotEmpty);
        String? teacher(String subject) => s.db.value('SELECT u.name FROM allocations a JOIN users u ON u.id = a.teacher WHERE a.subject = ? AND a.stream IN (SELECT stream FROM placements WHERE student = ? AND "left" IS NULL) LIMIT 1', [bytesOf(subject), bytesOf(student)]) as String?;
        String withTeacher(String subject, String meta) => [?teacher(subject), meta].join(' · ');
        return Group(
          title: bare ? '' : 'Subjects',
          top: bare ? 8 : 22,
          empty: 'No subjects in ${d.gradeName} yet.',
          trailing: mayEdit ? Tip(icon: Icons.edit_outlined, label: 'Edit subjects', onPressed: () => editStudentSubjects(context, s, student, d)) : null,
          children: [
            for (final x in d.plain)
              if (d.takes.contains(x.id))
                Item(
                  icon: Icons.book_outlined,
                  leading: SwatchDot(x.colour, size: 26),
                  title: x.name,
                  meta: withTeacher(x.id, x.optional ? 'Chosen' : (x.own ? 'Everybody in ${d.gradeName} takes it · the school\'s own' : 'Everybody in ${d.gradeName} takes it')),
                ),
            for (final j in d.joints)
              Item(
                icon: Icons.person_search_outlined,
                leading: d.memberOf(j) == null ? null : SwatchDot(j.colour, size: 26),
                title: d.memberOf(j)?.subjectName ?? 'No choice yet in ${j.name}',
                meta: d.memberOf(j) == null
                    ? 'One of ${j.members.map((m) => m.subjectName).toSet().join(', ')}'
                    : '${j.name}${j.members.length > 1 ? ' · ${d.memberOf(j)!.teacherName}' : ''}',
                tint: d.memberOf(j) == null ? Tint.amber : Tint.ink,
                tag: mayJoin ? (d.memberOf(j) == null ? 'Choose' : 'Change') : null,
                tagTint: Tint.amber,
                chevron: mayJoin,
                onTap: mayJoin ? () => chooseMember(context, s, j, [student]) : null,
              ),
          ],
        );
      },
    );
  }
}

/// What a student's Subjects part shows: the subjects of their grade that are not in a joint subject, and the joint subjects of their class.
class StudentSubjectsData {
  StudentSubjectsData(this.grade, this.gradeName, this.plain, this.joints, this.takes, this.members);
  final String grade;
  final String gradeName;
  final List<SubjectRow> plain;
  final List<JointRow> joints;
  final Set<String> takes;

  /// joint id -> the member this student has (null: none chosen yet and several to choose from)
  final Map<String, MemberRow?> members;
  MemberRow? memberOf(JointRow j) => members[j.id];
}

StudentSubjectsData? loadStudentSubjects(Db db, String student) {
  final grade = db.value('SELECT s.grade FROM placements p JOIN streams s ON s.id = p.stream WHERE p.student = ? AND p."left" IS NULL LIMIT 1', [bytesOf(student)]);
  if (grade == null) return null;
  final d = loadGrade(db, hexOf(grade));
  final takes = Takes.of(db);
  final mine = {for (final r in db.select('SELECT stream FROM placements WHERE student = ? AND "left" IS NULL', [bytesOf(student)])) hexOf(r['stream'])};
  // only the joint subjects of this student's own classes
  final joints = [
    for (final j in d.joints)
      if (j.classes.any((c) => mine.contains(c.id))) j,
  ];
  final inJoint = {for (final j in joints) for (final m in j.members) m.subject};
  final members = <String, MemberRow?>{};
  for (final j in joints) {
    MemberRow? have;
    for (final m in j.members) {
      if (takes.takes(student, m.subject) && (j.members.length == 1 || takes.inMember(student, m.id))) have = m;
    }
    members[j.id] = have;
  }
  return StudentSubjectsData(
    hexOf(grade),
    d.grades.firstWhere((g) => g.id == hexOf(grade)).name,
    [
      for (final x in d.subjects)
        if (!inJoint.contains(x.id)) x,
    ],
    joints,
    {
      for (final x in d.subjects)
        if (takes.takes(student, x.id)) x.id,
    },
    members,
  );
}

/// The Edit of a student's subjects: all the subjects of the grade, a check for those the student takes, saved once.
Future<void> editStudentSubjects(BuildContext context, SchoolCtx s, String student, StudentSubjectsData d) async {
  final maySetUp = s.access.can('subjects', 'setup', [(scope: Scope.grade, object: d.grade)]);
  final ok = await openForm(
    context,
    title: 'Subjects of the student',
    intro: 'Check the subjects the student takes. Everybody in ${d.gradeName} takes the ones marked "all".',
    submit: 'Save',
    fields: [
      FieldSpec(
        'subjects',
        'Takes',
        type: FieldType.multi,
        options: [for (final x in d.plain) (x.id, x.optional ? x.name : '${x.name} (all)')],
        value: [
          for (final x in d.plain)
            if (d.takes.contains(x.id)) x.id,
        ].join(','),
      ),
    ],
    onSubmit: (v) async {
      final now = v.many('subjects').toSet();
      final add = [
        for (final x in d.plain)
          if (x.optional && now.contains(x.id) && !d.takes.contains(x.id)) x.id,
      ];
      final remove = [
        for (final x in d.plain)
          if (x.optional && !now.contains(x.id) && d.takes.contains(x.id)) x.id,
      ];
      // a subject of everybody: take it off for this student only
      final off = [
        for (final x in d.plain)
          if (!x.optional && !now.contains(x.id) && d.takes.contains(x.id)) x,
      ];
      if (off.isNotEmpty) {
        final names = off.map((x) => x.name).join(', ');
        if (!maySetUp) {
          throw '$names: everybody in ${d.gradeName} takes ${off.length == 1 ? 'it' : 'them'}. Only someone who sets up the subjects of the grade can take ${off.length == 1 ? 'it' : 'them'} off for one student.';
        }
        final yes = await confirm(
          context,
          title: off.length == 1 ? 'Make $names optional in ${d.gradeName}?' : 'Make these optional in ${d.gradeName}?',
          body:
              '$names ${off.length == 1 ? 'is' : 'are'} taken by everybody in ${d.gradeName}. To take ${off.length == 1 ? 'it' : 'them'} off for one student, '
              '${off.length == 1 ? 'it becomes optional' : 'they become optional'} in the grade. All the other students keep ${off.length == 1 ? 'it' : 'them'}. Work and marks stay.',
          yes: 'Make optional',
        );
        if (!yes) throw 'Nothing was changed.';
        setOptional(s.sync, [for (final x in off) (x.id, true, null)], what: '$names ${off.length == 1 ? 'becomes' : 'become'} optional');
        remove.addAll([for (final x in off) x.id]);
      }
      if (add.isNotEmpty || remove.isNotEmpty) chooseSubjects(s.sync, [student], add: add, remove: remove);
    },
  );
  if (ok) done('Saved.', offline: !s.sync.online);
}
