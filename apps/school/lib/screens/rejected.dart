// A change the school refused: what the user did, why the school refused it, and what was undone
// on this device, with Try again (sends it again) or Discard.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart';

import '../ui/kit.dart';
import '../ui/scope.dart';
import 'mpesa.dart' show requestReasons;
import 'transfers.dart' show transferReasons;

Future<void> openRejected(BuildContext context, String change) async {
  final s = School.of(context);
  final r = s.sync.rejected(change);
  if (r == null) return;
  final choice = await openSheet<String>(
    context,
    title: 'Not applied',
    builder: (c) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Line('What you did', '${r['what'] ?? 'A change'} · ${dateTime(r['created'] as int?)}'),
        Line('Why the school refused it', transferReasons[r['code']] ?? requestReasons[r['code']] ?? (r['why'] as String?) ?? 'No reason was given.'),
        Line('What happened on this device', (r['undone'] as int? ?? 0) > 0 ? 'It was undone here. Nothing else was affected.' : 'Nothing changed on this device.'),
        const SizedBox(height: 16),
        OutlinedButton(onPressed: () => Navigator.pop(c, 'discard'), child: const Text('Discard')),
      ],
    ),
    action: 'Try again',
    onAction: (c) async => 'retry',
  );
  if (choice == 'retry') {
    s.sync.retry(change);
    done('Sent again.', offline: !s.sync.online);
  } else if (choice == 'discard') {
    s.sync.discard(change);
    done('Discarded.');
  }
}
