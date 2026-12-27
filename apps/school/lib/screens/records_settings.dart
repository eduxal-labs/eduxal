// School settings for the records: boarding on or off, and how many books a person may hold and for how long.

import 'package:fixnum/fixnum.dart';
import 'package:eduxal_school/ui/icons.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'records_data.dart';
import 'records_kit.dart';

Future<void> openRecordsSettings(BuildContext context) async {
  final s = School.of(context);
  final on = boardingOn(s.db), lim = loanLimits(s.db);
  final a = await pickAction(
    context,
    title: 'Settings',
    note: 'Boarding is ${on ? 'on' : 'off'}. Books: ${lim.max} at a time, ${lim.days} days.',
    actions: [
      if (s.access.anywhere('keeping', 'boarding')) ('boarding', on ? 'Boarding off' : 'Boarding on'),
      if (s.access.anywhere('keeping', 'library')) ('library', 'Book limits'),
    ],
  );
  if (a == null || !context.mounted) return;
  if (a == 'boarding') return switchBoarding(context);
  final r = await askSheet(context, title: 'Book limits', fields: [Ask('max', 'Books at a time', number: true, initial: '${lim.max}'), Ask('days', 'Days to keep a book', number: true, initial: '${lim.days}')], action: 'Save');
  if (r == null) return;
  final max = int.parse(r['max']!), days = int.parse(r['days']!);
  s.sync.act('keeping', 'library', KeepingLibrary(max: Int64(max), days: Int64(days)), what: 'Set the book limits', local: (l) => l.put('keeping', {'id': bytesOf(s.id), 'boarding': on ? 1 : 0, 'loanmax': max, 'loandays': days, 'updated': DateTime.now().millisecondsSinceEpoch}));
  done('Saved.', offline: !s.sync.online);
}

/// Boarding on or off for the whole school. Off hides houses, cubes and places; nothing is deleted.
Future<void> switchBoarding(BuildContext context) async {
  final s = School.of(context);
  final on = boardingOn(s.db), lim = loanLimits(s.db);
  if (on && !await confirm(context, title: 'Switch boarding off?', body: 'Houses, cubes and places are hidden, not deleted. Switch it on again to see them.', yes: 'Switch off')) return;
  s.sync.act('keeping', 'boarding', KeepingBoarding(on: !on), what: 'Switched boarding ${on ? 'off' : 'on'}', local: (l) => l.put('keeping', {'id': bytesOf(s.id), 'boarding': on ? 0 : 1, 'loanmax': lim.max, 'loandays': lim.days, 'updated': DateTime.now().millisecondsSinceEpoch}));
  done('Boarding is ${on ? 'off' : 'on'}.', offline: !s.sync.online);
}

/// The Boarding switch as a row, for the School page and for Records while boarding is off.
class BoardingSwitch extends StatelessWidget {
  const BoardingSwitch({super.key, this.top = 22});
  final double top;
  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    if (!s.access.anywhere('keeping', 'boarding')) return const SizedBox.shrink();
    return SchoolWatch<bool>(
      tables: const {'keeping'},
      query: (db, s) => boardingOn(db),
      builder: (context, on) => Group(title: 'School settings', top: top, children: [
        Item(
          icon: Icons.apartment_outlined,
          tint: on ? Tint.teal : Tint.muted,
          title: 'Boarding school',
          meta: on ? 'On. Houses, cubes and places show in Records.' : 'Off. Switch it on if students board here.',
          action: on ? 'Switch off' : 'Switch on',
          primary: !on,
          onAction: () => switchBoarding(context),
        ),
      ]),
    );
  }
}
