// The tabs of People: Students, Staff (Subordinate and Teachers), Guardians, Departments, Roles. Each is a page that
// sits inside the People menu (places.dart): the lists and their + are the ones People had before, rearranged.

import 'dart:async';

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/db.dart';
import '../data/ids.dart';
import '../data/people.dart';
import '../ui/kit.dart';
import '../ui/paging.dart';
import '../ui/person_row.dart';
import '../ui/tabs_row.dart';
import '../ui/scope.dart';
import 'office.dart' show openPerson, openStudent;
import 'office_a_common.dart';
import 'office_a_people.dart';
import 'office_b_common.dart';
import 'office_departments.dart';
import 'office_people.dart';
import 'office_students.dart' show StudentsArea;
import 'places.dart';
import 'roles_tab.dart';
import 'school_directory.dart';
import 'specialties.dart';

/// The People menu: its tabs, with Departments left out while there is none and no right to make one.
class PeoplePlace extends StatelessWidget {
  const PeoplePlace({super.key, this.at});
  final PlaceAt? at;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<int>(
      tables: const {'departments'},
      query: (db, s) => db.count('SELECT count(*) FROM departments'),
      builder: (context, departments) {
        final canMake = s.access.anywhere('departments', 'create');
        final tabs = [for (final t in peopleTabsFor(s.access)) if (t.key != 'departments' || departments > 0 || canMake) t];
        return PlaceFrame(
          dest: 'people',
          at: at,
          tabs: tabs,
          build: (context, tab, sub, arg) => switch (tab) {
            'students' => const StudentsPlace(),
            'guardians' => const GuardiansPlace(),
            'departments' => const DepartmentsPlace(),
            'roles' => RolesPlace(sub: sub),
            _ => StaffPlace(sub: sub, arg: arg),
          },
        );
      },
    );
  }
}

/// Students: the full list for those who run students, otherwise the directory (no back button of its own).
class StudentsPlace extends StatelessWidget {
  const StudentsPlace({super.key});
  @override
  Widget build(BuildContext context) {
    final a = School.of(context).access;
    return a.officeAreas.any((x) => x.key == 'students') ? const StudentsArea() : const DirectoryPage(staff: false, inside: true);
  }
}

/// The part of Staff last used (kept while the app is open).
String _lastStaffSub = 'subordinate';

/// Staff: two lists, Subordinate (staff who are not teachers) and Teachers. Those who keep the staff add, invite and open
/// people; those who may only list them see the same two lists to read, with search.
class StaffPlace extends StatefulWidget {
  const StaffPlace({super.key, this.sub, this.arg});
  final String? sub;
  final String? arg;
  @override
  State<StaffPlace> createState() => _StaffPlaceState();
}

class _StaffPlaceState extends State<StaffPlace> {
  late String _sub = widget.sub == 'teachers' || widget.sub == 'subordinate' ? widget.sub! : _lastStaffSub;
  String _q = '';
  int _shown = pageSize;
  StreamSubscription<Set<String>>? _sub0;
  Db? _db;
  bool _opened = false;

  /// Invites made on this device are matched to the school's rows when they arrive.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final s = School.of(context);
    if (_db == s.db) return;
    _db = s.db;
    _sub0?.cancel();
    _sub0 = s.db.changes.listen((t) {
      if ((t.contains('users') || t.contains('memberships')) && mounted) reconcileInvites(School.of(context));
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => reconcileInvites(s));
    // a link to the invites ('invites') opens their list once
    if (widget.arg == 'invites' && !_opened) {
      _opened = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && s.access.officeAreas.any((x) => x.key == 'people')) go(context, const PeopleArea(tab: 'invites', only: true));
      });
    }
  }

  @override
  void dispose() {
    _sub0?.cancel();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant StaffPlace old) {
    super.didUpdateWidget(old);
    if (widget.sub != old.sub && (widget.sub == 'teachers' || widget.sub == 'subordinate')) _sub = widget.sub!;
  }

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final keep = s.access.officeAreas.any((x) => x.key == 'people');
    final canInvite = s.access.anywhere('staff', 'add') || s.access.anywhere('memberships', 'invite');
    final canView = s.access.anywhere('staff', 'view');
    final contact = s.access.anywhere('users', 'contact');
    return SchoolWatch<({List<_Person> people, int invites})>(
      tables: {...peopleTables, 'specialties'},
      query: (db, s) {
        final photos0 = photos(db), specs0 = specs(db);
        if (keep) {
          final d = peopleData(db);
          final teachers = {for (final t in d.teacherRows) t.id};
          final byId = {for (final t in d.teacherRows) t.id: t};
          return (
            people: [
              for (final p in d.staff)
                _Person(p.id, p.name, p.title, p.status, teachers.contains(p.id), p.roles, p.waiting),
              // a teacher with no staff row still is a teacher
              for (final t in d.teacherRows)
                if (!d.staff.any((p) => p.id == t.id)) _Person(t.id, t.name, '', t.status, true, '', t.waiting),
            ].map((p) => p.teacher ? p.withMeta(byId[p.id]!.teaches.isEmpty ? 'No classes yet' : byId[p.id]!.teaches, byId[p.id]!.license) : p).map((p) => p.withExtra(photos0[p.id], specs0[p.id] ?? const [])).toList(),
            invites: d.invites.length,
          );
        }
        return (
          people: [
            for (final r in db.select(
              '''SELECT u.id, u.name, u.phone, coalesce(st.title, 'Owner') AS title, coalesce(st.status, 0) AS status, EXISTS (SELECT 1 FROM teachers t WHERE t.user = u.id) AS teaches
                 FROM users u LEFT JOIN staff st ON st.user = u.id
                 WHERE (st.user IS NOT NULL AND st.status != 2) OR u.id IN ($ownersWithoutStaff) ORDER BY u.name''',
            ))
              _Person(hexOf(r['id']), r['name'] as String, (r['title'] as String?) ?? '', (r['status'] as int?) ?? 0, r['teaches'] == 1, '', false, phone: (r['phone'] as String?) ?? '').withExtra(photos0[hexOf(r['id'])], specs0[hexOf(r['id'])] ?? const []),
          ],
          invites: 0,
        );
      },
      builder: (context, d) {
        final wide = isWide(context);
        final q = _q.trim().toLowerCase();
        bool match(_Person p) => q.isEmpty || p.name.toLowerCase().contains(q) || p.title.toLowerCase().contains(q) || p.roles.toLowerCase().contains(q);
        final teachers = _sub == 'teachers';
        final all = [for (final p in d.people) if (p.teacher == teachers) p];
        final rows = [for (final p in all) if (match(p)) p];
        final shown = rows.take(_shown).toList();
        void open(_Person p) => keep ? openPersonPage(context, p.id) : (canView ? openPerson(context, p.id) : null);
        final (String? addLabel, VoidCallback? add) = !canInvite || !keep
            ? (null, null)
            : teachers
            ? ('Add a teacher', () => go(context, const InvitePage(teacher: true)))
            : ('Add someone', () => go(context, const InvitePage()));
        final make = teachers ? const Make('teachers') : const Make('staff');
        final invitesButton = keep && d.invites > 0 ? _InvitesButton(count: d.invites, onPressed: () => go(context, const PeopleArea(tab: 'invites', only: true))) : null;
        final search = TextField(
          decoration: box(hint: 'Name or job title').copyWith(prefixIcon: const Icon(Icons.search)),
          onChanged: (v) => setState(() {
            _q = v;
            _shown = pageSize;
          }),
        );
        Widget list() {
          if (all.isEmpty) {
            return teachers
                ? EmptyPage(
                    icon: LucideIcons.graduationCap,
                    title: 'No teachers yet',
                    body: canInvite && keep ? 'Add a teacher by their phone number, or open someone on the staff and make them a teacher.' : 'Teachers show here once the school adds them.',
                    addIcon: LucideIcons.userPlus,
                    addLabel: 'Add a teacher',
                    onAdd: canInvite && keep ? () => go(context, const InvitePage(teacher: true)) : null,
                    make: const Make('teachers'),
                  )
                : EmptyPage(
                    icon: Icons.badge_outlined,
                    title: 'No staff yet',
                    body: canInvite && keep ? 'Add teachers and staff by their phone number. They see this school once they accept.' : 'Staff show here once the school adds them.',
                    addIcon: LucideIcons.userPlus,
                    addLabel: 'Add someone',
                    onAdd: canInvite && keep ? () => go(context, const InvitePage()) : null,
                    make: const Make('staff'),
                  );
          }
          if (rows.isEmpty) return const Padding(padding: EdgeInsets.only(top: 22), child: Note('Nobody matches.', tint: Tint.muted));
          final more = rows.length > shown.length ? ShowMore(shown: shown.length, onPressed: () => setState(() => _shown += pageSize)) : null;
          if (wide && keep) {
            return Padding(
              padding: const EdgeInsets.only(top: 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ATable(
                    columns: teachers ? const [('Name', 14), ('Specialties', 18), ('Licence', 10), ('Status', 6)] : const [('Name', 14), ('Title', 10), ('Roles', 18), ('Status', 6)],
                    rows: [
                      for (final p in shown)
                        ARow(
                          teachers
                              ? [
                                  _withPhoto(p, nameCell(p.name, waiting: p.waiting)),
                                  cell(p.specialties.isEmpty ? 'None set' : specialtyWords(p.specialties), muted: p.specialties.isEmpty),
                                  cell(p.license ?? 'Not given', muted: p.license == null),
                                  cell(staffStatus[p.status] ?? 'Active', tint: p.status == 0 ? null : Tint.amber),
                                ]
                              : [
                                  _withPhoto(p, nameCell(p.name, waiting: p.waiting)),
                                  cell(p.title, muted: true),
                                  cell(p.roles),
                                  cell(staffStatus[p.status] ?? 'Active', tint: p.status == 0 ? null : Tint.amber),
                                ],
                          onTap: () => open(p),
                        ),
                    ],
                  ),
                  ?more,
                ],
              ),
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Group(
                title: teachers ? plural(rows.length, 'teacher') : '${plural(rows.length, 'member')} of staff',
                top: 18,
                children: [
                  for (final p in shown)
                    Item(
                      icon: teachers ? LucideIcons.graduationCap : Icons.person_outline,
                      leading: PersonPhoto(kind: PersonKind.user, id: p.id, name: p.name, stamp: p.photo, size: 36),
                      title: p.name,
                      waiting: p.waiting,
                      tag: p.status == 0 ? null : staffStatus[p.status],
                      tagTint: Tint.amber,
                      meta: keep
                          ? (teachers ? (p.specialties.isEmpty ? 'No specialties set' : specialtyWords(p.specialties)) : (p.title.isEmpty ? p.roles : '${p.title} · ${p.roles}'))
                          : [
                              p.title.isNotEmpty ? p.title : (p.teacher ? 'Teacher' : 'Staff'),
                              if (p.teacher && p.specialties.isNotEmpty) specialtyWords(p.specialties),
                              if (p.status == 1) 'on leave',
                              if (contact && p.phone.isNotEmpty) p.phone,
                            ].join(' · '),
                      onTap: keep || canView ? () => open(p) : null,
                    ),
                ],
              ),
              ?more,
            ],
          );
        }

        return SectionPage(
          fab: add == null ? null : areaFab(context, addLabel, add, make: make),
          children: [
            // no title (the menu and the tabs say where one is): the tabs, the invites waiting and the add button share one row
            TabsRow(
              tabs: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: wide ? 360 : double.infinity),
                child: Segments<String>(
                  items: const [('subordinate', 'Subordinate'), ('teachers', 'Teachers')],
                  value: _sub,
                  onChanged: (v) => setState(() {
                    _lastStaffSub = _sub = v;
                    _shown = pageSize;
                  }),
                ),
              ),
              tools: [if (wide && invitesButton != null) invitesButton],
              add: add == null ? null : AddAction(addLabel!, add, make: make, icon: LucideIcons.userPlus),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Align(alignment: Alignment.centerLeft, child: SizedBox(width: wide ? 420 : double.infinity, child: search)),
                ),
                if (!wide && invitesButton != null) ...[const SizedBox(width: 8), invitesButton],
              ],
            ),
            TabBody(id: _sub, child: list()),
          ],
        );
      },
    );
  }
}

class _Person {
  const _Person(this.id, this.name, this.title, this.status, this.teacher, this.roles, this.waiting, {this.phone = '', this.teaches = '', this.license, this.photo, this.specialties = const []});
  final String id;
  final String name;
  final String title;
  final int status;
  final bool teacher;
  final String roles;
  final bool waiting;
  final String phone;
  final String teaches;
  final String? license;

  /// users.photo (when the photo was set), and the subjects they are trained to teach.
  final int? photo;
  final List<String> specialties;
  _Person withMeta(String teaches, String? license) => _Person(id, name, title, status, teacher, roles, waiting, phone: phone, teaches: teaches, license: license, photo: photo, specialties: specialties);
  _Person withExtra(int? photo, List<String> specialties) => _Person(id, name, title, status, teacher, roles, waiting, phone: phone, teaches: teaches, license: license, photo: photo, specialties: specialties);
}

/// A small pill button with the number of invites waiting; opens their list.
class _InvitesButton extends StatelessWidget {
  const _InvitesButton({required this.count, required this.onPressed});
  final int count;
  final VoidCallback onPressed;
  @override
  Widget build(BuildContext context) => Tooltip(
    message: 'Invites waiting',
    child: Material(
      color: Tint.amber.bg,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.person_add_alt, size: 17, color: Tint.amber.fg),
              const SizedBox(width: 6),
              Text('Invites $count', style: Ex.text(size: 13, weight: FontWeight.w700, color: Tint.amber.fg)),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Guardians: each with their children (and class), whether they are in the app, and their phone for those who may see it.
class GuardiansPlace extends StatefulWidget {
  const GuardiansPlace({super.key});
  @override
  State<GuardiansPlace> createState() => _GuardiansPlaceState();
}

class _Kid {
  const _Kid(this.id, this.name, this.klass);
  final String id;
  final String name;
  final String klass;
}

class _Guardian {
  _Guardian(this.id, this.name, this.phone, this.inApp);
  final String id;
  final String name;
  final String phone;
  final bool inApp;
  final kids = <_Kid>[];
}

class _GuardiansPlaceState extends State<GuardiansPlace> {
  String _q = '';
  int _shown = pageSize;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final contact = s.access.anywhere('guardians', 'contact') || s.access.anywhere('users', 'contact');
    final canOpen = s.access.anywhere('students', 'view');
    return SchoolWatch<List<_Guardian>>(
      tables: const {'guardians', 'users', 'memberships', 'students', 'placements', 'streams'},
      query: (db, s) {
        final by = <String, _Guardian>{};
        for (final r in db.select(
          'SELECT u.id, u.name, u.phone, EXISTS (SELECT 1 FROM memberships m WHERE m.user = u.id AND m.status = 1) AS inapp FROM users u WHERE u.id IN (SELECT user FROM guardians) ORDER BY u.name',
        )) {
          by[hexOf(r['id'])] = _Guardian(hexOf(r['id']), (r['name'] as String?) ?? '', (r['phone'] as String?) ?? '', r['inapp'] == 1);
        }
        for (final r in db.select(
          'SELECT g.user, st.id, st.name, (SELECT pl.stream FROM placements pl WHERE pl.student = st.id AND pl."left" IS NULL LIMIT 1) AS stream FROM guardians g JOIN students st ON st.id = g.student ORDER BY st.name',
        )) {
          by[hexOf(r['user'])]?.kids.add(_Kid(hexOf(r['id']), (r['name'] as String?) ?? '', r['stream'] == null ? '' : streamLabel(db, r['stream'])));
        }
        return by.values.toList();
      },
      builder: (context, all) {
        final wide = isWide(context);
        final q = _q.trim().toLowerCase();
        final rows = [
          for (final g in all)
            if (q.isEmpty || g.name.toLowerCase().contains(q) || g.kids.any((k) => k.name.toLowerCase().contains(q))) g,
        ];
        final shown = rows.take(_shown).toList();
        Future<void> open(_Guardian g) async {
          if (g.kids.isEmpty) return;
          var id = g.kids.first.id;
          if (g.kids.length > 1) {
            final pick = await pickOne<String>(context, title: g.name, options: [for (final k in g.kids) (k.id, k.name, k.klass.isEmpty ? 'No class' : k.klass)]);
            if (pick == null || !context.mounted) return;
            id = pick;
          }
          openStudent(context, id);
        }

        String kids(_Guardian g) => g.kids.isEmpty ? 'No child linked' : g.kids.map((k) => k.klass.isEmpty ? k.name : '${k.name} (${k.klass})').join(', ');
        final search = TextField(
          decoration: box(hint: 'Guardian or child').copyWith(prefixIcon: const Icon(Icons.search)),
          onChanged: (v) => setState(() {
            _q = v;
            _shown = pageSize;
          }),
        );
        final more = rows.length > shown.length ? ShowMore(shown: shown.length, onPressed: () => setState(() => _shown += pageSize)) : null;
        return SectionPage(
          children: [
            Heading('Guardians', subtitle: all.isEmpty ? null : '${plural(all.length, 'guardian')}${all.where((g) => g.inApp).isEmpty ? '' : ' · ${all.where((g) => g.inApp).length} in the app'}'),
            const SizedBox(height: 10),
            Align(alignment: Alignment.centerLeft, child: SizedBox(width: wide ? 420 : double.infinity, child: search)),
            if (all.isEmpty)
              const EmptyPage(icon: LucideIcons.heartHandshake, title: 'No guardians yet', body: 'Guardians show here once they are linked to a student.')
            else if (rows.isEmpty)
              const Padding(padding: EdgeInsets.only(top: 22), child: Note('Nobody matches.', tint: Tint.muted))
            else if (wide)
              Padding(
                padding: const EdgeInsets.only(top: 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ATable(
                      columns: [('Name', 14), if (contact) ('Phone', 10), ('Children', 20), ('In the app', 6)],
                      rows: [
                        for (final g in shown)
                          ARow([
                            nameCell(g.name),
                            if (contact) cell(g.phone.isEmpty ? '—' : phoneShort(g.phone), muted: true),
                            cell(kids(g), muted: g.kids.isEmpty),
                            cell(g.inApp ? 'Yes' : 'Not yet', tint: g.inApp ? Tint.teal : Tint.amber),
                          ], leading: userFace(g.id, g.name), onTap: canOpen && g.kids.isNotEmpty ? () => open(g) : null),
                      ],
                    ),
                    ?more,
                  ],
                ),
              )
            else
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Group(
                    title: plural(rows.length, 'guardian'),
                    top: 18,
                    children: [
                      for (final g in shown)
                        Item(
                          icon: Icons.person_outline,
                          leading: PersonPhoto(kind: PersonKind.user, id: g.id, name: g.name, size: 36),
                          title: g.name,
                          tag: g.inApp ? 'In the app' : null,
                          tagTint: Tint.teal,
                          meta: [kids(g), if (contact && g.phone.isNotEmpty) phoneShort(g.phone)].join(' · '),
                          onTap: canOpen && g.kids.isNotEmpty ? () => open(g) : null,
                        ),
                    ],
                  ),
                  ?more,
                ],
              ),
          ],
        );
      },
    );
  }
}

/// Departments: what People showed under Departments before; + makes one.
class DepartmentsPlace extends StatelessWidget {
  const DepartmentsPlace({super.key});
  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final canDept = s.access.anywhere('departments', 'create');
    return SchoolWatch<List<DeptRow>>(
      tables: peopleTables,
      query: (db, s) => departmentsOf(db),
      builder: (context, rows) {
        final wide = isWide(context);
        final add = canDept && rows.isNotEmpty;
        return SectionPage(
          fab: add ? areaFab(context, 'Create a department', () => createDepartment(context), make: const Make('departments')) : null,
          children: [
            AreaHead(
              'Departments',
              more: [
                if (wide && add)
                  MakeAnchor(make: const Make('departments'), onManual: () => createDepartment(context), manualTip: 'Create a department', builder: (c, press) => Tip(icon: departmentAddIcon, label: 'Create a department', primary: true, onPressed: press)),
              ],
            ),
            DepartmentsTab(rows: rows),
          ],
        );
      },
    );
  }
}

/// Photos (users.photo) and specialties of everybody, by id.
Map<String, int> photos(Db db) => {for (final r in db.select('SELECT id, photo FROM users WHERE photo IS NOT NULL')) hexOf(r['id']): r['photo'] as int};
Map<String, List<String>> specs(Db db) {
  final out = <String, List<String>>{};
  for (final r in db.select('SELECT teacher, name FROM specialties ORDER BY name')) {
    (out[hexOf(r['teacher'])] ??= []).add(r['name'] as String);
  }
  return out;
}

/// The photo (or the initials) in front of a name in a table.
Widget _withPhoto(_Person p, Widget name) => Row(
  children: [
    PersonPhoto(kind: PersonKind.user, id: p.id, name: p.name, stamp: p.photo, size: 30),
    const SizedBox(width: 10),
    Expanded(child: name),
  ],
);
