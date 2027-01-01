// Settings > Academics > Lessons a day: the most a teacher may be given a day and the most a class has a day (settings.caps; 0 is no limit).
// The timetable reads them when it is made and shows them in its rules step.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/days.dart';
import '../data/db.dart';
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';

/// The two limits as the school holds them.
({int teacher, int cls}) readLessonLimits(Db db) {
  Map<String, Object?>? r;
  try {
    r = db.first('SELECT load, lessons FROM settings LIMIT 1');
  } catch (_) {}
  return (teacher: (r?['load'] as int?) ?? 0, cls: (r?['lessons'] as int?) ?? 0);
}

class LessonLimits extends StatelessWidget {
  const LessonLimits({super.key});

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final can = s.access.anywhere('settings', 'caps');
    if (!can && !s.access.owner && !s.access.anywhere('timetables', 'list')) return const SizedBox.shrink();
    return SchoolWatch<({int teacher, int cls})>(
      tables: const {'settings'},
      query: (db, s) => readLessonLimits(db),
      builder: (context, v) {
        void save({int? teacher, int? cls}) {
          final l = teacher ?? v.teacher, n = cls ?? v.cls;
          s.sync.act(
            'settings',
            'caps',
            SettingsCaps(load: Int64(l), lessons: Int64(n)),
            what: 'Daily limits: ${l == 0 ? 'no limit' : l} a teacher, ${n == 0 ? 'no limit' : n} a class',
            local: (x) => x.put('settings', {'id': bytesOf(s.id), 'days': readDays(s.db), 'load': l == 0 ? null : l, 'lessons': n == 0 ? null : n, 'updated': DateTime.now().millisecondsSinceEpoch}),
          );
        }

        return Group(
          title: 'Lessons a day',
          top: 22,
          children: [
            Item(
              key: const Key('limit-teacher'),
              icon: Icons.person_outline,
              title: 'Most a teacher has',
              meta: v.teacher == 0 ? 'No limit' : plural(v.teacher, 'lesson'),
              trailing: can ? LimitStepper(key: const Key('stepper-teacher'), value: v.teacher, onChanged: (x) => save(teacher: x)) : null,
            ),
            Item(
              key: const Key('limit-class'),
              icon: Icons.groups_outlined,
              title: 'Most a class has',
              meta: v.cls == 0 ? 'No limit' : plural(v.cls, 'lesson'),
              trailing: can ? LimitStepper(key: const Key('stepper-class'), value: v.cls, onChanged: (x) => save(cls: x)) : null,
            ),
          ],
        );
      },
    );
  }
}

/// One less, the number, one more: each a target of 44.
class LimitStepper extends StatelessWidget {
  const LimitStepper({super.key, required this.value, required this.onChanged, this.max = 20});
  final int value;
  final int max;
  final ValueChanged<int> onChanged;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      IconButton(tooltip: 'One less', icon: const Icon(Icons.remove_circle_outline, size: 22), onPressed: value > 0 ? () => onChanged(value - 1) : null),
      SizedBox(width: 26, child: Text('$value', textAlign: TextAlign.center, style: Ex.text(size: 16, weight: FontWeight.w700))),
      IconButton(tooltip: 'One more', icon: const Icon(Icons.add_circle_outline, size: 22), onPressed: value < max ? () => onChanged(value + 1) : null),
    ],
  );
}
