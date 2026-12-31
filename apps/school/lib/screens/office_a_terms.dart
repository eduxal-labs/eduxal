// Terms and timetable: create and edit a term, timetable drafts (new, publish; generating one
// automatically is in lib/timetable/generate_page.dart; the page of one timetable is
// school_timetable.dart) and classes (add, rename). Bell times are made in the first step of making a timetable.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/db.dart';
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../timetable/bell_store.dart' show bellsForNewClass;
import '../timetable/setup_page.dart' show startGenerate;
import '../ui/kit.dart';
import '../ui/scope.dart';
import '../ui/summary.dart';
import 'office_a_common.dart';
import '../ui/swatches.dart';
import 'records_kit.dart' show pickAction;
import 'school_timetable.dart' show TimetablePage;

const _day = 86400000;

/// The term after the latest one: (year, number), and suggested dates.
({int year, int number, int starts, int ends}) nextTermNumbers(Db db) {
  final last = db.first('SELECT year, number, ends FROM terms ORDER BY starts DESC LIMIT 1');
  final now = DateTime.now();
  if (last == null) {
    final st = DateTime(now.year, now.month, now.day).add(const Duration(days: 14));
    return (year: now.year, number: 1, starts: st.millisecondsSinceEpoch, ends: st.add(const Duration(days: 88)).millisecondsSinceEpoch);
  }
  final n = (last['number'] as int?) ?? 1;
  final y = (last['year'] as int?) ?? now.year;
  // three weeks' break, starting on a Monday; thirteen weeks long, ending on a Friday
  var st = DateTime.fromMillisecondsSinceEpoch(((last['ends'] as int?) ?? now.millisecondsSinceEpoch) + 21 * _day);
  st = DateTime(st.year, st.month, st.day).add(Duration(days: (8 - st.weekday) % 7));
  return (year: n >= 3 ? y + 1 : y, number: n >= 3 ? 1 : n + 1, starts: st.millisecondsSinceEpoch, ends: st.add(const Duration(days: 88)).millisecondsSinceEpoch);
}

Future<void> createTerm(BuildContext context, [SchoolCtx? ctx]) async {
  final s = ctx ?? School.of(context);
  final n = nextTermNumbers(s.db);
  var name = '';
  final ok = await openForm(
    context,
    title: 'Create Term ${n.number}',
    intro: 'Dates can be edited until the term is used by fees or a timetable.',
    submit: 'Create',
    fields: [
      FieldSpec('name', 'Name', required: true, value: 'Term ${n.number} ${n.year}', max: 40),
      FieldSpec('starts', 'Starts', type: FieldType.date, required: true, value: n.starts),
      FieldSpec('ends', 'Ends', type: FieldType.date, required: true, value: n.ends),
    ],
    onSubmit: (v) async {
      final starts = v.ms('starts')!, ends = v.ms('ends')! + _day - 1;
      if (ends <= starts) throw ApiError(0, 'bad_args', 'The term must end after it starts.');
      name = v.text('name')!;
      final id = newId();
      s.sync.act(
        'terms',
        'create',
        TermsCreate(id: id, year: Int64(n.year), number: Int64(n.number), name: name, starts: Int64(starts), ends: Int64(ends)),
        what: 'Create $name',
        local: (l) =>
            l.put('terms', {'id': id, 'year': n.year, 'number': n.number, 'name': name, 'starts': starts, 'ends': ends, 'created': DateTime.now().millisecondsSinceEpoch}),
      );
    },
  );
  if (ok) done('$name created.', offline: !s.sync.online);
}

Future<void> editTerm(BuildContext context, Map<String, Object?> t) async {
  final s = School.of(context);
  final id = t['id'] as List<int>;
  await openForm(
    context,
    title: 'Edit ${t['name']}',
    intro: 'Dates can be changed until the term is used by fees or a timetable.',
    submit: 'Save',
    fields: [
      FieldSpec('name', 'Name', required: true, value: t['name'] as String, max: 40),
      FieldSpec('starts', 'Starts', type: FieldType.date, required: true, value: t['starts'] as int?),
      FieldSpec('ends', 'Ends', type: FieldType.date, required: true, value: t['ends'] as int?),
    ],
    onSubmit: (v) async {
      final starts = v.ms('starts')!;
      var ends = v.ms('ends')!;
      if (ends != t['ends']) ends += _day - 1;
      if (ends <= starts) throw ApiError(0, 'bad_args', 'The term must end after it starts.');
      s.sync.act(
        'terms',
        'edit',
        TermsEdit(id: id, name: v.text('name'), starts: Int64(starts), ends: Int64(ends)),
        what: 'Edit ${t['name']}',
        local: (l) => l.put('terms', {'id': id, 'name': v.text('name'), 'starts': starts, 'ends': ends}),
      );
      done('${v.text('name')} saved.', offline: !s.sync.online);
    },
  );
}

/// An empty draft for a term, to fill by hand.
Future<void> newDraft(BuildContext context) async {
  final s = School.of(context);
  final terms = [
    for (final t in s.db.select('SELECT id, name FROM terms WHERE ends > ? ORDER BY starts', [DateTime.now().millisecondsSinceEpoch])) (hexOf(t['id']), t['name'] as String),
  ];
  if (terms.isEmpty) return toast('Create the term first.', bad: true);
  var name = '';
  final ok = await openForm(
    context,
    title: 'New timetable draft',
    intro: 'Teachers and guardians see it only after you publish it. The published timetable stays until then.',
    submit: 'Create',
    fields: [
      FieldSpec('term', 'Term', type: FieldType.select, required: true, options: terms, value: terms.first.$1),
      FieldSpec('name', 'Name', required: true, value: '${terms.first.$2} (draft)', max: 60),
    ],
    onSubmit: (v) async {
      final id = newId();
      final now = DateTime.now().millisecondsSinceEpoch;
      name = v.text('name')!;
      s.sync.act(
        'timetables',
        'create',
        TimetablesCreate(id: id, term: bytesOf(v.text('term')!), name: name),
        what: 'Start the timetable draft $name',
        local: (l) => l.put('timetables', {'id': id, 'term': bytesOf(v.text('term')!), 'name': name, 'status': 0, 'staff': s.meBytes, 'created': now, 'updated': now}),
      );
    },
  );
  if (ok) done('Draft $name started.', offline: !s.sync.online);
}

Future<void> publishTimetable(BuildContext context, String id, String name) async {
  final s = School.of(context);
  final ok = await confirm(
    context,
    title: 'Publish $name?',
    body: 'Teachers and guardians see it at once, on every device. The timetable published now for the same term is archived.',
    yes: 'Publish',
  );
  if (!ok) return;
  final term = s.db.value('SELECT term FROM timetables WHERE id = ?', [bytesOf(id)]);
  s.sync.act(
    'timetables',
    'publish',
    TimetablesPublish(id: bytesOf(id)),
    what: 'Publish the timetable $name',
    local: (l) {
      final now = DateTime.now().millisecondsSinceEpoch;
      for (final o in s.db.select('SELECT id FROM timetables WHERE term = ? AND status = 1 AND id != ?', [term, bytesOf(id)])) {
        l.put('timetables', {'id': o['id'], 'status': 2, 'updated': now});
      }
      l.put('timetables', {'id': bytesOf(id), 'status': 1, 'updated': now});
    },
  );
  done('$name published.', offline: !s.sync.online);
}

Future<void> renameTimetable(BuildContext context, String id, String name) async {
  final s = School.of(context);
  await openForm(
    context,
    title: 'Rename $name',
    submit: 'Save',
    fields: [FieldSpec('name', 'Name', required: true, value: name, max: 60)],
    onSubmit: (v) async {
      s.sync.act(
        'timetables',
        'edit',
        TimetablesEdit(id: bytesOf(id), name: v.text('name')),
        what: 'Rename the timetable draft $name',
        local: (l) => l.put('timetables', {'id': bytesOf(id), 'name': v.text('name'), 'updated': DateTime.now().millisecondsSinceEpoch}),
      );
      done('Draft renamed.', offline: !s.sync.online);
    },
  );
}

/// Deletes a draft with its lessons. Returns true when deleted.
Future<bool> deleteTimetable(BuildContext context, String id, String name) async {
  final s = School.of(context);
  final ok = await confirm(
    context,
    title: 'Delete $name?',
    body: 'The draft and every lesson placed in it are deleted. The published timetable stays.',
    yes: 'Delete',
    danger: true,
  );
  if (!ok) return false;
  deleteTimetableNow(s, id, name);
  done('$name deleted.', offline: !s.sync.online);
  return true;
}

/// Deletes a draft with its lessons, without asking (the page asked, or several were chosen).
void deleteTimetableNow(SchoolCtx s, String id, String name) => s.sync.act(
  'timetables',
  'delete',
  TimetablesDelete(id: bytesOf(id)),
  what: 'Delete the timetable draft $name',
  local: (l) {
    for (final r in s.db.select('SELECT id FROM slots WHERE timetable = ?', [bytesOf(id)])) {
      l.remove('slots', {'id': r['id']});
    }
    l.remove('timetables', {'id': bytesOf(id)});
  },
);

/// Archives the published timetable, without asking.
void archiveTimetableNow(SchoolCtx s, String id, String name) => s.sync.act(
  'timetables',
  'archive',
  TimetablesArchive(id: bytesOf(id)),
  what: 'Archive the timetable $name',
  local: (l) => l.put('timetables', {'id': bytesOf(id), 'status': 2, 'updated': DateTime.now().millisecondsSinceEpoch}),
);

/// Takes the published timetable down: teachers and guardians no longer see it.
Future<void> archiveTimetable(BuildContext context, String id, String name) async {
  final s = School.of(context);
  final ok = await confirm(
    context,
    title: 'Archive $name?',
    body: 'Teachers and guardians no longer see it. Publish a draft to give them a timetable again.',
    yes: 'Archive',
    danger: true,
  );
  if (!ok) return;
  archiveTimetableNow(s, id, name);
  done('$name archived.', offline: !s.sync.online);
}

/// Makes a draft automatically on this device (solver in lib/timetable), then reviews and saves it.
Future<void> generateTimetable(BuildContext context) => startGenerate(context);

// ---------- classes ----------

Future<void> addClass(BuildContext context) async {
  final s = School.of(context);
  final grades = [for (final g in s.db.select('SELECT id, name FROM grades ORDER BY position')) (hexOf(g['id']), g['name'] as String)];
  var name = '';
  final ok = await openForm(
    context,
    title: 'Add a class',
    submit: 'Add',
    fields: [
      FieldSpec('grade', 'Grade', type: FieldType.select, required: true, options: grades),
      const FieldSpec('name', 'Name', required: true, placeholder: 'Blue, Red, A …', max: 30),
    ],
    onSubmit: (v) async {
      final id = newId();
      final now = DateTime.now().millisecondsSinceEpoch;
      final year = DateTime.now().year;
      name = v.text('name')!;
      // a new class takes the bell times of its grade, or of the first grade that has some
      final sch = bellsForNewClass(s.db, v.text('grade')!);
      s.sync.act(
        'streams',
        'create',
        StreamsCreate(id: id, grade: bytesOf(v.text('grade')!), name: name, year: Int64(year), schedule: sch == null ? null : bytesOf(sch)),
        what: 'Add the class $name',
        local: (l) => l.put('streams', {
          'id': id,
          'grade': bytesOf(v.text('grade')!),
          'name': name,
          'year': year,
          'schedule': sch == null ? null : bytesOf(sch),
          'created': now,
          'updated': now,
        }),
      );
    },
  );
  if (ok) done('Class $name added.', offline: !s.sync.online);
}

/// Renames a class. (Its bell times are set in the first step of making a timetable.)
Future<void> editClass(BuildContext context, String id) async {
  final s = School.of(context);
  final label = streamName(s.db, id);
  final mayRename = s.access.anywhere('streams', 'rename');
  final mayColour = s.access.anywhere('streams', 'colour');
  if (mayColour) {
    var what = 'rename';
    if (mayRename) {
      final pick = await pickAction(context, title: label, actions: const [('rename', 'Rename'), ('colour', 'Change colour')]);
      if (pick == null || !context.mounted) return;
      what = pick;
    } else {
      what = 'colour';
    }
    if (what == 'colour') {
      final all = Colours.of(s.db).stream;
      final v = await pickColour(context, value: all[id], taken: {for (final e in all.entries) if (e.key != id) e.value}, title: 'Colour of $label');
      if (v == null) return;
      s.sync.act(
        'streams',
        'colour',
        StreamsColour(id: bytesOf(id), colour: Int64(v)),
        what: 'Change the colour of $label',
        local: (l) => l.put('streams', {'id': bytesOf(id), 'colour': v}),
      );
      done('Colour saved.', offline: !s.sync.online);
      return;
    }
  }
  await openForm(
    context,
    title: 'Rename $label',
    submit: 'Save',
    fields: [
      FieldSpec('name', 'Name', required: true, value: (s.db.value('SELECT name FROM streams WHERE id = ?', [bytesOf(id)]) as String?) ?? '', max: 30),
    ],
    onSubmit: (v) async {
      s.sync.act(
        'streams',
        'rename',
        StreamsRename(id: bytesOf(id), name: v.text('name')),
        what: 'Rename $label',
        local: (l) => l.put('streams', {'id': bytesOf(id), 'name': v.text('name')}),
      );
      done('Class renamed.', offline: !s.sync.online);
    },
  );
}

// ---------- one timetable ----------

/// Opens a timetable, a draft or a published one: everybody has the same page (school_timetable.dart).
void openTimetable(BuildContext context, String id) => go(context, TimetablePage(id: id));
