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
import 'office_b_common.dart';
import '../testing/generated_page.dart';
import 'office_b_notices.dart' show saveNoticeFile;
import 'records_settings.dart' show BoardingSwitch;
import 'school_directory.dart';
import 'school_timetable.dart';

class SchoolTab extends StatelessWidget {
  const SchoolTab({super.key});

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final wide = isWide(context);
    final students = s.access.anywhere('students', 'list');
    final staff = s.access.anywhere('staff', 'list');
    return SchoolWatch<(List<Map<String, Object?>>, int, int, int)>(
      tables: const {'timetables', 'slots', 'students', 'staff', 'streams'},
      query: (db, s) => (
        db.select('''SELECT t.id, t.name, t.updated, tm.name AS term,
                    (SELECT count(DISTINCT a.stream) FROM slots sl JOIN allocations a ON a.id = sl.allocation WHERE sl.timetable = t.id) AS classes
             FROM timetables t LEFT JOIN terms tm ON tm.id = t.term WHERE t.status = 1 ORDER BY tm.starts DESC'''),
        db.count('SELECT count(*) FROM students WHERE status = 0'),
        db.count('SELECT count(*) FROM streams WHERE closed IS NULL'),
        db.count('SELECT count(*) FROM staff WHERE status != 2') + db.count(ownersWithoutStaffCount),
      ),
      builder: (context, v) {
        final (all, nStudents, nClasses, nStaff) = v;
        // Published timetables reach every member, but their lessons only reach those who may see
        // classes: a timetable with no lessons here would open empty, so it is left out.
        final tts = [for (final t in all) if (((t['classes'] as int?) ?? 0) > 0) t];
        final timetables = all.isEmpty || tts.isNotEmpty;
        final side = <Widget>[
          if (timetables) Group(
            title: 'Timetables',
            count: tts.length,
            top: wide ? 0 : 22,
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
          if (students || staff)
            Group(
              title: 'People',
              top: wide && !timetables ? 0 : 22,
              children: [
                if (students)
                  Item(
                    icon: Icons.groups_outlined,
                    title: 'Students',
                    meta: '${plural(nStudents, 'student')} · ${plural(nClasses, 'class', 'classes')}',
                    onTap: () => go(context, const DirectoryPage(staff: false)),
                  ),
                if (staff) Item(icon: Icons.badge_outlined, title: 'Staff', meta: '$nStaff people', onTap: () => go(context, const DirectoryPage(staff: true))),
              ],
            ),
          BoardingSwitch(top: wide && !timetables && !(students || staff) ? 0 : 22),
          // Test schools, owners only: what Generate made, with Undo and Clear all
          if (s.access.owner && s.access.test)
            Group(
              title: 'Test school',
              top: 22,
              children: [Item(icon: LucideIcons.wandSparkles, title: 'Generated', meta: 'What was made, with Undo', chevron: true, onTap: () => go(context, const GeneratedPage()))],
            ),
        ];
        return SectionPage(
          rail: wide
              ? [
                  Narrow(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: side),
                  ),
                ]
              : const [],
          children: [
            const Heading('School'),
            const NoticesGroup(top: 18, all: true),
            if (!wide) ...side,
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
