// Specialties: the subjects a teacher is trained to teach, by the subject's NAME (a subject is one row for each grade, so Mathematics in
// Grade 9 and in Grade 10 are one specialty). Chosen from the names of the school's subjects, never typed. They guide and never block:
// where a teacher is chosen for a subject the trained teachers come first and are marked; choosing another gives a plain warning but is
// allowed; a teacher with no specialties set is never warned about.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;

import '../data/db.dart';
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../sync/school.dart' show SchoolSync;
import '../ui/kit.dart';
import '../ui/person_row.dart';
import '../ui/scope.dart';

/// A teacher's specialties, by name.
List<String> specialtiesOf(Db db, Object user) => [for (final r in db.select('SELECT name FROM specialties WHERE teacher = ? ORDER BY name', [user])) r['name'] as String];

/// The first few, then "+2": "Mathematics, English, Physics +2".
String specialtyWords(List<String> names, {int show = 3}) => names.length <= show ? names.join(', ') : '${names.take(show).join(', ')} +${names.length - show}';

/// The names of the school's subjects, once each: what a specialty is chosen from.
List<String> subjectNames(Db db) => [for (final r in db.select('SELECT DISTINCT name FROM subjects ORDER BY name')) r['name'] as String];

/// Has this teacher specialties set, and is [subject] (a name) not one of them? A teacher with none set is never untrained.
bool untrained(Db db, Object user, String subject) {
  final mine = specialtiesOf(db, user);
  return mine.isNotEmpty && !mine.contains(subject);
}

/// May this person set [user]'s specialties: whoever may edit staff, and a teacher for themselves.
bool maySetSpecialties(SchoolCtx s, String user) => user == s.access.me || s.access.anywhere('staff', 'title');

/// Sets the whole list of a teacher at once, on this device first and then at the school.
void saveSpecialties(SchoolSync sync, String user, String who, List<String> names) {
  final u = bytesOf(user), now = DateTime.now().millisecondsSinceEpoch, keep = names.toSet();
  final had = specialtiesOf(sync.db, u);
  sync.act(
    'specialties',
    'set',
    SpecialtiesSet(user: u, names: [for (final n in keep) SpecialtiesSet_NamesItem(name: n)]),
    what: 'Specialties of $who',
    local: (l) {
      for (final n in had) {
        if (!keep.contains(n)) l.remove('specialties', {'teacher': u, 'name': n});
      }
      for (final n in keep) {
        l.put('specialties', {'teacher': u, 'name': n, 'created': now});
      }
    },
  );
}

/// The form that sets a teacher's specialties (from the teacher's page, and for themselves).
Future<void> editSpecialties(BuildContext context, {required String user, required String name}) async {
  final s = School.of(context);
  final names = subjectNames(s.db);
  if (names.isEmpty) return toast('The school has no subjects yet. Specialties are chosen from its subjects.', bad: true);
  final now = specialtiesOf(s.db, bytesOf(user));
  final ok = await openForm(
    context,
    title: 'Specialties · $name',
    intro: 'The subjects they are trained to teach. They come first where a teacher is chosen for one of these. Leave all off to say nothing: then they may be chosen for any subject.',
    submit: 'Save',
    fields: [FieldSpec('names', 'Subjects', type: FieldType.multi, options: [for (final n in names) (n, n)], value: now.join(','))],
    onSubmit: (v) async => saveSpecialties(s.sync, user, name, v.many('names')),
  );
  if (ok) done('Specialties saved.', offline: !s.sync.online);
}

/// Who is chosen to teach [subject] (a name): the teachers trained for it come first and are marked, the others follow; choosing a teacher who
/// has specialties that do not include it asks first. Teachers with none set are listed after the trained ones and never warned about.
/// Returns the teacher's id, or null when nothing was chosen.
Future<String?> chooseTeacher(BuildContext context, {required String subject, String title = 'Choose a teacher', String? current, String? except, Set<String> fits = const {}}) async {
  final s = School.of(context);
  final rows = [
    for (final r in s.db.select(
      "SELECT t.user, u.name, u.photo FROM teachers t JOIN users u ON u.id = t.user LEFT JOIN staff sf ON sf.user = t.user WHERE sf.status IS NULL OR sf.status = 0 ORDER BY u.name",
    ))
      if (hexOf(r['user']) != except) (id: hexOf(r['user']), name: (r['name'] as String?) ?? '', photo: r['photo'] as int?, specialties: specialtiesOf(s.db, r['user']!)),
  ];
  if (rows.isEmpty) {
    toast('Add a teacher to the school first (Staff).', bad: true);
    return null;
  }
  // trained for it by their specialties, or already known to teach it (a teacher with no specialty set is never held back)
  final trained = [for (final r in rows) if (r.specialties.contains(subject) || fits.contains(r.id)) r];
  final open = [for (final r in rows) if (r.specialties.isEmpty && !trained.contains(r)) r];
  final other = [for (final r in rows) if (r.specialties.isNotEmpty && !trained.contains(r)) r];
  Widget row(BuildContext c, ({String id, String name, int? photo, List<String> specialties}) r, String meta, {Tint tag = Tint.ink, String? pill}) => Item(
    icon: LucideIcons.user,
    leading: PersonPhoto(kind: PersonKind.user, id: r.id, name: r.name, stamp: r.photo),
    title: r.name,
    tag: pill,
    tagTint: tag,
    meta: r.id == current ? '$meta · teaches it now' : meta,
    onTap: () async {
      if (other.contains(r)) {
        final yes = await confirm(c, title: 'Not trained for $subject', body: '${r.name} is trained for ${specialtyWords(r.specialties)}, not $subject. You can still choose them.', yes: 'Choose anyway');
        if (!yes || !c.mounted) return;
      }
      if (c.mounted) Navigator.of(c).pop(r.id);
    },
  );
  return openSheet<String>(
    context,
    title: '$title · $subject',
    builder: (c) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (trained.isNotEmpty) Group(title: 'Trained for $subject', top: 0, children: [for (final r in trained) row(c, r, specialtyWords(r.specialties), pill: 'Trained', tag: Tint.teal)]),
        if (open.isNotEmpty) Group(title: 'No specialties set', top: trained.isEmpty ? 0 : 18, children: [for (final r in open) row(c, r, 'Any subject')]),
        if (other.isNotEmpty) Group(title: 'Trained for other subjects', top: trained.isEmpty && open.isEmpty ? 0 : 18, children: [for (final r in other) row(c, r, specialtyWords(r.specialties))]),
      ],
    ),
  );
}
