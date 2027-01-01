// Settings > School: which days the school teaches (settings.days, a bitmask Monday = 1
// … Sunday = 64). Registers are due, Home counts attendance, timetables are drawn and generated on
// these days. The engine refuses to drop a day a timetable still uses (day_in_use).

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/days.dart';
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'office_b_common.dart' show Toggle;

/// The row on the timetable pages: what the days are. They are changed in Settings, so a tap goes there.
Item teachingDaysItem(BuildContext context, int mask) {
  final s = School.of(context);
  final can = s.access.anywhere('settings', 'days');
  return Item(icon: Icons.date_range_outlined, tint: Tint.ink, title: 'Teaching days', meta: daysWords(mask), chevron: can, onTap: can ? () => s.openSection('settings.school') : null);
}

Future<void> editTeachingDays(BuildContext context, int mask) async {
  final s = School.of(context);
  var pick = mask;
  await openSheet<void>(
    context,
    title: 'Teaching days',
    action: 'Save',
    builder: (c) => StatefulBuilder(
      builder: (c, set) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Registers are due and timetables are made on these days.', style: Ex.text(size: 14, color: kMuted)),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [for (var d = 1; d <= 7; d++) Toggle(dayNames[d - 1].substring(0, 3), on: teachesOn(d, pick), onTap: () => set(() => pick ^= 1 << (d - 1)))],
          ),
          const SizedBox(height: 12),
          Text(
            pick == 0 ? 'Pick at least one day.' : daysWords(pick),
            style: Ex.text(size: 13.5, weight: FontWeight.w600, color: pick == 0 ? Ex.redInk : kBody),
          ),
        ],
      ),
    ),
    onAction: (c) async {
      if (pick == 0 || pick == mask) return null;
      final id = bytesOf(s.id);
      s.sync.act(
        'settings',
        'days',
        SettingsDays(days: Int64(pick)),
        what: 'Teaching days: ${daysWords(pick)}',
        local: (l) => l.put('settings', {'id': id, 'days': pick, 'updated': DateTime.now().millisecondsSinceEpoch}),
      );
      done('Teaching days saved.', offline: !s.sync.online);
      return null;
    },
  );
}
