// School settings that belong to the records: boarding on or off for the whole school. (How many books a person may
// hold, and for how long, is set on the Library page.)

import 'package:eduxal_school/ui/icons.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import '../ui/switch_row.dart';
import 'records_data.dart';

/// Boarding on or off for the whole school. Off hides houses, cubes and places; nothing is deleted. Turning it off asks
/// first (it hides things); turning it on does not. The switch follows the device's data, so it shows the new state at
/// once, also offline, and goes back by itself if the school refuses.
Future<void> switchBoarding(BuildContext context, [bool? to]) async {
  final s = School.of(context);
  final on = boardingOn(s.db), lim = loanLimits(s.db);
  final want = to ?? !on;
  if (want == on) return;
  if (on && !await confirm(context, title: 'Switch boarding off?', body: 'Houses, cubes and places are hidden, not deleted. Switch it on again to see them.', yes: 'Switch off')) return;
  s.sync.act('keeping', 'boarding', KeepingBoarding(on: want), what: 'Switched boarding ${want ? 'on' : 'off'}', local: (l) => l.put('keeping', {'id': bytesOf(s.id), 'boarding': want ? 1 : 0, 'loanmax': lim.max, 'loandays': lim.days, 'updated': DateTime.now().millisecondsSinceEpoch}));
  tellIfRefused(s.sync, 'The school did not allow that. Boarding is ${on ? 'on' : 'off'} again.');
  done('Boarding is ${want ? 'on' : 'off'}.', offline: !s.sync.online);
}

/// The Boarding switch, as a row in the School settings group.
class BoardingSwitch extends StatelessWidget {
  const BoardingSwitch({super.key, this.top = 22, this.title = 'School settings'});
  final double top;
  final String title;
  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    if (!s.access.anywhere('keeping', 'boarding')) return const SizedBox.shrink();
    return SchoolWatch<bool>(
      tables: const {'keeping'},
      query: (db, s) => boardingOn(db),
      builder: (context, on) => Group(title: title, top: top, children: [
        SwitchRow(
          icon: Icons.apartment_outlined,
          title: 'Boarding school',
          meta: on ? 'On. Houses, cubes and places show under Boarding.' : 'Off. Switch it on if students board here.',
          value: on,
          onChanged: (v) => switchBoarding(context, v),
        ),
      ]),
    );
  }
}
