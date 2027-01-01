// Timetable drafts (new, publish; generating one
// automatically is in lib/timetable/generate_page.dart; the page of one timetable is
// school_timetable.dart) and classes (add, rename). Bell times are made in the first step of making a timetable.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../timetable/bell_store.dart' show bellsForNewClass;
import '../timetable/setup_page.dart' show startGenerate;
import '../ui/kit.dart';
import '../ui/scope.dart';
import '../settings/academic/new_year_page.dart';
import '../ui/summary.dart';
import '../ui/swatches.dart';
import 'records_kit.dart' show pickAction;
import 'school_timetable.dart' show TimetablePage;

/// Makes an academic year with its terms (the school calendar gives them; every date can be changed before saving). Terms are made only with a year.
Future<void> createAcademicYear(BuildContext context) => go<String>(context, const NewYearPage());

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
