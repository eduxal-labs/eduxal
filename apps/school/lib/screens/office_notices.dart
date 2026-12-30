// Notices > Sent: published notices with how many have read each (readers and remind on the
// next page), drafts to finish, and writing a new one. Pages are in office_b_notices.dart.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/ids.dart';
import '../ui/kit.dart';
import '../ui/lists.dart';
import '../ui/scope.dart';
import 'office.dart';
import 'office_b_common.dart';
import 'office_b_notices.dart';
import 'office_a_common.dart' show areaFab;

class NoticesArea extends StatelessWidget {
  const NoticesArea({super.key});

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<List<Map<String, Object?>>>(
      tables: const {'notices', 'targets', 'reads', 'guardians', 'staff'},
      query: (db, s) => [
        for (final n in db.select(
          'SELECT * FROM notices ORDER BY published IS NOT NULL, pinned DESC, coalesce(published, updated) DESC',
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
        String stateOf(Map<String, Object?> n) => n['published'] == null ? 'draft' : ((n['expires'] != null && (n['expires'] as int) <= now) ? 'ended' : 'live');
        final canWrite = s.access.anywhere('notices', 'draft');
        final a = s.access;
        final ended = all.where((n) => stateOf(n) == 'ended').take(5).toList();
        // only five ended notices are listed, as before; the others are found with the "Ended" filter
        final shown = [for (final n in all) if (stateOf(n) != 'ended' || ended.contains(n)) n];
        void write() => go(context, const WriteNoticePage());
        return SectionPage(
          fab: canWrite ? areaFab(context, 'Write', write, make: const Make('notices')) : null,
          children: [
            ListPage(
              add: canWrite ? AddAction('Write', write, make: const Make('notices'), icon: LucideIcons.squarePen) : null,
              child: ManagedList<Map<String, Object?>>(
                id: 'notices-sent',
                what: 'notices',
                specs: const [
                  FilterSpec('state', 'State', [('draft', 'Drafts'), ('live', 'Published'), ('ended', 'Ended')]),
                  FilterSpec('pinned', 'Pinned', [('yes', 'Pinned')]),
                  FilterSpec('unread', 'Reading', [('waiting', 'Some have not read it')]),
                ],
                rowsFor: (f) => [
                  for (final n in f['state'] == 'ended' ? all : shown)
                    if ((f['state'] == null || stateOf(n) == f['state']) &&
                        (f['pinned'] != 'yes' || n['pinned'] == 1) &&
                        (f['unread'] != 'waiting' || (stateOf(n) == 'live' && (n['read'] as int) < (n['total'] as int))))
                      n,
                ],
                keyOf: (n) => hexOf(n['id']),
                actions: [
                  if (a.anywhere('notices', 'pin')) ...[
                    BulkAction<Map<String, Object?>>(
                      icon: LucideIcons.pin,
                      label: 'Pin',
                      done: 'pinned',
                      reason: (n) => stateOf(n) != 'live' ? 'not published' : (n['pinned'] == 1 ? 'already pinned' : null),
                      run: (n) async {
                        pinNow(s, n, true);
                        return null;
                      },
                    ),
                    BulkAction<Map<String, Object?>>(
                      icon: LucideIcons.pinOff,
                      label: 'Unpin',
                      done: 'unpinned',
                      reason: (n) => n['pinned'] == 1 ? null : 'not pinned',
                      run: (n) async {
                        pinNow(s, n, false);
                        return null;
                      },
                    ),
                  ],
                  if (a.anywhere('notices', 'remind'))
                    BulkAction<Map<String, Object?>>(
                      icon: LucideIcons.bellRing,
                      label: 'Remind',
                      done: 'reminded',
                      reason: (n) {
                        if (stateOf(n) != 'live') return 'not published';
                        if ((n['read'] as int) >= (n['total'] as int)) return 'everyone has read it';
                        final last = n['reminded'] as int?;
                        return last != null && now - last < 6 * 3600000 ? 'reminded in the last 6 hours' : null;
                      },
                      ask: BulkAsk(title: 'Remind those who have not read them?', yes: 'Remind', names: (n) => (n['title'] as String?) ?? ''),
                      run: (n) async {
                        remindNow(s, n, (n['total'] as int) - (n['read'] as int));
                        return null;
                      },
                    ),
                  if (a.anywhere('notices', 'withdraw'))
                    BulkAction<Map<String, Object?>>(
                      icon: LucideIcons.archiveX,
                      label: 'Withdraw',
                      danger: true,
                      done: 'withdrawn',
                      reason: (n) => stateOf(n) == 'live' ? null : (stateOf(n) == 'draft' ? 'a draft: delete it instead' : 'already ended'),
                      ask: BulkAsk(title: 'Withdraw these notices?', yes: 'Withdraw', names: (n) => (n['title'] as String?) ?? ''),
                      run: (n) async {
                        withdrawNow(s, n);
                        return null;
                      },
                    ),
                  if (a.anywhere('notices', 'delete'))
                    BulkAction<Map<String, Object?>>(
                      icon: LucideIcons.trash2,
                      label: 'Delete',
                      danger: true,
                      done: 'deleted',
                      reason: (n) => stateOf(n) == 'draft' ? null : 'only a draft can be deleted',
                      ask: BulkAsk(title: 'Delete these drafts?', yes: 'Delete', names: (n) => (n['title'] as String?) ?? 'Untitled'),
                      run: (n) async {
                        deleteDraftNow(s, n['id'] as List<int>, (n['title'] as String?) ?? '');
                        return null;
                      },
                    ),
                ],
                builder: (context, rows, sel) {
                  Widget group(String title, String st, String emptyText, {bool showEmpty = false}) {
                    final mine = [for (final n in rows) if (stateOf(n) == st) n];
                    if (mine.isEmpty && !showEmpty) return const SizedBox.shrink();
                    return Group(
                      title: title,
                      empty: emptyText,
                      children: [
                        for (final n in mine)
                          SelectableItem(
                            id: hexOf(n['id']),
                            item: switch (st) {
                              'draft' => Item(
                                icon: Icons.edit_note,
                                tint: Tint.amber,
                                title: (n['title'] as String?) ?? 'Untitled',
                                meta: '${n['line']} · not published',
                                action: 'Edit',
                                onTap: () => go(context, WriteNoticePage(draft: hexOf(n['id']))),
                              ),
                              'live' => Item(
                                icon: Icons.campaign_outlined,
                                title: (n['title'] as String?) ?? '',
                                tag: n['pinned'] == 1 ? 'Pinned' : null,
                                tagTint: Tint.teal,
                                meta: '${n['line']} · ${n['read']} of ${n['total']} have read it · ${ago(n['published'] as int?)}',
                                action: 'Readers',
                                onTap: () => go(context, ReadsPage(notice: hexOf(n['id']))),
                              ),
                              _ => Item(
                                icon: Icons.history,
                                tint: Tint.muted,
                                title: (n['title'] as String?) ?? '',
                                meta: '${n['line']} · ended ${longDate(n['expires'] as int?)} · ${n['read']} of ${n['total']} read it',
                                onTap: () => go(context, ReadsPage(notice: hexOf(n['id']))),
                              ),
                            },
                          ),
                      ],
                    );
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [group('Drafts', 'draft', ''), group('Published', 'live', 'Nothing published yet.', showEmpty: all.every((n) => stateOf(n) != 'live')), group('Ended', 'ended', '')],
                  );
                },
              ),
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
