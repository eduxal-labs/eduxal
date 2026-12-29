// School: for everyone. Notices (reading one marks it read, so the school can see who has read
// it), published timetables, and the lists of students and staff for those allowed to see them.

import 'dart:convert';

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/ids.dart';
import '../data/people.dart';
import '../proto/actions.pb.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'finance_settings.dart' show FinanceSettingsTab, canSetFinanceSettings;
import 'office_b_common.dart';
import 'office_departments.dart' show departmentIcon;
import 'office_people.dart' show PeopleArea, notGuardian;
import '../testing/generated_page.dart';
import 'office_b_notices.dart' show saveNoticeFile;
import '../data/access.dart' show Access;
import '../data/db.dart' show Db;
import '../ui/shell.dart' show destsFor;
import 'audit_page.dart' show AuditPage;
import 'office_terms.dart' show TermsArea;
import 'records_settings.dart' show BoardingSwitch;
import '../idcard/idcard_settings.dart' show IdCardSettingsPage, mayChangeIdCard;
import 'school_directory.dart';
import 'school_timetable.dart';

/// One tab of School: its key, one-word name and icon.
class _Tab {
  const _Tab(this.key, this.label, this.icon);
  final String key;
  final String label;
  final IconData icon;
}

const _notices = _Tab('notices', 'Notices', Icons.campaign_outlined);
const _people = _Tab('people', 'People', Icons.badge_outlined);
const _timetable = _Tab('timetable', 'Timetable', Icons.event_outlined);
const _settings = _Tab('settings', 'Settings', LucideIcons.settings);
const _history = _Tab('history', 'History', Icons.history);

/// The tab chosen last, kept while the app is open.
String _lastTab = 'notices';

/// What is shown in the School tabs for this person, in order: Notices for everyone; People (the directories, staff and
/// roles); Timetable (the published ones, or all of them for those who keep them); Settings (the school's on/off
/// settings); History (changes). Fewer than two and the page has no bar of its own.
List<_Tab> schoolTabsFor(Access a, {bool published = false}) {
  final keys = {for (final d in destsFor(a)) d.key};
  return [
    _notices,
    if (a.anywhere('students', 'list') || a.anywhere('staff', 'list') || keys.contains('people') || keys.contains('roles')) _people,
    if (keys.contains('terms') || published) _timetable,
    if (a.anywhere('keeping', 'boarding') || a.anywhere('idcard', 'set') || canSetFinanceSettings(a) || (a.owner && a.test)) _settings,
    if (keys.contains('history')) _history,
  ];
}

/// The keys of the tabs School would show this person, for tests and links.
List<String> schoolTabKeys(Access a, {bool published = false}) => [for (final t in schoolTabsFor(a, published: published)) t.key];

class SchoolTab extends StatefulWidget {
  const SchoolTab({super.key, this.tab});

  /// Open on this tab (otherwise the one chosen last).
  final String? tab;

  @override
  State<SchoolTab> createState() => _SchoolTabState();
}

class _SchoolTabState extends State<SchoolTab> {
  late String _tab = widget.tab ?? _lastTab;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<bool>(
      tables: const {'timetables', 'slots', 'allocations'},
      query: (db, s) => _published(db).isNotEmpty,
      builder: (context, published) {
        final tabs = schoolTabsFor(s.access, published: published);
        final now = tabs.firstWhere((t) => t.key == _tab, orElse: () => tabs.first);
        void pick(String k) => setState(() => _lastTab = _tab = k);
        final body = KeyedSubtree(key: ValueKey(now.key), child: _content(context, now.key));
        if (isWide(context)) {
          if (tabs.length < 2) return body;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(32, 22, 32, 0),
                child: Align(alignment: Alignment.centerLeft, child: Segments<String>(items: [for (final t in tabs) (t.key, t.label)], value: now.key, expand: false, onChanged: pick)),
              ),
              Expanded(child: body),
            ],
          );
        }
        return Scaffold(
          backgroundColor: Colors.transparent,
          body: body,
          bottomNavigationBar: tabs.length < 2 ? null : CurveBar(items: [for (final t in tabs) (t.icon, t.label)], selected: tabs.indexOf(now), onSelected: (i) => pick(tabs[i].key)),
        );
      },
    );
  }

  Widget _content(BuildContext context, String key) {
    final s = School.of(context);
    final wide = isWide(context);
    return switch (key) {
      'people' => const _PeopleTab(),
      'timetable' => destsFor(s.access).any((d) => d.key == 'terms') ? const TermsArea() : const _TimetablesTab(),
      'settings' => SectionPage(
        children: [
          const Heading('Settings'),
          BoardingSwitch(top: wide ? 18 : 12),
          if (canSetFinanceSettings(s.access)) const FinanceSettingsTab(),
          if (mayChangeIdCard(s))
            Group(
              title: 'Student ID',
              top: 22,
              children: [Item(icon: LucideIcons.idCard, title: 'Student ID card', meta: 'The design and colours of the card', chevron: true, onTap: () => go(context, const IdCardSettingsPage()))],
            ),
          // Test schools, owners only: what Generate made, with Undo and Clear all
          if (s.access.owner && s.access.test)
            Group(
              title: 'Test school',
              top: 22,
              children: [Item(icon: LucideIcons.wandSparkles, title: 'Generated', meta: 'What was made, with Undo', chevron: true, onTap: () => go(context, const GeneratedPage()))],
            ),
        ],
      ),
      'history' => const AuditPage(),
      _ => SectionPage(children: [const Heading('Notices'), const NoticesGroup(top: 18, all: true)]),
    };
  }
}

/// Timetables that are published and have lessons this person may see: a timetable with no lessons here would open empty.
List<Map<String, Object?>> _published(Db db) => [
  for (final t in db.select('''SELECT t.id, t.name, t.updated, tm.name AS term,
                    (SELECT count(DISTINCT a.stream) FROM slots sl JOIN allocations a ON a.id = sl.allocation WHERE sl.timetable = t.id) AS classes
             FROM timetables t LEFT JOIN terms tm ON tm.id = t.term WHERE t.status = 1 ORDER BY tm.starts DESC'''))
    if (((t['classes'] as int?) ?? 0) > 0) t,
];

/// Published timetables, for everyone who is not allowed to keep them.
class _TimetablesTab extends StatelessWidget {
  const _TimetablesTab();
  @override
  Widget build(BuildContext context) => SchoolWatch<List<Map<String, Object?>>>(
    tables: const {'timetables', 'slots', 'streams', 'allocations'},
    query: (db, s) => _published(db),
    builder: (context, tts) => SectionPage(
      children: [
        const Heading('Timetable'),
        Group(
          title: 'Published',
          count: tts.length,
          top: 18,
          empty: 'No timetable has been published yet.',
          children: [
            for (final t in tts)
              Item(
                icon: Icons.calendar_view_week_outlined,
                tint: Tint.teal,
                title: (t['name'] as String?) ?? 'Timetable',
                meta: 'Published · ${plural((t['classes'] as int?) ?? 0, 'class', 'classes')}',
                action: 'View',
                onTap: () => go(context, TimetablePage(id: hexOf(t['id']))),
              ),
          ],
        ),
      ],
    ),
  );
}

/// People: every section on one page, each opening straight on its list. Who may keep the staff gets the lists that add and change
/// them; anyone else gets the directory.
class _PeopleTab extends StatelessWidget {
  const _PeopleTab();
  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final students = s.access.anywhere('students', 'list');
    final staff = s.access.anywhere('staff', 'list');
    final keys = {for (final d in destsFor(s.access)) d.key};
    final keep = keys.contains('people');
    return SchoolWatch<(int, int, int, int, int, int)>(
      tables: const {'students', 'staff', 'streams', 'teachers', 'departments', 'memberships', 'guardians'},
      query: (db, s) => (
        db.count('SELECT count(*) FROM students WHERE status = 0'),
        db.count('SELECT count(*) FROM streams WHERE closed IS NULL'),
        db.count('SELECT count(*) FROM staff WHERE status != 2') + db.count(ownersWithoutStaffCount),
        db.count('SELECT count(*) FROM teachers'),
        db.count('SELECT count(*) FROM departments'),
        db.count('SELECT count(*) FROM memberships m WHERE m.status = 0 AND $notGuardian'),
      ),
      builder: (context, v) {
        final (nStudents, nClasses, nStaff, nTeachers, nDepartments, nInvites) = v;
        void open(String tab) => go(context, PeopleArea(tab: tab, only: true));
        return SectionPage(
          children: [
            const Heading('People'),
            if (students || staff || keep)
              Group(
                title: 'Directory',
                top: 18,
                children: [
                  if (students)
                    Item(
                      icon: Icons.groups_outlined,
                      title: 'Students',
                      meta: '${plural(nStudents, 'student')} · ${plural(nClasses, 'class', 'classes')}',
                      onTap: () => go(context, const DirectoryPage(staff: false)),
                    ),
                  if (staff || keep)
                    Item(icon: Icons.badge_outlined, title: 'Staff', meta: '$nStaff people', onTap: () => keep ? open('staff') : go(context, const DirectoryPage(staff: true))),
                  if (keep) ...[
                    Item(icon: LucideIcons.graduationCap, title: 'Teachers', meta: plural(nTeachers, 'teacher'), onTap: () => open('teachers')),
                    if (nDepartments > 0 || s.access.anywhere('departments', 'create'))
                      Item(icon: departmentIcon, title: 'Departments', meta: plural(nDepartments, 'department'), onTap: () => open('departments')),
                    if (nInvites > 0) Item(icon: Icons.person_add_alt, tint: Tint.amber, title: 'Invites', meta: '$nInvites waiting', onTap: () => open('invites')),
                  ],
                ],
              ),
            if (keys.contains('roles'))
              Group(
                title: 'Access',
                top: 22,
                children: [
                  Item(icon: Icons.key_outlined, title: 'Roles and access', meta: 'Who may do what', chevron: true, onTap: () => s.openSection('roles')),
                ],
              ),
          ],
        );
      },
    );
  }
}

/// The notices this user can see now: published, not ended, pinned first.
const _noticesSql = '''SELECT n.id, n.title, n.pinned, n.published, n.body, u.name AS author,
    EXISTS (SELECT 1 FROM reads r WHERE r.notice = n.id AND r.user = ?) AS seen
  FROM notices n LEFT JOIN users u ON u.id = n.staff
  WHERE n.published IS NOT NULL AND (n.expires IS NULL OR n.expires > ?)
  ORDER BY n.pinned DESC, n.published DESC''';

/// Read a notice (marks it read).
void openNotice(BuildContext context, String notice) {
  final s = School.of(context);
  final n = s.db.first(
    '''SELECT n.*, u.name AS author, st.title AS job, (SELECT read FROM reads r WHERE r.notice = n.id AND r.user = ?) AS seen
       FROM notices n LEFT JOIN users u ON u.id = n.staff LEFT JOIN staff st ON st.user = n.staff WHERE n.id = ?''',
    [s.meBytes, bytesOf(notice)],
  );
  if (n == null) return;
  final seen = n['seen'] as int?;
  if (seen == null && n['published'] != null) {
    final now = DateTime.now().millisecondsSinceEpoch;
    s.sync.act(
      'reads',
      'mark',
      ReadsMark(notice: n['id'] as List<int>),
      what: 'Read "${n['title']}"',
      local: (l) => l.put('reads', {'notice': n['id'], 'user': s.meBytes, 'read': now}),
    );
  }
  final files = <String>[];
  try {
    final f = n['files'] as String?;
    if (f != null && f.isNotEmpty) files.addAll([for (final x in jsonDecode(f) as List) '$x'.split('/').last]);
  } catch (_) {}
  final from = [(n['job'] as String?)?.isNotEmpty == true ? '${n['author']}, ${n['job']}' : (n['author'] as String?) ?? 'The school', when(n['published'] as int?)].join(' · ');
  sheet<void>(
    context,
    title: (n['title'] as String?) ?? 'Notice',
    builder: (c) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Line('From', from),
        if (n['expires'] != null) Line('Until', longDate(n['expires'] as int)),
        Line('Message', (n['body'] as String?) ?? ''),
        for (final (i, f) in files.indexed)
          Item(
            icon: Icons.attach_file,
            tint: Tint.muted,
            title: 'Attachment ${i + 1}',
            meta: 'Save it on this device',
            action: 'Save',
            onAction: () => saveNoticeFile(s, n['id'], f, (n['title'] as String?) ?? 'Notice', i + 1),
          ),
        const SizedBox(height: 10),
        Note(
          seen == null ? 'Marked as read. The school can see who has read each notice.' : 'You read this ${when(seen)}. The school can see who has read each notice.',
          tint: Tint.muted,
        ),
        const SizedBox(height: 8),
      ],
    ),
  );
}

/// Latest notices (rail on Today, School tab).
class NoticesGroup extends StatelessWidget {
  const NoticesGroup({super.key, this.top = 22, this.limit, this.all = false});
  final double top;
  final int? limit;

  /// Shows an empty state instead of hiding when there are none (School tab).
  final bool all;

  @override
  Widget build(BuildContext context) => SchoolWatch<List<Map<String, Object?>>>(
    tables: const {'notices', 'reads', 'users'},
    query: (db, s) {
      final rows = db.select(_noticesSql, [s.meBytes, DateTime.now().millisecondsSinceEpoch]);
      return limit == null ? rows : rows.take(limit!).toList();
    },
    builder: (context, rows) => Group(
      title: 'Notices',
      count: limit == null ? rows.length : null,
      top: top,
      empty: all ? 'No notices right now.' : null,
      children: [
        for (final n in rows)
          Item(
            icon: Icons.campaign_outlined,
            tint: n['seen'] == 1 ? Tint.muted : Tint.ink,
            title: (n['title'] as String?) ?? 'Notice',
            tag: n['pinned'] == 1
                ? 'Pinned'
                : n['seen'] == 1
                ? null
                : 'New',
            tagTint: n['pinned'] == 1 ? Tint.teal : Tint.amber,
            meta: 'From ${(n['author'] as String?) ?? 'the school'} · ${ago(n['published'] as int?)}',
            action: n['seen'] == 1 ? null : 'Read',
            onTap: () => openNotice(context, hexOf(n['id'])),
          ),
      ],
    ),
  );
}

/// START screens for this section: notice (read the latest), timetables, directory (students), staffdir.
void dev(BuildContext c0, SchoolCtx s, String key) {
  final c = devCtx(c0);
  switch (key) {
    case 'notice':
      final n = s.db.first('SELECT id FROM notices WHERE published IS NOT NULL ORDER BY pinned DESC, published DESC LIMIT 1');
      if (n != null) openNotice(c, hexOf(n['id']));
    case 'timetables':
      final t = s.db.first('SELECT id FROM timetables WHERE status = 1 LIMIT 1');
      if (t != null) go(c, TimetablePage(id: hexOf(t['id'])));
    case 'directory':
      go(c, const DirectoryPage(staff: false));
    case 'staffdir':
      go(c, const DirectoryPage(staff: true));
  }
}
