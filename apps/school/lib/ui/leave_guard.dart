// A page with changes that are not kept yet (the timetable while Edit is on) asks here before the app moves away from it by another way than
// Back: another section of the menu, or a jump from a link. The answer is true when it is all right to leave (saved, dropped on purpose, or nothing to keep).

class LeaveGuard {
  LeaveGuard._();
  static Future<bool> Function()? _ask;

  static bool get active => _ask != null;

  static void set(Future<bool> Function() ask) => _ask = ask;

  /// Takes the guard away, if it is this one.
  static void clear(Future<bool> Function() ask) {
    if (identical(_ask, ask)) _ask = null;
  }

  static Future<bool> ok() async => _ask == null ? true : await _ask!();
}
