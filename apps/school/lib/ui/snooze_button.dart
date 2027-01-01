// The small "Remind me tomorrow" button of a Home reminder that needs no decision (data/snooze.dart). It puts the reminder to sleep for a
// day on this device, says when it comes back, and offers to undo it.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;

import '../data/snooze.dart';
import 'kit.dart';
import 'scope.dart';
import 'today_items.dart' show TodayItem;

/// When a sleeping reminder wakes, in words: "tomorrow at 9:40" or "today at 22:10".
String wakesWords(int until, {DateTime? now}) {
  final at = DateTime.fromMillisecondsSinceEpoch(until);
  final n = now ?? DateTime.now();
  final same = at.year == n.year && at.month == n.month && at.day == n.day;
  final hm = '${at.hour}:${at.minute.toString().padLeft(2, '0')}';
  return '${same ? 'today' : 'tomorrow'} at $hm';
}

/// Sleeps the reminder of [kind] for this school and person, and touches the Home tables so the list redraws without it.
void snoozeReminder(BuildContext context, String kind) {
  final s = School.of(context);
  final until = snooze(s.id, kind);
  s.db.touch(const {'changes'});
  toast('It comes back ${wakesWords(until)} if it is still waiting.', action: 'Undo', onAction: () {
    wake(s.id, kind);
    s.db.touch(const {'changes'});
  });
}

/// The button for a Home item: nothing when the item may not sleep.
class SnoozeButton extends StatelessWidget {
  const SnoozeButton({super.key, required this.item, this.size = 44});
  final TodayItem item;
  final double size;
  @override
  Widget build(BuildContext context) {
    final kind = item.snooze;
    if (kind == null) return const SizedBox.shrink();
    return SizedBox(
      width: size,
      height: size,
      child: IconButton(
        key: Key('snooze-$kind'),
        tooltip: 'Remind me tomorrow',
        onPressed: () => snoozeReminder(context, kind),
        icon: const Icon(LucideIcons.bellOff, size: 18, color: kMuted),
      ),
    );
  }
}
