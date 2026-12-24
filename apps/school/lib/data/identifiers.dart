// A curriculum's own student number (Geek, Dec 24): each curriculum may ask for one, under its own
// label (curriculums.identifier, e.g. "Assessment number"; null = none) and kind (curriculums.numeric:
// whole numbers only). A student's value is an identifiers row whose scheme is the curriculum id (hex).
// It is optional at admission and can be added later. The admission number (students.number) is
// separate: a whole number, unique in the school.

import 'db.dart';
import 'ids.dart';

class CurriculumNumber {
  const CurriculumNumber(this.scheme, this.label, this.numeric);

  /// The curriculum id (hex), used as identifiers.scheme.
  final String scheme;
  final String label;
  final bool numeric;

  String? check(String v) {
    final t = v.trim();
    if (t.isEmpty) return null;
    if (numeric && !RegExp(r'^\d+$').hasMatch(t)) return '$label is a whole number.';
    if (t.length > 40) return '$label is too long.';
    return null;
  }
}

CurriculumNumber? _of(Map<String, Object?>? r) {
  if (r == null) return null;
  final label = (r['identifier'] as String?)?.trim();
  if (label == null || label.isEmpty) return null;
  return CurriculumNumber(hexOf(r['id']), label, r['numeric'] == 1 || r['numeric'] == true);
}

/// Every curriculum of the school that asks for its own number.
List<CurriculumNumber> curriculumNumbers(Db db) {
  try {
    return [for (final r in db.select('SELECT id, identifier, numeric FROM curriculums WHERE identifier IS NOT NULL ORDER BY name')) ?_of(r)];
  } catch (_) {
    return const []; // data from before curriculums carried the setting
  }
}

/// The number a class's curriculum asks for (through its grade), or the school's only one when no
/// class is known.
CurriculumNumber? numberForStream(Db db, String? stream) {
  try {
    if (stream != null) {
      return _of(db.first('SELECT c.id, c.identifier, c.numeric FROM streams s JOIN grades g ON g.id = s.grade JOIN curriculums c ON c.id = g.curriculum WHERE s.id = ?', [bytesOf(stream)]));
    }
  } catch (_) {
    return null;
  }
  final all = curriculumNumbers(db);
  return all.length == 1 ? all.single : null;
}

/// Words for an identifiers.scheme: the curriculum's label, or the scheme as written.
String schemeLabel(Db db, String scheme) {
  if (RegExp(r'^[0-9a-f]{24}$').hasMatch(scheme)) {
    for (final c in curriculumNumbers(db)) {
      if (c.scheme == scheme) return c.label;
    }
    return 'Official number';
  }
  return scheme;
}
