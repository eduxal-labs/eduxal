// Notices for everyone (reading one marks it read, so the school can see who has read it): the list, opening one, and the
// START screens of the old School section. The menus are in notices_tab.dart, places.dart and admin_tab.dart.

import 'dart:convert';

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/kit.dart';
import '../ui/lists.dart';
import '../ui/scope.dart';
import 'office_b_common.dart';
import 'office_b_notices.dart' show saveNoticeFile;
import 'school_directory.dart';
import 'school_timetable.dart';

/// The notices this user can see now: published, not ended, pinned first.
const _noticesSql = '''SELECT n.id, n.title, n.pinned, n.published, n.body, u.name AS author,
    EXISTS (SELECT 1 FROM reads r WHERE r.notice = n.id AND r.user = ?) AS seen
  FROM notices n LEFT JOIN users u ON u.id = n.staff
  WHERE n.published IS NOT NULL AND (n.expires IS NULL OR n.expires > ?)
  ORDER BY n.pinned DESC, n.published DESC''';

/// reads.mark with its local change.
void markRead(SchoolCtx s, Map<String, Object?> n) => s.sync.act(
  'reads',
  'mark',
  ReadsMark(notice: n['id'] as List<int>),
  what: 'Read "${n['title']}"',
  local: (l) => l.put('reads', {'notice': n['id'], 'user': s.meBytes, 'read': DateTime.now().millisecondsSinceEpoch}),
);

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
  if (seen == null && n['published'] != null) markRead(s, n);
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
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<List<Map<String, Object?>>>(
      tables: const {'notices', 'reads', 'users'},
      query: (db, s) {
        final rows = db.select(_noticesSql, [s.meBytes, DateTime.now().millisecondsSinceEpoch]);
        return limit == null ? rows : rows.take(limit!).toList();
      },
      builder: (context, rows) {
        Item item(Map<String, Object?> n) => Item(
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
        );
        // the short list on a home or school page stays a plain list; the Inbox has filters and "mark as read"
        if (limit != null) {
          return Group(title: 'Notices', top: top, empty: all ? 'No notices right now.' : null, children: [for (final n in rows) item(n)]);
        }
        return ManagedList<Map<String, Object?>>(
          id: 'inbox',
          what: 'notices',
          specs: const [FilterSpec('state', 'State', [('new', 'New'), ('read', 'Read')]), FilterSpec('pinned', 'Pinned', [('yes', 'Pinned')])],
          rowsFor: (f) => [
            for (final n in rows)
              if ((f['state'] == null || (f['state'] == 'new') == (n['seen'] != 1)) && (f['pinned'] != 'yes' || n['pinned'] == 1)) n,
          ],
          keyOf: (n) => hexOf(n['id']),
          actions: [
            if (s.access.anywhere('reads', 'mark'))
              BulkAction<Map<String, Object?>>(
                icon: LucideIcons.checkCheck,
                label: 'Mark as read',
                done: 'marked read',
                reason: (n) => n['seen'] == 1 ? 'already read' : null,
                run: (n) async {
                  markRead(s, n);
                  return null;
                },
              ),
          ],
          builder: (context, shown, sel) => Group(
            title: 'Notices',
            count: shown.length,
            top: top,
            empty: all ? 'No notices right now.' : null,
            children: [for (final n in shown) SelectableItem(id: hexOf(n['id']), item: item(n))],
          ),
        );
      },
    );
  }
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
