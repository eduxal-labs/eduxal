// People > Staff > Invites: the third tab beside Subordinate staff and Teachers. Each row is one person who was invited and has not accepted: who,
// the job they were invited to, when, Send again and Cancel; choosing several works (the bar at the top of the list). The Home reminder about
// invites opens this tab. "Remind me tomorrow" here and on Home puts that reminder to sleep for a day on this device; the tab says until when
// and can wake it. A new invite made meanwhile does not wake it.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/db.dart';
import '../data/ids.dart';
import '../data/snooze.dart';
import '../proto/actions.pb.dart';
import '../ui/filters.dart';
import '../ui/kit.dart';
import '../ui/managed_list.dart';
import '../ui/person_row.dart';
import '../ui/scope.dart';
import '../ui/selection.dart';
import '../ui/snooze_button.dart';
import 'office_a_common.dart';

class InviteRow {
  const InviteRow(this.id, this.name, this.phone, this.title, this.created, this.waiting);
  final String id;
  final String name;
  final String phone;
  final String? title;
  final int created;
  final bool waiting;
}

/// Invites listed here are for staff and members; guardians' invites belong to their student.
const notGuardian = '(m.user IN (SELECT user FROM staff) OR m.user NOT IN (SELECT user FROM guardians))';

/// Every invite to staff or a member that has not been accepted, oldest first (a guardian's invite belongs to their child).
List<InviteRow> invitesOf(Db db) {
  final waiting = {...waitingIds(db, 'staff'), ...waitingIds(db, 'memberships')};
  return [
    for (final r in db.select(
      "SELECT u.id, u.name, u.phone, coalesce(st.title, CASE WHEN m.owner = 1 THEN 'Owner' END) AS title, m.created FROM memberships m JOIN users u ON u.id = m.user "
      'LEFT JOIN staff st ON st.user = m.user WHERE m.status = 0 AND $notGuardian ORDER BY m.created',
    ))
      InviteRow(hexOf(r['id']), r['name'] as String, (r['phone'] as String?) ?? '', r['title'] as String?, (r['created'] as int?) ?? 0, waiting.contains(hexOf(r['id']))),
  ];
}

/// How many invites wait (the number on the tab and in the menu).
int invitesWaiting(Db db) => db.count('SELECT count(*) FROM memberships m WHERE m.status = 0 AND $notGuardian');

const invitesTables = {'users', 'memberships', 'staff', 'guardians', 'changes'};

/// May this person see the invites: those who keep the staff.
bool mayOpenInvites(SchoolCtx s) => s.access.officeAreas.any((x) => x.key == 'people');

/// The Invites tab. [onAdd] opens the form that invites someone (the same button as the other two tabs).
class InvitesTab extends StatelessWidget {
  const InvitesTab({super.key, this.onAdd});
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final canInvite = onAdd != null;
    return SchoolWatch<List<InviteRow>>(
      tables: invitesTables,
      query: (db, s) => invitesOf(db),
      builder: (context, all) {
        final weekAgo = DateTime.now().millisecondsSinceEpoch - 7 * 86400000;
        final titles = {for (final i in all) if ((i.title ?? '').isNotEmpty) i.title!};
        if (all.isEmpty) {
          return EmptyPage(
            icon: Icons.person_add_alt,
            title: 'No invites waiting',
            body: canInvite ? 'Everyone you invited has joined. Add a teacher or a member of staff by their phone number.' : 'Everyone who was invited has joined.',
            addIcon: canInvite ? LucideIcons.userPlus : null,
            addLabel: canInvite ? 'Add someone' : null,
            onAdd: onAdd,
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (s.access.anywhere('memberships', 'resend')) Padding(padding: const EdgeInsets.only(top: 14), child: InvitesReminder(count: all.length)),
            ManagedList<InviteRow>(
              id: 'invites',
              what: 'invites',
              specs: [
                const FilterSpec('sent', 'Sent', [('week', 'In the last 7 days'), ('old', 'More than 7 days ago')]),
                if (titles.length > 1) FilterSpec('title', 'Job', [for (final t in titles.toList()..sort()) (t, t)]),
              ],
              rowsFor: (f) => [
                for (final i in all)
                  if ((f['sent'] == null || (f['sent'] == 'week') == (i.created >= weekAgo)) && (f['title'] == null || i.title == f['title'])) i,
              ],
              keyOf: (i) => i.id,
              actions: [
                if (s.access.anywhere('memberships', 'resend'))
                  BulkAction<InviteRow>(
                    icon: LucideIcons.send,
                    label: 'Send again',
                    done: 'sent again',
                    reason: (i) => i.waiting ? 'still waiting to reach the school' : null,
                    ask: BulkAsk(title: 'Send the invites again?', yes: 'Send again', names: (i) => i.name),
                    run: (i) async {
                      sendInviteAgain(s, i);
                      return null;
                    },
                  ),
                if (s.access.anywhere('memberships', 'cancel'))
                  BulkAction<InviteRow>(
                    icon: Icons.close,
                    label: 'Cancel',
                    danger: true,
                    done: 'cancelled',
                    ask: BulkAsk(title: 'Cancel these invites?', yes: 'Cancel invites', names: (i) => i.name),
                    run: (i) async {
                      withdrawInvite(s, i);
                      return null;
                    },
                  ),
              ],
              builder: (context, rows, sel) => Group(
                title: plural(rows.length, 'invite'),
                top: 14,
                empty: 'No invite matches.',
                children: [for (final i in rows) SelectableItem(id: i.id, item: inviteItem(context, i))],
              ),
            ),
          ],
        );
      },
    );
  }
}

/// The line above the list: the Home reminder is on ("Remind me tomorrow") or asleep until a time ("Wake it now").
class InvitesReminder extends StatelessWidget {
  const InvitesReminder({super.key, required this.count});
  final int count;
  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<int?>(
      tables: const {'changes'},
      query: (db, s) => snoozedUntil(s.id, 'invites'),
      builder: (context, until) {
        final asleep = until != null;
        final fg = asleep ? Tint.muted.fg : Tint.amber.fg;
        final words = Text(asleep ? 'The reminder on Home sleeps until ${wakesWords(until)}.' : '${plural(count, 'invite')} not accepted yet.', style: Ex.text(size: 13.5, weight: FontWeight.w600, color: fg));
        final button = InkWell(
          key: Key(asleep ? 'invites-wake' : 'invites-snooze'),
          borderRadius: BorderRadius.circular(10),
          onTap: () {
            if (asleep) {
              wake(s.id, 'invites');
              s.db.touch(const {'changes'});
              done('The reminder is back on Home.');
            } else {
              snoozeReminder(context, 'invites');
            }
          },
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Center(widthFactor: 1, child: Text(asleep ? 'Wake it' : 'Remind me tomorrow', style: Ex.text(size: 13.5, weight: FontWeight.w700, color: fg))),
            ),
          ),
        );
        final icon = Icon(asleep ? LucideIcons.bellOff : LucideIcons.bell, size: 18, color: fg);
        return Container(
          padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
          decoration: BoxDecoration(color: asleep ? Tint.muted.bg : Tint.amber.bg, borderRadius: BorderRadius.circular(12)),
          // on a narrow screen (or with big text) the button goes under the words
          child: LayoutBuilder(
            builder: (context, box) => box.maxWidth < 420
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 8, right: 8),
                        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [icon, const SizedBox(width: 10), Expanded(child: words)]),
                      ),
                      Align(alignment: Alignment.centerRight, child: button),
                    ],
                  )
                : Row(children: [icon, const SizedBox(width: 10), Expanded(child: words), button]),
          ),
        );
      },
    );
  }
}

/// An invite waiting: who, the job, when it was sent, Send again and Cancel.
Item inviteItem(BuildContext context, InviteRow i) {
  final s = School.of(context);
  final canResend = s.access.anywhere('memberships', 'resend') && !i.waiting;
  final canCancel = s.access.anywhere('memberships', 'cancel');
  return Item(
    icon: Icons.person_add_alt,
    tint: Tint.amber,
    leading: PersonPhoto(kind: PersonKind.user, id: i.id, name: i.name, size: 36),
    title: i.name,
    waiting: i.waiting,
    meta: '${phoneShort(i.phone)}${i.title == null || i.title!.isEmpty ? '' : ' · ${i.title}'} · Sent ${ago(i.created)}',
    trailing: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (canResend) Tip(icon: LucideIcons.send, label: 'Send again', size: 16, onPressed: () => resendInvite(context, i)),
        if (canCancel) IconButton(tooltip: 'Cancel invite', icon: const Icon(Icons.close, size: 20, color: kMuted), onPressed: () => cancelInvite(context, i)),
      ],
    ),
  );
}

/// memberships.resend with its local change (the caller asked first).
void sendInviteAgain(SchoolCtx s, InviteRow i) => s.sync.act(
  'memberships',
  'resend',
  MembershipsResend(user: bytesOf(i.id)),
  what: 'Resend the invite to ${i.name}',
  local: (l) => l.put('memberships', {'user': bytesOf(i.id), 'updated': DateTime.now().millisecondsSinceEpoch}),
);

/// memberships.cancel with its local change (the caller asked first).
void withdrawInvite(SchoolCtx s, InviteRow i) => s.sync.act(
  'memberships',
  'cancel',
  MembershipsCancel(user: bytesOf(i.id)),
  what: 'Cancel the invite to ${i.name}',
  local: (l) => l.remove('memberships', {'user': bytesOf(i.id)}),
);

Future<void> resendInvite(BuildContext context, InviteRow i) async {
  final s = School.of(context);
  final ok = await confirm(
    context,
    title: 'Send the invite again?',
    body: '${i.name} (${phoneShort(i.phone)}) will see it again in their app when they sign in with this number. The invite expires in 7 days.',
    yes: 'Send again',
  );
  if (!ok) return;
  sendInviteAgain(s, i);
  done('Invite sent again to ${i.name}.', offline: !s.sync.online);
}

Future<void> cancelInvite(BuildContext context, InviteRow i) async {
  final s = School.of(context);
  final ok = await confirm(context, title: 'Cancel this invite?', body: '${i.name} will no longer be able to join with it.', yes: 'Cancel invite', no: 'Keep', danger: true);
  if (!ok) return;
  withdrawInvite(s, i);
  done('Invite cancelled.', offline: !s.sync.online);
}
