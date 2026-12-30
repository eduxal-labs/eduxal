// The tabs of People: Students, Staff (Subordinate and Teachers), Guardians, Departments, Roles. Each is a page that
// sits inside the People menu (places.dart): the lists and their + are the ones People had before, rearranged.

import 'dart:async';

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/db.dart';
import '../data/ids.dart';
import '../data/people.dart';
import '../ui/filters.dart';
import '../ui/kit.dart';
import '../ui/managed_list.dart';
import '../ui/selection.dart';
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
import 'records_kit.dart' show pickAction, pickFrom;
import '../proto/actions.pb.dart';
import '../ui/nav.dart' show NavShows;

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
        final deptsBy = <String, List<String>>{};
        for (final r in db.select('SELECT staff, department FROM assignments')) {
          (deptsBy[hexOf(r['staff'])] ??= []).add(hexOf(r['department']));
        }
        // roles held by the person, or by a department they are in
        final rolesBy = <String, Set<String>>{};
        final nowMs = DateTime.now().millisecondsSinceEpoch;
        for (final r in db.select('SELECT re.role, re.kind, re.holder FROM relations re JOIN roles ro ON ro.id = re.role WHERE ro.enabled = 1 AND (re.expires IS NULL OR re.expires > ?)', [nowMs])) {
          final role = hexOf(r['role']), holder = hexOf(r['holder']);
          if (r['kind'] == 0) {
            (rolesBy[holder] ??= {}).add(role);
          } else {
            for (final e in deptsBy.entries) {
              if (e.value.contains(holder)) (rolesBy[e.key] ??= {}).add(role);
            }
          }
        }
        List<String> dp(String id) => deptsBy[id] ?? const [];
        List<String> rl(String id) => [...?rolesBy[id]];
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
            ].map((p) => p.teacher ? p.withMeta(byId[p.id]!.teaches.isEmpty ? 'No classes yet' : byId[p.id]!.teaches, byId[p.id]!.license) : p).map((p) => p.withExtra(photos0[p.id], specs0[p.id] ?? const [], depts: dp(p.id), roleIds: rl(p.id))).toList(),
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
              _Person(hexOf(r['id']), r['name'] as String, (r['title'] as String?) ?? '', (r['status'] as int?) ?? 0, r['teaches'] == 1, '', false, phone: (r['phone'] as String?) ?? '').withExtra(photos0[hexOf(r['id'])], specs0[hexOf(r['id'])] ?? const [], depts: dp(hexOf(r['id'])), roleIds: rl(hexOf(r['id']))),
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
        final depts = [for (final r in s.db.select('SELECT id, name FROM departments ORDER BY name')) (hexOf(r['id']), r['name'] as String)];
        final roleChoices = [for (final r in s.db.select('SELECT id, name FROM roles WHERE enabled = 1 ORDER BY name')) (hexOf(r['id']), r['name'] as String)];
        final specs = teachers
            ? [
                FilterSpec('specialty', 'Specialty', [for (final n in subjectNames(s.db)) (n, n)]),
                FilterSpec('status', 'Status', [for (final e in staffStatus.entries) ('${e.key}', e.value)]),
                const FilterSpec('classes', 'Classes', [('none', 'Teach no class yet')]),
              ]
            : [
                if (depts.isNotEmpty) FilterSpec('dept', 'Department', depts),
                if (roleChoices.isNotEmpty) FilterSpec('role', 'Role', roleChoices),
                FilterSpec('status', 'Status', [for (final e in staffStatus.entries) ('${e.key}', e.value)]),
              ];
        List<_Person> rowsFor(FilterState f) => [
          for (final p in all)
            if (match(p) &&
                (f['status'] == null || '${p.status}' == f['status']) &&
                (f['dept'] == null || p.depts.contains(f['dept'])) &&
                (f['role'] == null || p.roleIds.contains(f['role'])) &&
                (f['specialty'] == null || p.specialties.contains(f['specialty'])) &&
                (f['classes'] != 'none' || p.teaches.isEmpty || p.teaches == 'No classes yet'))
              p,
        ];
        Widget? emptyPage() => all.isNotEmpty
            ? null
            : teachers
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
        final actions = keep ? _staffBulk(context, s, teachers: teachers) : <BulkAction<_Person>>[];
        return SectionPage(
          fab: add == null ? null : areaFab(context, addLabel, add, make: make),
          children: [
            // no title (the menu and the tabs say where one is): the tabs, the invites waiting, the filter and the add button share one row
            ListPage(
              tabs: NavShows.has(context, 'people.staff')
                  ? null
                  : ConstrainedBox(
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
              tools: [?invitesButton],
              add: add == null ? null : AddAction(addLabel!, add, make: make, icon: LucideIcons.userPlus),
              child: TabBody(
                id: _sub,
                child: ManagedList<_Person>(
                  key: ValueKey('staff-$_sub'),
                  id: 'staff-$_sub',
                  what: teachers ? 'teachers' : 'staff',
                  specs: specs,
                  actions: actions,
                  search: Align(alignment: Alignment.centerLeft, child: SizedBox(width: wide ? 420 : double.infinity, child: search)),
                  rowsFor: rowsFor,
                  keyOf: (p) => p.id,
                  empty: emptyPage(),
                  builder: (context, rows, sel) => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Group(
                        title: teachers ? plural(rows.length, 'teacher') : '${plural(rows.length, 'member')} of staff',
                        top: 18,
                        empty: 'Nobody matches.',
                        children: [
                          for (final p in rows.take(_shown))
                            SelectableItem(
                              id: p.id,
                              item: personItem(
                                kind: PersonKind.user,
                                id: p.id,
                                name: p.name,
                                photo: p.photo,
                                waiting: p.waiting,
                                tag: p.status == 0 ? null : staffStatus[p.status],
                                tagTint: Tint.amber,
                                meta: keep
                                    ? (teachers ? [if (p.specialties.isEmpty) 'No specialties set' else specialtyWords(p.specialties), if (p.license != null) p.license!].join(' · ') : (p.title.isEmpty ? p.roles : '${p.title} · ${p.roles}'))
                                    : [
                                        p.title.isNotEmpty ? p.title : (p.teacher ? 'Teacher' : 'Staff'),
                                        if (p.teacher && p.specialties.isNotEmpty) specialtyWords(p.specialties),
                                        if (p.status == 1) 'on leave',
                                        if (contact && p.phone.isNotEmpty) p.phone,
                                      ].join(' · '),
                                onTap: keep || canView ? () => open(p) : null,
                              ),
                            ),
                          if (rows.length > _shown) ShowMore(shown: _shown, onPressed: () => setState(() => _shown += pageSize)),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// What can be done to several staff at once: the same actions a person's page has, for those this person may do them to.
List<BulkAction<_Person>> _staffBulk(BuildContext context, SchoolCtx s, {required bool teachers}) {
  final a = s.access;
  return [
    if (a.anywhere('staff', 'status'))
      BulkAction<_Person>(
        icon: Icons.event_busy_outlined,
        label: 'Status',
        done: 'changed',
        batch: (rows) async {
          final to = await pickAction(context, title: 'These people are', actions: [for (final e in staffStatus.entries) ('${e.key}', e.value)]);
          if (to == null) return 'cancelled';
          final t = int.parse(to);
          final change = [for (final p in rows) if (p.status != t) p];
          if (change.isEmpty) return 'already ${staffStatus[t]!.toLowerCase()}';
          // someone who left loses what staff may do here
          if (t == 2) {
            if (!context.mounted) return bulkCancelled;
            final ok = await confirm(
              context,
              title: 'Mark ${plural(change.length, 'person', 'people')} as left?',
              body: '${change.map((p) => p.name).take(4).join(', ')}${change.length > 4 ? ' and ${change.length - 4} more' : ''}.\nTheir work here stays.',
              yes: 'Mark as left',
              danger: true,
            );
            if (!ok) return bulkCancelled;
          }
          for (final p in change) {
            s.sync.act(
              'staff',
              'status',
              StaffStatus(user: bytesOf(p.id), status: Int64(t)),
              what: 'Mark ${p.name} as ${staffStatus[t]!.toLowerCase()}',
              local: (l) => l.put('staff', {'user': bytesOf(p.id), 'status': t, 'updated': DateTime.now().millisecondsSinceEpoch}),
            );
          }
          return change.length == rows.length ? null : {'already ${staffStatus[t]!.toLowerCase()}': rows.length - change.length};
        },
      ),
    if (teachers && a.anywhere('staff', 'title'))
      BulkAction<_Person>(
        icon: LucideIcons.bookPlus,
        label: 'Add a specialty',
        done: 'changed',
        batch: (rows) async {
          final names = subjectNames(s.db);
          if (names.isEmpty) return 'the school has no subjects yet';
          final pick = await pickFrom(context, title: 'Add a subject they are trained for', items: [for (final n in names) (n, n, null)]);
          if (pick == null) return 'cancelled';
          var n = 0;
          for (final p in rows) {
            if (p.specialties.contains(pick)) continue;
            saveSpecialties(s.sync, p.id, p.name, [...p.specialties, pick]);
            n++;
          }
          return n == rows.length ? null : {'already trained for it': rows.length - n};
        },
      ),
    if (a.anywhere('memberships', 'revoke'))
      BulkAction<_Person>(
        icon: Icons.person_remove_outlined,
        label: 'Remove',
        danger: true,
        done: 'removed',
        reason: (p) => p.id == s.me ? 'that is you' : (s.db.count('SELECT count(*) FROM memberships WHERE user = ? AND owner = 1', [bytesOf(p.id)]) > 0 ? 'owners are not removed here' : null),
        ask: BulkAsk(title: 'Remove from ${s.name}?', yes: 'Remove', names: (p) => p.name),
        run: (p) async {
          s.sync.act(
            'memberships',
            'revoke',
            MembershipsRevoke(user: bytesOf(p.id)),
            what: 'Remove ${p.name} from the school',
            local: (l) => l.put('memberships', {'user': bytesOf(p.id), 'status': 3, 'updated': DateTime.now().millisecondsSinceEpoch}),
          );
          return null;
        },
      ),
  ];
}

class _Person {
  const _Person(this.id, this.name, this.title, this.status, this.teacher, this.roles, this.waiting, {this.phone = '', this.teaches = '', this.license, this.photo, this.specialties = const [], this.depts = const [], this.roleIds = const []});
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

  /// The departments they belong to, and the roles they hold (ids): what the filters look at.
  final List<String> depts;
  final List<String> roleIds;
  _Person withMeta(String teaches, String? license) => _Person(id, name, title, status, teacher, roles, waiting, phone: phone, teaches: teaches, license: license, photo: photo, specialties: specialties, depts: depts, roleIds: roleIds);
  _Person withExtra(int? photo, List<String> specialties, {List<String> depts = const [], List<String> roleIds = const []}) =>
      _Person(id, name, title, status, teacher, roles, waiting, phone: phone, teaches: teaches, license: license, photo: photo, specialties: specialties, depts: depts, roleIds: roleIds);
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
  const _Kid(this.id, this.name, this.klass, [this.stream]);
  final String id;
  final String name;
  final String klass;
  final String? stream;
}

class _Guardian {
  _Guardian(this.id, this.name, this.phone, this.inApp, [this.invited = false]);
  final String id;
  final String name;
  final String phone;
  final bool inApp;

  /// Invited to the app and has not accepted yet.
  final bool invited;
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
          'SELECT u.id, u.name, u.phone, EXISTS (SELECT 1 FROM memberships m WHERE m.user = u.id AND m.status = 1) AS inapp, EXISTS (SELECT 1 FROM memberships m WHERE m.user = u.id AND m.status = 0) AS invited FROM users u WHERE u.id IN (SELECT user FROM guardians) ORDER BY u.name',
        )) {
          by[hexOf(r['id'])] = _Guardian(hexOf(r['id']), (r['name'] as String?) ?? '', (r['phone'] as String?) ?? '', r['inapp'] == 1, r['invited'] == 1);
        }
        for (final r in db.select(
          'SELECT g.user, st.id, st.name, (SELECT pl.stream FROM placements pl WHERE pl.student = st.id AND pl."left" IS NULL LIMIT 1) AS stream FROM guardians g JOIN students st ON st.id = g.student ORDER BY st.name',
        )) {
          by[hexOf(r['user'])]?.kids.add(_Kid(hexOf(r['id']), (r['name'] as String?) ?? '', r['stream'] == null ? '' : streamLabel(db, r['stream']), r['stream'] == null ? null : hexOf(r['stream'])));
        }
        return by.values.toList();
      },
      builder: (context, all) {
        final wide = isWide(context);
        final q = _q.trim().toLowerCase();
        bool match(_Guardian g) => q.isEmpty || g.name.toLowerCase().contains(q) || g.kids.any((k) => k.name.toLowerCase().contains(q));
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
        final classes = <String, String>{
          for (final g in all)
            for (final k in g.kids)
              if (k.stream != null) k.stream!: k.klass,
        };
        final byClass = classes.entries.toList()..sort((a, b) => a.value.compareTo(b.value));
        final specs = [
          FilterSpec('app', 'In the app', const [('yes', 'In the app'), ('invited', 'Invited, not yet in'), ('no', 'Not in the app')]),
          if (byClass.isNotEmpty) FilterSpec('class', 'Child\'s class', [for (final e in byClass) (e.key, e.value)]),
        ];
        List<_Guardian> rowsFor(FilterState f) => [
          for (final g in all)
            if (match(g) &&
                (f['app'] == null || (f['app'] == 'yes' ? g.inApp : (f['app'] == 'invited' ? (g.invited && !g.inApp) : !g.inApp))) &&
                (f['class'] == null || g.kids.any((k) => k.stream == f['class'])))
              g,
        ];
        return SectionPage(
          children: [
            ListPage(
              child: all.isEmpty
                  ? const EmptyPage(icon: LucideIcons.heartHandshake, title: 'No guardians yet', body: 'Guardians show here once they are linked to a student.')
                  : ManagedList<_Guardian>(
                      id: 'guardians',
                      what: 'guardians',
                      specs: specs,
                      search: Align(alignment: Alignment.centerLeft, child: SizedBox(width: wide ? 420 : double.infinity, child: search)),
                      rowsFor: rowsFor,
                      keyOf: (g) => g.id,
                      actions: [
                        if (s.access.anywhere('memberships', 'resend'))
                          BulkAction<_Guardian>(
                            icon: LucideIcons.send,
                            label: 'Resend the invite',
                            reason: (g) => g.inApp ? 'already in the app' : (g.invited ? null : 'no invite is waiting'),
                            ask: BulkAsk(title: 'Resend the invites?', yes: 'Resend', names: (g) => g.name),
                            done: 'sent again',
                            run: (g) async {
                              s.sync.act(
                                'memberships',
                                'resend',
                                MembershipsResend(user: bytesOf(g.id)),
                                what: 'Resend the invite to ${g.name}',
                                local: (l) => l.put('memberships', {'user': bytesOf(g.id), 'updated': DateTime.now().millisecondsSinceEpoch}),
                              );
                              return null;
                            },
                          ),
                      ],
                      builder: (context, rows, sel) => Group(
                        title: '${plural(rows.length, 'guardian')}${rows.length == all.length && all.any((g) => g.inApp) ? ' · ${all.where((g) => g.inApp).length} in the app' : ''}',
                        top: 18,
                        empty: 'Nobody matches.',
                        children: [
                          for (final g in rows.take(_shown))
                            SelectableItem(
                              id: g.id,
                              item: personItem(
                                kind: PersonKind.user,
                                id: g.id,
                                name: g.name,
                                tag: g.inApp ? 'In the app' : null,
                                tagTint: Tint.teal,
                                meta: [kids(g), if (contact && g.phone.isNotEmpty) phoneShort(g.phone)].join(' · '),
                                onTap: canOpen && g.kids.isNotEmpty ? () => open(g) : null,
                              ),
                            ),
                          if (rows.length > _shown) ShowMore(shown: _shown, onPressed: () => setState(() => _shown += pageSize)),
                        ],
                      ),
                    ),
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
        final add = canDept && rows.isNotEmpty;
        return SectionPage(
          fab: add ? areaFab(context, 'Create a department', () => createDepartment(context), make: const Make('departments')) : null,
          children: [
            ListPage(
              add: add ? AddAction('Create a department', () => createDepartment(context), make: const Make('departments'), icon: departmentAddIcon) : null,
              child: DepartmentsTab(rows: rows),
            ),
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
