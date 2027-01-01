// Notifications: the last 7 days, grouped (the same facts as Today's Updates), plus which kinds
// are on. The bell shows a dot when something new arrived since it was last opened.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../screens/routes.dart';
import '../session.dart';
import 'kit.dart';
import 'scope.dart';
import 'push.dart';
import 'today_items.dart';

/// Kinds of notification a person can turn off (Account > Notifications), kept on this device.
const notifyKinds = [
  ('fees', 'Fees and payments', LucideIcons.wallet),
  ('attendance', 'Attendance', LucideIcons.calendarX),
  ('results', 'Marks and reports', LucideIcons.fileText),
  ('health', 'Health and sick bay', LucideIcons.heartPulse),
  ('discipline', 'Discipline', LucideIcons.flag),
  ('school', 'Classes, cover and admissions', LucideIcons.school),
];

/// Which kind an update is, from what it is about.
String kindOf(TodayItem it) {
  final i = it.icon;
  if (i == Icons.payments_outlined || it.go == Go.pay || it.go == Go.payments || it.go == Go.waivers) return 'fees';
  if (i == Icons.event_busy_outlined) return 'attendance';
  if (i == Icons.description_outlined || i == LucideIcons.circleCheckBig) return 'results';
  if (i == Icons.medical_services_outlined) return 'health';
  if (i == Icons.flag_outlined) return 'discipline';
  return 'school';
}

bool notifyOn(String kind) => session.user.get('mute:$kind') == null;

/// Turn kinds of notification on and off.
Future<void> openNotificationKinds(BuildContext context) => openSheet<void>(
  context,
  title: 'Notifications',
  builder: (c) => StatefulBuilder(
    builder: (c, set) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Choose what this device tells you about, under the bell and as notifications. Things that need you always show on Home.', style: Ex.text(size: 13.5, color: kMuted, height: 1.4)),
        const SizedBox(height: 12),
        CardList([
          for (final k in notifyKinds)
            Item(
              icon: k.$3,
              title: k.$2,
              trailing: ExSwitch(
                value: notifyOn(k.$1),
                onChanged: (v) {
                  set(() => session.user.put('mute:${k.$1}', v ? null : '1'));
                  Push.muteChanged();
                },
              ),
              onTap: () {
                set(() => session.user.put('mute:${k.$1}', notifyOn(k.$1) ? '1' : null));
                Push.muteChanged();
              },
            ),
        ]),
      ],
    ),
  ),
);

class NotificationsButton extends StatelessWidget {
  const NotificationsButton({super.key, required this.ctx});
  final SchoolCtx ctx;
  @override
  Widget build(BuildContext context) {
    final seen = int.tryParse(session.user.get('seen:${ctx.id}') ?? '') ?? 0;
    return SchoolWatch<int>(
      tables: todayTables,
      query: (db, s) => computeToday(db, s.access, cash: s.cash, invites: pendingInvites(), school: s.id).updates.where((u) => u.when > seen && notifyOn(kindOf(u))).length,
      builder: (context, fresh) => IconButton(
        tooltip: fresh > 0 ? 'Notifications, $fresh new' : 'Notifications',
        onPressed: () => openNotifications(context),
        icon: Badge(isLabelVisible: fresh > 0, smallSize: 8, backgroundColor: Ex.red, child: const Icon(Icons.notifications_none)),
      ),
    );
  }
}

Future<void> openNotifications(BuildContext context) {
  final s = School.of(context);
  session.user.put('seen:${s.id}', '${DateTime.now().millisecondsSinceEpoch}');
  return openSheet<void>(
    context,
    title: 'Notifications',
    builder: (c) => School(
      ctx: s,
      child: SchoolWatch<TodayData>(
        tables: todayTables,
        query: (db, s) => computeToday(db, s.access, cash: s.cash, invites: pendingInvites(), school: s.id),
        builder: (c2, d) {
          final items = [...d.rejected, ...d.updates.where((u) => notifyOn(kindOf(u)))];
          if (items.isEmpty) return Padding(padding: const EdgeInsets.all(8), child: Text('Nothing in the last 7 days.', style: Ex.text(color: kMuted)));
          final today = dayStart();
          final groups = <String, List<TodayItem>>{};
          for (final it in items) {
            final k = it.when >= today ? 'Today' : it.when >= today - 86400000 ? 'Yesterday' : 'Earlier this week';
            groups.putIfAbsent(k, () => []).add(it);
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final g in groups.entries)
                Group(
                  title: g.key,
                  top: 10,
                  children: [
                    for (final it in g.value)
                      Item(icon: it.icon, tint: it.tint, title: it.title, meta: it.meta, tag: it.tag, onTap: () {
                        Navigator.of(c).pop();
                        openItem(context, it);
                      }),
                  ],
                ),
            ],
          );
        },
      ),
    ),
  );
}
