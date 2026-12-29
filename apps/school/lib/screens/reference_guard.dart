// Paying by hand asks for a reference (a receipt number, a bank slip, a cheque number). It may be left out, but the first
// tap says what that costs: without it, it is harder to prove that the person got the money if they later say they did not.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare, monthName;

const noReferenceWarning = 'Without a reference this is harder to prove if someone says they did not get it.';

/// One for each form. [check] throws the warning once when the reference is empty; the next tap goes on.
class ReferenceGuard {
  bool _warned = false;
  void check(String? reference) {
    if (reference != null && reference.trim().isNotEmpty) return;
    if (_warned) return;
    _warned = true;
    throw ApiError(0, 'no_reference', '$noReferenceWarning Tap again to go on without one.');
  }
}
