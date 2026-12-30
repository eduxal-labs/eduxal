// Pieces the finance forms share: choosing a student or a supplier inside a form, the money accounts and ways of paying as options, and
// asking in words before something is posted, approved, refunded, reversed or closed.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/db.dart';
import '../data/ids.dart';
import '../ui/scope.dart';
import 'fin_kit.dart';
import 'office_b_common.dart';

/// A form field that chooses a student from the whole school (search by name or number); its value is the student's id in hex.
FieldSpec studentField(String name, {String label = 'Student', String? value, bool required = true, String? hint}) => FieldSpec(
  name,
  label,
  required: required,
  value: value,
  hint: hint,
  custom: (context, v, set) {
    final s = School.of(context);
    final row = v == null ? null : s.db.first('SELECT st.name, st.number FROM students st WHERE st.id = ?', [bytesOf(v)]);
    return Field(
      label: label,
      hint: hint,
      child: PickField(
        value: row == null ? null : '${row['name']} · Adm ${row['number']}',
        placeholder: 'Choose a student',
        icon: Icons.search,
        onTap: () async {
          final h = await pickStudent(context);
          if (h != null) set(h.id);
        },
      ),
    );
  },
);

/// A form field that chooses one of the school's suppliers.
FieldSpec supplierField(Db db, String name, {String label = 'Supplier', String? value, bool required = true}) => FieldSpec(name, label, type: FieldType.select, required: required, value: value, options: [
  for (final r in db.select('SELECT id, name FROM suppliers WHERE closed = 0 ORDER BY name')) (hexOf(r['id']), r['name'] as String),
]);

/// The ways of paying as select options: 0 cash · 1 M-Pesa · 2 bank deposit · 3 cheque · 4 card · 5 other.
List<(String, String)> methodOptions({Iterable<int> only = const [0, 1, 2, 3, 4, 5]}) => [for (final m in only) ('$m', methodNames[m])];

/// The school's open money accounts as select options, "automatic" first (the account the way of paying goes into).
List<(String, String)> accountOptions(Db db, {bool automatic = true, Set<int>? kinds}) => [
  if (automatic) ('', 'By the way of paying'),
  for (final r in db.select('SELECT id, name, kind FROM bankaccts WHERE closed = 0 ORDER BY kind, name')) if (kinds == null || kinds.contains(r['kind'])) (hexOf(r['id']), r['name'] as String),
];

/// What a person is told: an amount in the school's currency and a name, in words, before it is done.
String says(SchoolCtx s, int cents, String what) => '$what ${s.cash(cents)}';

/// Throws what the form shows when the amount typed is not a whole amount above zero.
int needCents(String? text, {String name = 'Amount'}) {
  final c = centsFrom(text);
  if (c == null || c < 1) throw ApiError(0, 'bad_args', 'Type an amount above zero for "$name".');
  return c;
}

/// Choose one of a few things; null when closed. Options are (value, words).
Future<String?> pickWord(BuildContext context, {required String title, required List<(String, String)> options}) => pickOne<String>(context, title: title, options: [for (final (v, w) in options) (v, w, null)]);
