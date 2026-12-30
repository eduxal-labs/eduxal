// Edit and delete one piece of teaching work (an assessment or an assignment), shared by the
// subject page, the class page and the scores page. The engine refuses to delete work that has
// results ('has_results'), so the app refuses first and says why. Deleting an assignment also
// drops what it covered (coverage rows).

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import '../data/access.dart';
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'classes_data.dart' show patch;
import 'office_b_common.dart' show inform;

/// The work row, whether it is an assignment, and the places it sits in (subject, class, grade).
({Map<String, Object?> row, bool homework, List<Place> chain})? _work(SchoolCtx s, String id) {
  final key = bytesOf(id);
  var row = s.db.first('SELECT * FROM assessments WHERE id = ?', [key]);
  var homework = false;
  if (row == null) {
    row = s.db.first('SELECT * FROM homeworks WHERE id = ?', [key]);
    homework = true;
  }
  if (row == null) return null;
  final al = s.db.first('SELECT a.subject, a.stream, st.grade FROM allocations a LEFT JOIN streams st ON st.id = a.stream WHERE a.id = ?', [row['allocation']]);
  final chain = <Place>[
    if (al?['subject'] != null) (scope: Scope.subject, object: hexOf(al!['subject'])),
    if (al?['stream'] != null) (scope: Scope.stream, object: hexOf(al!['stream'])),
    if (al?['grade'] != null) (scope: Scope.grade, object: hexOf(al!['grade'])),
  ];
  return (row: row, homework: homework, chain: chain);
}

bool canEditWork(SchoolCtx s, String id) {
  final w = _work(s, id);
  return w != null && s.access.can(w.homework ? 'homeworks' : 'assessments', 'edit', w.chain);
}

bool canDeleteWork(SchoolCtx s, String id) {
  final w = _work(s, id);
  return w != null && s.access.can(w.homework ? 'homeworks' : 'assessments', 'delete', w.chain);
}

/// Title, marks, duration and due date.
Future<bool> editWork(BuildContext context, String id) async {
  final s = School.of(context);
  final w = _work(s, id);
  if (w == null) return false;
  final r = w.row;
  final kind = w.homework ? 'assignment' : 'assessment';
  final got = s.db.count('SELECT count(*) FROM results WHERE item = ?', [r['id']]);
  final ok = await openForm(
    context,
    title: 'Edit the $kind',
    intro: got > 0 ? '${plural(got, 'result')} already in. Changing the marks keeps the scores as they are.' : null,
    submit: 'Save',
    fields: [
      FieldSpec('title', 'Title', required: true, value: (r['title'] as String?) ?? '', max: 120),
      FieldSpec('marks', 'Out of', type: FieldType.number, required: true, value: '${r['marks'] ?? ''}'),
      FieldSpec('minutes', 'Duration in minutes (optional)', type: FieldType.number, value: '${r['minutes'] ?? ''}'),
      FieldSpec('due', 'Due (optional)', type: FieldType.date, value: r['due'] as int?),
    ],
    onSubmit: (v) async {
      final title = (v.text('title') ?? '').trim();
      final marks = int.tryParse(v.text('marks') ?? '') ?? 0;
      final due = v.ms('due');
      final time = (v.text('minutes') ?? '').trim(), minutes = int.tryParse(time);
      if (time.isNotEmpty && (minutes == null || minutes < 1 || minutes > 600)) throw ApiError(0, 'bad_args', 'Duration must be between 1 and 600 minutes.');
      if (title.isEmpty) throw ApiError(0, 'bad_args', 'Give it a title.');
      if (marks < 1 || marks > 1000) throw ApiError(0, 'bad_args', 'Marks must be between 1 and 1000.');
      final dueOff = due == null && r['due'] != null, timeOff = minutes == null && r['minutes'] != null;
      final changes = {'title': title, 'marks': marks, 'due': due, 'minutes': minutes, 'updated': DateTime.now().millisecondsSinceEpoch};
      if (w.homework) {
        s.sync.act(
          'homeworks',
          'edit',
          HomeworksEdit(id: r['id'] as List<int>, title: title, marks: Int64(marks), due: due == null ? null : Int64(due), minutes: minutes == null ? null : Int64(minutes), clear_6: dueOff || timeOff ? [if (dueOff) Int64(4), if (timeOff) Int64(7)] : null),
          what: 'Edit the assignment $title',
          local: (l) => patch(l, s.db, 'homeworks', {'id': r['id']}, changes),
        );
      } else {
        s.sync.act(
          'assessments',
          'edit',
          AssessmentsEdit(id: r['id'] as List<int>, title: title, marks: Int64(marks), due: due == null ? null : Int64(due), minutes: minutes == null ? null : Int64(minutes), clear_5: dueOff || timeOff ? [if (dueOff) Int64(4), if (timeOff) Int64(6)] : null),
          what: 'Edit the assessment $title',
          local: (l) => patch(l, s.db, 'assessments', {'id': r['id']}, changes),
        );
      }
    },
  );
  if (ok) done('Saved.', offline: !s.sync.online);
  return ok;
}

/// Deletes work with no results yet; refuses with the reason otherwise. True when deleted.
Future<bool> deleteWork(BuildContext context, String id) async {
  final s = School.of(context);
  final w = _work(s, id);
  if (w == null) return false;
  final r = w.row;
  final kind = w.homework ? 'assignment' : 'assessment';
  final title = (r['title'] as String?) ?? 'this $kind';
  final got = s.db.count('SELECT count(*) FROM results WHERE item = ?', [r['id']]);
  if (got > 0) {
    await inform(
      context,
      title: 'This $kind cannot be deleted',
      body: '$title has ${plural(got, 'result')}. Work with results stays on students\' records. Remove the scores first if it was set by mistake.',
    );
    return false;
  }
  if (!await confirm(
    context,
    title: 'Delete $title?',
    body: w.homework ? 'The assignment and the topics it covers go. Students no longer see it.' : 'The assessment goes. Students no longer see it.',
    yes: 'Delete',
    danger: true,
  )) {
    return false;
  }
  deleteWorkNow(s, id);
  done('$title deleted.', offline: !s.sync.online);
  return true;
}

/// Why this work cannot be deleted by this person now; null when it can.
String? workDeleteProblem(SchoolCtx s, String id) {
  if (!canDeleteWork(s, id)) return 'you may not delete it';
  final n = s.db.count('SELECT count(*) FROM results WHERE item = ?', [bytesOf(id)]);
  return n > 0 ? 'has ${plural(n, 'result')}' : null;
}

/// Deletes an assignment or assessment on this device at once and sends it (the caller asked first, and checked [workDeleteProblem]).
void deleteWorkNow(SchoolCtx s, String id) {
  final w = _work(s, id);
  if (w == null) return;
  final r = w.row;
  final title = (r['title'] as String?) ?? 'this ${w.homework ? 'assignment' : 'assessment'}';
  if (w.homework) {
    s.sync.act(
      'homeworks',
      'delete',
      HomeworksDelete(id: r['id'] as List<int>),
      what: 'Delete the assignment $title',
      local: (l) {
        for (final c in s.db.select('SELECT * FROM coverage WHERE homework = ?', [r['id']])) {
          l.remove('coverage', c);
        }
        l.remove('homeworks', {'id': r['id']});
      },
    );
  } else {
    s.sync.act(
      'assessments',
      'delete',
      AssessmentsDelete(id: r['id'] as List<int>),
      what: 'Delete the assessment $title',
      local: (l) => l.remove('assessments', {'id': r['id']}),
    );
  }
}

/// ⋯ menu with Edit and a red Delete, shown only when the person may do one of them.
/// [onDeleted] runs after a delete (for example to leave a page about the work).
class WorkMenu extends StatelessWidget {
  const WorkMenu({super.key, required this.id, this.onEdited, this.onDeleted});
  final String id;
  final VoidCallback? onEdited;
  final VoidCallback? onDeleted;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final edit = canEditWork(s, id);
    final del = canDeleteWork(s, id);
    if (!edit && !del) return const SizedBox.shrink();
    return PopupMenuButton<String>(
      tooltip: 'More',
      icon: const Icon(LucideIcons.ellipsisVertical, size: 20),
      onSelected: (v) async {
        if (v == 'edit') {
          if (await editWork(context, id)) onEdited?.call();
        } else if (await deleteWork(context, id)) {
          onDeleted?.call();
        }
      },
      itemBuilder: (_) => [
        if (edit) const PopupMenuItem(value: 'edit', child: Text('Edit')),
        if (del)
          PopupMenuItem(
            value: 'delete',
            child: Text('Delete', style: Ex.text(size: 15, color: Ex.redInk)),
          ),
      ],
    );
  }
}
