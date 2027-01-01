// What staff do to one student from their page: day or boarding, status, move class, a guardian's flags, official numbers, take out of a
// class, delete a wrong admission. Moved here whole from the old staff page; the one student page (student_page.dart) calls them.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../ui/scope.dart';
import '../data/identifiers.dart';
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/kit.dart';
import 'boarding_data.dart';
import 'classes_data.dart' show streamName;
import 'grades_class.dart' show confirmDelete;
import 'office_a_students.dart' show GuardianInvitePage, classChoices, guardianKinds, studentRecords, studentStatus;
import 'office_b_common.dart' show inform;
import 'records_kit.dart' show pickAction;
import 'students_actions.dart';

/// Day scholar or boarder. A boarder with a bed who becomes a day scholar gives the bed up, after a question.
Future<void> changeLodging(BuildContext context, String student, String name, bool boarder, bool hasBed) async {
  final s = School.of(context);
  final to = await pickAction(context, title: 'Day or boarding', note: '$name is a ${lodgingWords[boarder ? 1 : 0].toLowerCase()} now.', actions: [if (boarder) ('0', 'Make a day scholar') else ('1', 'Make a boarder')]);
  if (to == null || !context.mounted) return;
  final l = int.parse(to);
  var free = false;
  if (l == 0 && hasBed) {
    if (!s.access.anywhere('beds', 'end')) return toast('You may not free $name\'s bed.', bad: true);
    final ok = await confirm(context, title: 'Make $name a day scholar?', body: '$name gives up the bed and no longer sleeps in a cube.', yes: 'Free the bed', danger: true);
    if (!ok) return;
    free = true;
  }
  setLodging(s, [student], l, free: free);
  done('$name is now a ${lodgingWords[l].toLowerCase()}.', offline: !s.sync.online);
}

Future<void> changeStatus(BuildContext context, String student, String name, int now) async {
  final s = School.of(context);
  final to = await pickOne<int>(
    context,
    title: 'Status of $name',
    options: [
      if (now != 0) (0, 'Active', 'Back at the school'),
      if (now != 2) (2, 'Graduated', 'Finished their last grade here'),
      if (now != 3) (3, 'Left', 'No longer at the school'),
    ],
  );
  if (to == null || !context.mounted) return;
  if (to != 0) {
    final ok = await confirm(
      context,
      title: 'Mark $name as ${studentStatus[to]!.toLowerCase()}?',
      body: 'Their records stay. They leave class lists and new invoices. To move them to another school, use a transfer instead.',
      yes: 'Confirm',
    );
    if (!ok) return;
  }
  s.sync.act(
    'students',
    'status',
    StudentsStatus(id: bytesOf(student), status: Int64(to)),
    what: 'Mark $name as ${studentStatus[to]!.toLowerCase()}',
    local: (l) => l.put('students', {'id': bytesOf(student), 'status': to, 'updated': DateTime.now().millisecondsSinceEpoch}),
  );
  done('$name is now ${studentStatus[to]!.toLowerCase()}.', offline: !s.sync.online);
}

Future<void> moveStudent(BuildContext context, String student, String name, String? from) async {
  final s = School.of(context);
  final choices = [
    for (final c in classChoices(s.db))
      if (c.$1 != from) c,
  ];
  final to = await openSheet<String>(
    context,
    title: from == null ? 'Place $name in' : 'Move $name to',
    builder: (c) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (from != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text('Now in ${streamName(s.db, from)}. Their marks and attendance stay with them.', style: Ex.text(size: 14, color: kMuted)),
          ),
        for (final ch in choices) Item(icon: Icons.groups_outlined, title: ch.$2.split(' · ').first, meta: ch.$2.split(' · ').last, onTap: () => Navigator.of(c).pop(ch.$1)),
      ],
    ),
  );
  if (to == null) return;
  final now = DateTime.now().millisecondsSinceEpoch;
  final where = streamName(s.db, to);
  if (from == null) {
    s.sync.act(
      'placements',
      'place',
      PlacementsPlace(stream: bytesOf(to), student: bytesOf(student)),
      what: 'Place $name in $where',
      local: (l) => l.put('placements', {'stream': bytesOf(to), 'student': bytesOf(student), 'joined': now}),
    );
  } else {
    s.sync.act(
      'placements',
      'move',
      PlacementsMove(student: bytesOf(student), from: bytesOf(from), to: bytesOf(to)),
      what: 'Move $name from ${streamName(s.db, from)} to $where',
      local: (l) {
        l.put('placements', {'stream': bytesOf(from), 'student': bytesOf(student), 'left': now});
        l.put('placements', {'stream': bytesOf(to), 'student': bytesOf(student), 'joined': now, 'left': null});
      },
    );
  }
  done('$name is now in $where.', offline: !s.sync.online);
}

/// A guardian row: edit the relationship and what they may do, or unlink them from this student.
Future<void> editGuardian(BuildContext context, String student, String name, Map<String, Object?> g, {required bool canFlags, required bool canUnlink}) async {
  final who = g['name'] as String;
  final pick = canFlags && canUnlink
      ? await pickOne<int>(
          context,
          title: who,
          options: [(0, 'Edit relationship and permissions', 'Main contact, pays fees, may collect'), (1, 'Remove as guardian', 'They no longer see $name in their app')],
        )
      : (canFlags ? 0 : 1);
  if (pick == null || !context.mounted) return;
  final s = School.of(context);
  final key = {'student': bytesOf(student), 'user': g['user']};
  if (pick == 1) {
    final ok = await confirm(
      context,
      title: 'Remove $who as a guardian of $name?',
      body: 'They stop seeing $name in their app. Payments they made stay on record.',
      yes: 'Remove',
      danger: true,
    );
    if (!ok || !context.mounted) return;
    s.sync.act(
      'guardians',
      'unlink',
      GuardiansUnlink(student: bytesOf(student), user: g['user'] as List<int>),
      what: 'Remove $who as a guardian of $name',
      local: (l) => l.remove('guardians', key),
    );
    done('$who is no longer a guardian of $name.', offline: !s.sync.online);
    return;
  }
  await openForm(
    context,
    title: '$who for $name',
    submit: 'Save',
    fields: [
      FieldSpec(
        'kind',
        'Relationship',
        type: FieldType.select,
        required: true,
        value: '${g['kind'] ?? 0}',
        options: [for (final e in guardianKinds.entries) ('${e.key}', e.value)],
      ),
      FieldSpec('primary', 'Main contact', type: FieldType.checkbox, value: g['primary'] == 1),
      FieldSpec('fees', 'Pays fees', type: FieldType.checkbox, value: g['fees'] == 1),
      FieldSpec('pickup', 'May collect the student', type: FieldType.checkbox, value: g['pickup'] == 1),
    ],
    onSubmit: (v) async {
      final kind = int.tryParse(v.text('kind') ?? '') ?? 0;
      final primary = v.flag('primary'), fees = v.flag('fees'), pickup = v.flag('pickup');
      final now = DateTime.now().millisecondsSinceEpoch;
      s.sync.act(
        'guardians',
        'flags',
        GuardiansFlags(student: bytesOf(student), user: g['user'] as List<int>, kind: Int64(kind), primary: primary, fees: fees, pickup: pickup),
        what: 'Edit $who as a guardian of $name',
        local: (l) {
          // one main contact: the engine clears the others too
          if (primary) {
            for (final o in s.db.select('SELECT user FROM guardians WHERE student = ? AND "primary" = 1 AND user <> ?', [bytesOf(student), g['user']])) {
              l.put('guardians', {'student': bytesOf(student), 'user': o['user'], 'primary': 0, 'updated': now});
            }
          }
          l.put('guardians', {...key, 'kind': kind, 'primary': primary ? 1 : 0, 'fees': fees ? 1 : 0, 'pickup': pickup ? 1 : 0, 'updated': now});
        },
      );
      done('Saved.', offline: !s.sync.online);
    },
  );
}

/// An official number: change it (curriculum numbers only) or remove it.
Future<void> editNumber(BuildContext context, String student, String name, Map<String, Object?> i, CurriculumNumber? cn, {required bool canRemove}) async {
  final s = School.of(context);
  final label = cn?.label ?? schemeLabel(s.db, i['scheme'] as String);
  final pick = cn != null && canRemove
      ? await pickOne<int>(context, title: label, options: [(0, 'Change the number', null), (1, 'Remove the number', null)])
      : (cn != null ? 0 : 1);
  if (pick == null || !context.mounted) return;
  if (pick == 0) return addNumberTo(context, student, name, cn!, edit: true, value: i['value'] as String);
  final ok = await confirm(
    context,
    title: 'Remove $name\'s ${label.toLowerCase()}?',
    body: '${i['value']} is taken off their record. You can add it again later.',
    yes: 'Remove',
    danger: true,
  );
  if (!ok || !context.mounted) return;
  s.sync.act(
    'identifiers',
    'remove',
    IdentifiersRemove(student: bytesOf(student), scheme: i['scheme'] as String),
    what: 'Remove $name\'s ${label.toLowerCase()}',
    local: (l) => l.remove('identifiers', {'student': bytesOf(student), 'scheme': i['scheme']}),
  );
  done('${label[0].toUpperCase()}${label.substring(1)} removed.', offline: !s.sync.online);
}

/// Takes the student out of a class without placing them in another.
Future<void> endClass(BuildContext context, String student, String name, String stream) async {
  final s = School.of(context);
  final where = streamName(s.db, stream);
  final ok = await confirm(
    context,
    title: 'Take $name out of $where?',
    body: 'They leave the class list. Their marks and attendance stay with them.',
    yes: 'Remove',
    danger: true,
  );
  if (!ok || !context.mounted) return;
  s.sync.act(
    'placements',
    'end',
    PlacementsEnd(stream: bytesOf(stream), student: bytesOf(student)),
    what: 'Take $name out of $where',
    local: (l) => l.put('placements', {'stream': bytesOf(stream), 'student': bytesOf(student), 'left': DateTime.now().millisecondsSinceEpoch}),
  );
  done('$name is no longer in $where.', offline: !s.sync.online);
}

/// Deletes a wrong admission. The engine refuses once the student has results, invoices, payments,
/// reports or incidents, so the same check runs here first and explains instead.
Future<void> deleteWrongAdmission(BuildContext context, String student, String name, List<Map<String, Object?>> places, List<Map<String, Object?>> guardians, List<Map<String, Object?>> ids) async {
  final s = School.of(context);
  final records = studentRecords(s.db, student);
  if (records.isNotEmpty) {
    await inform(
      context,
      title: '$name can\'t be deleted',
      body: 'Only a wrong admission with no records can be deleted, and $name has ${records.join(', ')}. To take them off the lists, change their status to Left instead.',
    );
    return;
  }
  final ok = await confirmDelete(
    context,
    name: name,
    title: 'Delete $name?',
    body: 'This removes the admission with their classes, guardians, numbers and attendance. It can\'t be undone.',
    yes: 'Delete',
    typed: guardians.isNotEmpty || places.isNotEmpty,
  );
  if (!ok || !context.mounted) return;
  s.sync.act(
    'students',
    'delete',
    StudentsDelete(id: bytesOf(student)),
    what: 'Delete $name',
    local: (l) {
      for (final p in places) {
        l.remove('placements', {'stream': p['stream'], 'student': bytesOf(student)});
      }
      for (final g in guardians) {
        l.remove('guardians', {'student': bytesOf(student), 'user': g['user']});
      }
      for (final i in ids) {
        l.remove('identifiers', {'student': bytesOf(student), 'scheme': i['scheme']});
      }
      l.remove('students', {'id': bytesOf(student)});
    },
  );
  done('$name deleted.', offline: !s.sync.online);
  if (context.mounted) Navigator.of(context).maybePop();
}

Future<void> addGuardianPage(BuildContext context, String student, String name) => go(context, GuardianInvitePage(student: student, studentName: name));

Future<void> addNumberTo(BuildContext context, String student, String name, CurriculumNumber cn, {bool edit = false, String? value}) async {
  final s = School.of(context);
  final scheme = cn.scheme;
  await openForm(
    context,
    title: '${cn.label} for $name',
    submit: 'Save',
    fields: [FieldSpec('value', cn.label, type: cn.numeric ? FieldType.number : FieldType.text, required: true, max: 40, value: value)],
    onSubmit: (v) async {
      if (cn.check(v.text('value') ?? '') case final bad?) throw ApiError(0, 'bad_args', bad);
      if (s.db.count('SELECT count(*) FROM identifiers WHERE scheme = ? AND value = ? AND student <> ?', [scheme, v.text('value'), bytesOf(student)]) > 0) {
        throw ApiError(0, 'identifier_taken', 'Another student already has ${cn.label.toLowerCase()} ${v.text('value')}.');
      }
      s.sync.act(
        'identifiers',
        edit ? 'edit' : 'add',
        edit
            ? IdentifiersEdit(student: bytesOf(student), scheme: scheme, value: v.text('value'))
            : IdentifiersAdd(student: bytesOf(student), scheme: scheme, value: v.text('value')),
        what: '${edit ? 'Change' : 'Add'} $name\'s ${cn.label.toLowerCase()}',
        local: (l) => l.put('identifiers', {'student': bytesOf(student), 'scheme': scheme, 'value': v.text('value'), 'created': DateTime.now().millisecondsSinceEpoch}),
      );
      done('${cn.label} saved.', offline: !s.sync.online);
    },
  );
}
