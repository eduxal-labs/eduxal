/// What a school is, as System's `schools` row says it: `kind` 0 Offline or 1 Online, and `test` 0 or 1.
/// Test is a flag on either type, there so the app can fill the school with made-up people and work.
/// Use these instead of comparing numbers, so the rule lives here once.
///
/// Older servers and data saved on a device used kind 2 for Test (counting as both, with `previous_kind`
/// remembering the type) and had no `test`. [readSchoolKind] turns that into the new shape: a school that
/// was Test never looks like a normal one, and its type is `previous_kind`, else Offline.
library;

const kindOffline = 0;
const kindOnline = 1;

/// Only for reading old data: the number the old server gave a Test school as its kind.
const oldKindTest = 2;

/// The single word shown wherever a type is chosen or shown.
const schoolKindNames = <int, String>{kindOffline: 'Offline', kindOnline: 'Online'};

/// (value, label) pairs for a select.
const schoolKindChoices = <(String, String)>[('0', 'Offline'), ('1', 'Online')];

/// The word for a type; an unknown number (a newer server) shows as 'Other'.
String schoolKindName(int? kind) => schoolKindNames[kind] ?? 'Other';

/// Offline (0) or Online (1) only; Test is never a type.
bool hasOnline(int? kind) => kind == kindOnline;
bool hasOffline(int? kind) => kind == kindOffline;

/// A school's type and Test flag. [kind] is null when the data says nothing about it.
typedef SchoolKind = ({int? kind, bool test});

int? _int(Object? v) => v is num ? v.toInt() : (v is String ? int.tryParse(v) : null);

/// Reads `kind`, `test` and the old `previous_kind` from a school's JSON (or a Ready summary) into the new rule.
/// kind 2 with no `test` is an old Test school. A newer server's number we do not know stays as it is.
SchoolKind readSchoolKind(Map<dynamic, dynamic>? json) {
  if (json == null) return (kind: null, test: false);
  final kind = _int(json['kind']);
  final test = _int(json['test']);
  if (kind == oldKindTest && test == null) {
    final was = _int(json['previous_kind']);
    return (kind: was == kindOnline ? kindOnline : kindOffline, test: true);
  }
  if (kind == oldKindTest) return (kind: kindOffline, test: test == 1);
  return (kind: kind, test: test == 1);
}

/// The same school JSON in the new shape: `kind` 0 or 1, `test` 0 or 1, no `previous_kind`. Other keys stay.
/// A row that says nothing about its type stays that way.
Map<String, dynamic> normalizeSchool(Map<dynamic, dynamic> json) {
  final out = <String, dynamic>{for (final e in json.entries) '${e.key}': e.value}..remove('previous_kind');
  if (!json.containsKey('kind') && !json.containsKey('test')) return out;
  final k = readSchoolKind(json);
  if (k.kind != null) out['kind'] = k.kind;
  out['test'] = k.test ? 1 : 0;
  return out;
}

bool isTest(Map<dynamic, dynamic>? json) => readSchoolKind(json).test;
