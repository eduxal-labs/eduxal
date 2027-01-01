// "Remind me tomorrow": a reminder on Home that sleeps for a day. It is kept on this device for the signed-in person only (the user store,
// never sent anywhere), one line per school and kind of reminder: the time it wakes. It wakes by itself, and a reminder that has nothing to say
// any more (no invites are waiting) simply does not come back. Only reminders that do not need a decision may sleep: a change that the school
// refused, a register, an incident, money to approve and so on never do (see `snoozable` in ui/today_items.dart).

import '../session.dart';

/// How long a reminder sleeps.
const snoozeFor = Duration(hours: 24);

/// The kinds of reminder that may sleep: they only remind, they do not ask for a decision.
const snoozeKinds = {'invites', 'timetable', 'term', 'fees'};

String _key(String school, String kind) => 'snooze:$kind:$school';

/// When the reminder wakes, in milliseconds, or null when it is not asleep at [now] (default: the clock).
int? snoozedUntil(String school, String kind, {int? now}) {
  final raw = _read(_key(school, kind));
  if (raw == null) return null;
  return raw > (now ?? DateTime.now().millisecondsSinceEpoch) ? raw : null;
}

bool isSnoozed(String school, String kind, {int? now}) => snoozedUntil(school, kind, now: now) != null;

/// Puts the reminder to sleep for a day from [now]; returns when it wakes.
int snooze(String school, String kind, {int? now}) {
  final until = (now ?? DateTime.now().millisecondsSinceEpoch) + snoozeFor.inMilliseconds;
  session.user.put(_key(school, kind), '$until');
  return until;
}

/// Wakes it at once.
void wake(String school, String kind) => session.user.put(_key(school, kind), null);

int? _read(String k) {
  try {
    return int.tryParse(session.user.get(k) ?? '');
  } catch (_) {
    return null; // no signed-in user (a screen test without one)
  }
}
