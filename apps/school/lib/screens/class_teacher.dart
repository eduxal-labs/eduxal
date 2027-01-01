// The class teacher of a class: shown on the class's page and in the list of classes, and set, changed or taken away there by those
// who may give the Class teacher role. It is the role given on the class (a relation on the class, server role number 7), through the
// same giving and taking of roles as everywhere (office_a_grant.dart), so it works offline in the same order.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;

import 'package:eduxal_school/ui/icons.dart';

import '../data/access.dart';
import '../data/db.dart';
import '../data/ids.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'office_a_grant.dart';
import 'classes_data.dart' show isClassTeacher, streamName;
import '../ui/person_row.dart' show PersonPhoto, PersonKind;
import 'office.dart' show openPerson;
import 'office_b_common.dart' show sheet;

/// The fixed identity of the Class teacher role (role number 7 of the school's defaults, as the server makes ids).
const classTeacherRoleId = '000000000000000000000007';

/// The school's Class teacher role: its fixed id, else (if that is gone) the role of that name. Never made up.
String? classTeacherRole(Db db) {
  if (db.count('SELECT count(*) FROM roles WHERE id = ?', [
        bytesOf(classTeacherRoleId),
      ]) >
      0)
    return classTeacherRoleId;
  final r = db.first(
    "SELECT id FROM roles WHERE name = 'Class teacher' ORDER BY enabled DESC LIMIT 1",
  );
  return r == null ? null : hexOf(r['id']);
}

typedef Holder1 = ({String id, String name});

/// Who holds the Class teacher role on this class now (usually one; two are both shown).
List<Holder1> classTeachersOf(Db db, String stream) {
  final role = classTeacherRole(db);
  if (role == null) return const [];
  final now = DateTime.now().millisecondsSinceEpoch;
  return [
    for (final r in db.select(
      'SELECT r.holder, u.name FROM relations r LEFT JOIN users u ON u.id = r.holder WHERE r.role = ? AND r.resource = ? AND r.object = ? AND r.kind = 0 AND (r.expires IS NULL OR r.expires > ?) ORDER BY u.name',
      [bytesOf(role), Scope.stream, bytesOf(stream), now],
    ))
      (id: hexOf(r['holder']), name: (r['name'] as String?) ?? 'Someone'),
  ];
}

/// May this person give (and take away) the Class teacher role? The school lets someone give a role only when they hold all of it.
bool mayGiveClassTeacher(SchoolCtx s) {
  final role = classTeacherRole(s.db);
  return role != null &&
      s.db.count('SELECT count(*) FROM roles WHERE id = ? AND enabled = 1', [
            bytesOf(role),
          ]) >
          0 &&
      giveableRoles(s).any((r) => r.$1 == role);
}

/// The teachers of the school: those who teach this class first, then the others, by name.
List<({String id, String name, bool teaches})> teacherChoices(
  Db db,
  String stream,
) {
  final teach = {
    for (final r in db.select(
      'SELECT DISTINCT teacher FROM allocations WHERE stream = ?',
      [bytesOf(stream)],
    ))
      hexOf(r['teacher']),
  };
  final out = [
    for (final r in db.select(
      'SELECT t.user, u.name FROM teachers t JOIN users u ON u.id = t.user LEFT JOIN staff st ON st.user = t.user WHERE coalesce(st.status, 0) <> 2 ORDER BY u.name',
    ))
      (
        id: hexOf(r['user']),
        name: (r['name'] as String?) ?? '',
        teaches: teach.contains(hexOf(r['user'])),
      ),
  ];
  out.sort(
    (a, b) => a.teaches == b.teaches
        ? a.name.toLowerCase().compareTo(b.name.toLowerCase())
        : (a.teaches ? -1 : 1),
  );
  return out;
}

/// "Mrs Otieno", "Mrs Otieno and Mr Kamau", or "No class teacher".
String classTeacherWords(List<Holder1> list) =>
    list.isEmpty ? 'No class teacher' : list.map((h) => h.name).join(' and ');

/// Gives [teacher] the role on the class and takes it from the others there, in this order, on this device first.
void setClassTeacher(
  SchoolCtx s, {
  required String stream,
  required String streamName,
  required String teacher,
  required String teacherName,
}) {
  final role = classTeacherRole(s.db);
  if (role == null) return;
  for (final old in classTeachersOf(s.db, stream)) {
    if (old.id == teacher) continue;
    revokeRole(
      s,
      role: role,
      roleName: 'Class teacher',
      scope: Scope.stream,
      object: stream,
      kind: Holder.user,
      holder: old.id,
      holderName: old.name,
    );
  }
  if (classTeachersOf(s.db, stream).any((h) => h.id == teacher)) return;
  giveRole(
    s,
    role: role,
    scope: Scope.stream,
    object: stream,
    kind: Holder.user,
    holder: teacher,
    what: 'Make $teacherName the class teacher of $streamName',
  );
}

/// The sheet for one class: who is its class teacher, with a way to change or remove them, and to choose one.
Future<void> editClassTeacher(BuildContext context, String stream) async {
  final s = School.of(context);
  if (!mayGiveClassTeacher(s)) return;
  final name = streamName(s.db, stream);
  final now = classTeachersOf(s.db, stream);
  final pick = await sheet<String>(
    context,
    title: 'Class teacher of $name',
    builder: (c) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final h in now)
          Item(
            icon: Icons.person_outline,
            leading: Face(h.name, size: 34),
            title: h.name,
            meta: 'Class teacher · tap to remove',
            tint: Tint.ink,
            onTap: () => Navigator.of(c).pop('remove:${h.id}'),
          ),
        Item(
          icon: Icons.swap_horiz,
          tint: Tint.teal,
          title: now.isEmpty
              ? 'Choose a class teacher'
              : 'Change the class teacher',
          chevron: true,
          onTap: () => Navigator.of(c).pop('choose'),
        ),
      ],
    ),
  );
  if (pick == null || !context.mounted) return;
  if (pick.startsWith('remove:')) {
    final h = now.firstWhere((x) => x.id == pick.substring(7));
    return takeRole(
      context,
      role: classTeacherRole(s.db)!,
      roleName: 'Class teacher',
      scope: Scope.stream,
      object: stream,
      kind: Holder.user,
      holder: h.id,
      holderName: h.name,
    );
  }
  await chooseClassTeacher(context, stream);
}

/// Picks one of the teachers (those who teach the class first, a search for the rest) and makes them the class teacher.
Future<void> chooseClassTeacher(BuildContext context, String stream) async {
  final s = School.of(context);
  if (!mayGiveClassTeacher(s)) return;
  final name = streamName(s.db, stream);
  final who = await sheet<Holder1>(
    context,
    title: 'Class teacher of $name',
    builder: (c) => _TeacherSearch(db: s.db, stream: stream),
  );
  if (who == null) return;
  final role = classTeacherRole(s.db)!;
  for (final old in classTeachersOf(s.db, stream)) {
    if (old.id != who.id &&
        refuseLockout(
          s,
          role: role,
          revoke: (role, Scope.stream, stream, Holder.user),
        ))
      return;
  }
  setClassTeacher(
    s,
    stream: stream,
    streamName: name,
    teacher: who.id,
    teacherName: who.name,
  );
  done('${who.name} is the class teacher of $name.', offline: !s.sync.online);
}

class _TeacherSearch extends StatefulWidget {
  const _TeacherSearch({required this.db, required this.stream});
  final Db db;
  final String stream;
  @override
  State<_TeacherSearch> createState() => _TeacherSearchState();
}

class _TeacherSearchState extends State<_TeacherSearch> {
  String q = '';
  @override
  Widget build(BuildContext context) {
    final all = teacherChoices(widget.db, widget.stream);
    final now = {
      for (final h in classTeachersOf(widget.db, widget.stream)) h.id,
    };
    final hits = [
      for (final t in all)
        if (q.isEmpty || t.name.toLowerCase().contains(q.toLowerCase())) t,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExSearchField(
          onChanged: (v) => setState(() => q = v.trim()),
          hint: 'Search teachers',
        ),
        const SizedBox(height: 10),
        if (hits.isEmpty)
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
              'No teacher matches.',
              style: Ex.text(size: 14, color: kMuted),
            ),
          ),
        for (final t in hits)
          Item(
            icon: Icons.person_outline,
            leading: Face(t.name, size: 34),
            title: t.name,
            meta: now.contains(t.id)
                ? 'Class teacher now'
                : (t.teaches ? 'Teaches this class' : null),
            tag: t.teaches && !now.contains(t.id) ? 'Teaches it' : null,
            tagTint: Tint.teal,
            onTap: () => Navigator.of(context).pop((id: t.id, name: t.name)),
          ),
      ],
    );
  }
}

/// The first figure of a class page: the class teacher's picture and name, or a + to choose one. A tap opens the person (for those who
/// may see staff) or, for those who may give the role, a sheet to open, change or take away; nothing is shown that cannot be used.
class ClassTeacherCell extends StatelessWidget {
  const ClassTeacherCell({super.key, required this.stream});
  final String stream;

  Future<void> _open(
    BuildContext context,
    SchoolCtx s,
    List<Holder1> list,
  ) async {
    final may = mayGiveClassTeacher(s);
    final see = s.access.anywhere('staff', 'view');
    if (list.isEmpty) return may ? chooseClassTeacher(context, stream) : null;
    if (!may) return see ? openPerson(context, list.first.id) : null;
    if (!see) return editClassTeacher(context, stream);
    final pick = await openSheet<String>(
      context,
      title: 'Class teacher',
      builder: (c) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final h in list)
            Item(
              icon: Icons.person_outline,
              leading: PersonPhoto(
                kind: PersonKind.user,
                id: h.id,
                name: h.name,
                size: 34,
              ),
              title: h.name,
              meta: 'Open their page',
              chevron: true,
              onTap: () => Navigator.of(c).pop('open:${h.id}'),
            ),
          Item(
            icon: Icons.swap_horiz,
            tint: Tint.teal,
            title: 'Change the class teacher',
            chevron: true,
            onTap: () => Navigator.of(c).pop('change'),
          ),
        ],
      ),
    );
    if (pick == null || !context.mounted) return;
    if (pick.startsWith('open:')) return openPerson(context, pick.substring(5));
    await editClassTeacher(context, stream);
  }

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<List<Holder1>>(
      tables: const {
        'relations',
        'roles',
        'users',
        'permissions',
        'memberships',
      },
      query: (db, s) => classTeachersOf(db, stream),
      builder: (context, list) {
        final may = mayGiveClassTeacher(s);
        // the person's own class: "You", also where the school gave them the class by another way than the role
        final me =
            list.any((h) => h.id == hexOf(s.meBytes)) ||
            (list.isEmpty && isClassTeacher(s.access, stream));
        final none = list.isEmpty && !me;
        final usable = none ? may : (may || s.access.anywhere('staff', 'view'));
        final name = me && list.length <= 1 ? 'You' : classTeacherWords(list);
        // big text grows the cell a little, never past the strip it sits in
        final grow = (MediaQuery.textScalerOf(context).scale(10) / 10).clamp(
          1.0,
          1.3,
        );
        return MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(grow)),
          child: Semantics(
            button: usable,
            label: none
                ? (may ? 'No class teacher. Choose one' : 'No class teacher')
                : 'Class teacher: $name',
            excludeSemantics: true,
            child: InkWell(
              key: const Key('class-teacher'),
              borderRadius: BorderRadius.circular(14),
              onTap: usable ? () => _open(context, s, list) : null,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    if (none)
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: may ? Ex.ink : Tint.muted.bg,
                        ),
                        child: Icon(
                          may ? Icons.add : LucideIcons.user,
                          size: 20,
                          color: may ? Colors.white : Tint.muted.fg,
                        ),
                      )
                    else if (list.isEmpty)
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Tint.ink.bg,
                        ),
                        child: Icon(
                          LucideIcons.user,
                          size: 20,
                          color: Tint.ink.fg,
                        ),
                      )
                    else
                      PersonPhoto(
                        kind: PersonKind.user,
                        id: list.first.id,
                        name: list.first.name,
                        size: 38,
                      ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            none ? (may ? 'Choose' : 'Not chosen') : name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Ex.text(
                              size: 15,
                              weight: FontWeight.w700,
                              color: none ? kMuted : Ex.ink,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Class teacher',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Ex.text(size: 12, color: kMuted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
