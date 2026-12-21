// Notifications: the last 7 days, grouped (the same facts as Today's Updates), plus which kinds
// are on. The bell shows a dot when something new arrived since it was last opened.

import 'package:eduxal_core/eduxal_core.dart' hide Icons;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../screens/routes.dart';
import '../session.dart';
import 'kit.dart';
import 'scope.dart';
import 'today_items.dart';

class NotificationsButton extends StatelessWidget {
  const NotificationsButton({super.key, required this.ctx});
  final SchoolCtx ctx;
  @override
  Widget build(BuildContext context) {
    final seen = int.tryParse(session.user.get('seen:${ctx.id}') ?? '') ?? 0;
    return SchoolWatch<int>(
      tables: todayTables,
      query: (db, s) => computeToday(db, s.access, cash: s.cash).updates.where((u) => u.when > seen).length,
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
        query: (db, s) => computeToday(db, s.access, cash: s.cash),
        builder: (c2, d) {
          final items = [...d.rejected, ...d.updates];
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
