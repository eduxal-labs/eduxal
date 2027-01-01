// Changing years and terms: rename a year, change a term's dates, add a term to a year, delete either. Every change is made on this device at once and sent to the school,
// which checks it again (terms never overlap; a term that exams, fees, timetables or report cards use stays).

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import '../../data/ids.dart';
import '../../data/term_words.dart';
import '../../proto/actions.pb.dart';
import '../../screens/children_data.dart' show Term;
import '../../screens/grades_class.dart' show deleteTerm, termUses;
import '../../screens/office_b_common.dart' show inform;
import '../../ui/kit.dart';
import '../../ui/scope.dart';
import 'calendar_math.dart';
import 'years_data.dart';

const _day = 86400000;

/// A year's name, changed. The names kept on its terms for the apps that read them follow.
Future<void> renameYear(BuildContext context, YearRow y) async {
  final s = School.of(context);
  await openForm(
    context,
    title: 'Rename ${y.name}',
    intro: 'Only the name changes: the dates, and the year number ${y.number} that fees, classes and exams use, stay.',
    submit: 'Save',
    fields: [FieldSpec('name', 'Name', required: true, value: y.name, max: 40)],
    onSubmit: (v) async {
      final name = v.text('name')!;
      if (name == y.name) return;
      if (readYears(s.db).any((o) => o.id != y.id && o.name == name)) throw ApiError(0, 'bad_args', 'There is already a year called $name.');
      s.sync.act(
        'terms',
        'year_edit',
        TermsYearEdit(id: bytesOf(y.id), name: name),
        what: 'Rename the year ${y.name} to $name',
        local: (l) {
          final now = DateTime.now().millisecondsSinceEpoch;
          l.put('years', {'id': bytesOf(y.id), 'name': name, 'updated': now});
          for (final t in y.terms) {
            l.put('terms', {'id': bytesOf(t.id), 'name': termTitle(t.number, name)});
          }
        },
      );
      done('Year renamed.', offline: !s.sync.online);
    },
  );
}

/// A term's dates.
Future<void> editTermDates(BuildContext context, YearTerm t) async {
  final s = School.of(context);
  await openForm(
    context,
    title: 'Dates of ${t.word}',
    intro: '${t.year.name}. Terms never overlap, and follow each other in order.',
    submit: 'Save',
    fields: [
      FieldSpec('starts', 'Starts', type: FieldType.date, required: true, value: t.starts),
      FieldSpec('ends', 'Ends', type: FieldType.date, required: true, value: t.ends),
    ],
    onSubmit: (v) async {
      final starts = v.ms('starts')!;
      var ends = v.ms('ends')!;
      // a day chosen stands for its whole day, as when the term was made
      if (ends != t.ends) ends += _day - 1;
      final bad = termProblem(readYears(s.db), skip: t.id, yearNumber: t.year.number, number: t.number, starts: starts, ends: ends);
      if (bad != null) throw ApiError(0, 'bad_args', bad);
      if (starts == t.starts && ends == t.ends) return;
      s.sync.act(
        'terms',
        'edit',
        TermsEdit(id: bytesOf(t.id), starts: Int64(starts), ends: Int64(ends)),
        what: 'Change the dates of ${t.title}',
        local: (l) => l.put('terms', {'id': bytesOf(t.id), 'starts': starts, 'ends': ends}),
      );
      done('Dates saved.', offline: !s.sync.online);
    },
  );
}

/// A term a year lacks: the first number it has not got, after its last term and the holiday the calendar gives.
Future<void> addTerm(BuildContext context, YearRow y) async {
  final s = School.of(context);
  final have = {for (final t in y.terms) t.number};
  final number = [for (var n = 1; n <= mostTerms; n++) if (!have.contains(n)) n].firstOrNull;
  if (number == null) return toast('A year has at most $mostTerms terms.', bad: true);
  final cal = readCalendar(s.db).calendar;
  final prev = y.terms.where((t) => t.number < number).lastOrNull;
  final plan = cal.plan.where((p) => p.number == number - 1).firstOrNull;
  final first = prev == null
      ? DateTime.fromMillisecondsSinceEpoch(y.starts)
      : addSpan(DateTime.fromMillisecondsSinceEpoch(prev.ends + 1), plan?.gap ?? 4, plan?.gapUnit ?? Unit.weeks);
  final mine = cal.plan.where((p) => p.number == number).firstOrNull;
  final last = DateTime.fromMillisecondsSinceEpoch(addSpan(DateTime(first.year, first.month, first.day), mine?.length ?? 10, mine?.unit ?? Unit.weeks).millisecondsSinceEpoch - _day);
  await openForm(
    context,
    title: 'Add ${termWord(number)} to ${y.name}',
    submit: 'Add',
    fields: [
      FieldSpec('starts', 'Starts', type: FieldType.date, required: true, value: DateTime(first.year, first.month, first.day).millisecondsSinceEpoch),
      FieldSpec('ends', 'Ends', type: FieldType.date, required: true, value: DateTime(last.year, last.month, last.day).millisecondsSinceEpoch),
    ],
    onSubmit: (v) async {
      final starts = v.ms('starts')!, ends = v.ms('ends')! + _day - 1;
      final bad = termProblem(readYears(s.db), yearNumber: y.number, number: number, starts: starts, ends: ends);
      if (bad != null) throw ApiError(0, 'bad_args', bad);
      final id = newId();
      final now = DateTime.now().millisecondsSinceEpoch;
      s.sync.act(
        'terms',
        'add',
        TermsAdd(id: id, year: bytesOf(y.id), number: Int64(number), starts: Int64(starts), ends: Int64(ends)),
        what: 'Add ${termTitle(number, y.name)}',
        local: (l) {
          l.put('terms', {'id': id, 'year': y.number, 'number': number, 'name': termTitle(number, y.name), 'starts': starts, 'ends': ends, 'created': now, 'academic': bytesOf(y.id)});
          l.put('years', {'id': bytesOf(y.id), 'starts': y.starts < starts ? y.starts : starts, 'ends': y.ends > ends ? y.ends : ends, 'updated': now});
        },
      );
      done('${termWord(number)} added.', offline: !s.sync.online);
    },
  );
}

/// A year with its terms: deleted unless exams, fee structures, timetables or report cards use one of its terms. True when it went.
Future<bool> deleteYear(BuildContext context, YearRow y) async {
  final s = School.of(context);
  final used = [
    for (final t in y.terms)
      if (termUses(s.db, t.id) case final u when u.isNotEmpty) '${t.word} has ${u.join(', ')}',
  ];
  if (used.isNotEmpty) {
    await inform(
      context,
      title: "${y.name} can't be deleted",
      body: '${used.join('. ')}. Records like these stay with their term, so the year stays too. You can still change its name and the dates of its terms.',
      ok: 'Close',
    );
    return false;
  }
  final ok = await confirm(
    context,
    title: 'Delete ${y.name} for good?',
    body: y.terms.isEmpty ? 'This cannot be undone.' : 'Its ${plural(y.terms.length, 'term')} go with it. Nothing is kept by them yet. This cannot be undone.',
    yes: 'Delete',
    danger: true,
  );
  if (!ok || !context.mounted) return false;
  s.sync.act(
    'terms',
    'year_delete',
    TermsYearDelete(id: bytesOf(y.id)),
    what: 'Delete the year ${y.name}',
    local: (l) {
      for (final t in y.terms) {
        l.remove('terms', {'id': bytesOf(t.id)});
      }
      l.remove('years', {'id': bytesOf(y.id)});
    },
  );
  done('${y.name} deleted.', offline: !s.sync.online);
  return true;
}

/// Deletes one term (the page that holds the question is the old one's: it says what keeps a term and asks first).
Future<bool> deleteOneTerm(BuildContext context, YearTerm t) => deleteTerm(context, Term(t.id, t.title, t.starts, t.ends));
