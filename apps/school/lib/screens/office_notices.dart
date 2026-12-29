// Office > Notices: published notices with how many have read each (readers and remind on the
// next page), drafts to finish, and writing a new one. Pages are in office_b_notices.dart.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/ids.dart';
import '../ui/kit.dart';
import 'academics.dart' show scopedTerm;
import '../ui/scope.dart';
import 'office.dart';
import 'office_b_common.dart';
import 'office_b_notices.dart';

class NoticesArea extends StatelessWidget {
  const NoticesArea({super.key});

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    // inside a term: drafts and what was published during it
    final scoped = scopedTerm(context);
    return SchoolWatch<List<Map<String, Object?>>>(
      tables: const {'notices', 'targets', 'reads', 'guardians', 'staff'},
      query: (db, s) => [
        for (final n in db.select(
          'SELECT * FROM notices WHERE (? IS NULL OR published IS NULL OR published BETWEEN ? AND ?) ORDER BY published IS NOT NULL, pinned DESC, coalesce(published, updated) DESC',
          [scoped?.starts, scoped?.starts, scoped?.ends],
        ))
          () {
            final ts = targetsOf(db, n['id']);
            final r = recipients(db, ts, (n['audience'] as int?) ?? 0);
            final everyone = {...r.guardians, ...r.staff};
            final read = db.count('SELECT count(*) FROM reads WHERE notice = ? AND user IN (${everyone.isEmpty ? 'NULL' : everyone.map((_) => '?').join(',')})', [
              n['id'],
              ...everyone.map(bytesOf),
            ]);
            return {...n, 'line': audienceLine(db, ts, (n['audience'] as int?) ?? 0), 'total': everyone.length, 'read': read};
          }(),
      ],
      builder: (context, all) {
        final now = DateTime.now().millisecondsSinceEpoch;
        final drafts = all.where((n) => n['published'] == null).toList();
        final live = all.where((n) => n['published'] != null && (n['expires'] == null || (n['expires'] as int) > now)).toList();
        final ended = all.where((n) => n['published'] != null && n['expires'] != null && (n['expires'] as int) <= now).take(5).toList();
        final canWrite = s.access.anywhere('notices', 'draft');
        final draftGroup = Narrow(
          child: Group(
            title: 'Drafts',
            top: isWide(context) ? 0 : 22,
            children: [
              for (final n in drafts)
                Item(
                  icon: Icons.edit_note,
                  tint: Tint.amber,
                  title: (n['title'] as String?) ?? 'Untitled',
                  meta: '${n['line']} · not published',
                  action: 'Edit',
                  onTap: () => go(context, WriteNoticePage(draft: hexOf(n['id']))),
                ),
            ],
          ),
        );
        return AreaPage(
          title: 'Notices',
          action: canWrite ? 'Write' : null,
          onAction: () => go(context, const WriteNoticePage()),
          make: canWrite ? const Make('notices') : null,
          rail: [draftGroup],
          children: [
            Group(
              title: 'Published',
              empty: 'Nothing published yet.',
              children: [
                for (final n in live)
                  Item(
                    icon: Icons.campaign_outlined,
                    title: (n['title'] as String?) ?? '',
                    tag: n['pinned'] == 1 ? 'Pinned' : null,
                    tagTint: Tint.teal,
                    meta: '${n['line']} · ${n['read']} of ${n['total']} have read it · ${ago(n['published'] as int?)}',
                    action: 'Readers',
                    onTap: () => go(context, ReadsPage(notice: hexOf(n['id']))),
                  ),
              ],
            ),
            Group(
              title: 'Ended',
              children: [
                for (final n in ended)
                  Item(
                    icon: Icons.history,
                    tint: Tint.muted,
                    title: (n['title'] as String?) ?? '',
                    meta: '${n['line']} · ended ${longDate(n['expires'] as int?)} · ${n['read']} of ${n['total']} read it',
                    onTap: () => go(context, ReadsPage(notice: hexOf(n['id']))),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }
}

AreaSummary noticesSummary(SchoolCtx s) {
  final now = DateTime.now().millisecondsSinceEpoch;
  final live = s.db.count('SELECT count(*) FROM notices WHERE published IS NOT NULL AND (expires IS NULL OR expires > ?)', [now]);
  final drafts = s.db.count('SELECT count(*) FROM notices WHERE published IS NULL');
  return AreaSummary(['${plural(live, 'notice')} up', if (drafts > 0) plural(drafts, 'draft')].join(' · '), drafts);
}

/// START screens for this area: write (new notice), draft (edit the first draft), reads.
void devNotices(BuildContext c0, SchoolCtx s, String key) {
  final c = devCtx(c0);
  switch (key) {
    case 'write':
      go(c, const WriteNoticePage());
    case 'draft':
      final n = s.db.first('SELECT id FROM notices WHERE published IS NULL LIMIT 1');
      if (n != null) go(c, WriteNoticePage(draft: hexOf(n['id'])));
    case 'reads':
      final n = s.db.first('SELECT id FROM notices WHERE published IS NOT NULL ORDER BY pinned DESC, published DESC LIMIT 1');
      if (n != null) go(c, ReadsPage(notice: hexOf(n['id'])));
  }
}
