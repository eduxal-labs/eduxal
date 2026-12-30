// Marked answers as the school's engine stores them (services: school/docs/protocol.md "Marking").

import 'dart:convert';

import 'db.dart';
import 'ids.dart';

/// Pictures of an answer, cut from the scanned pages: "sheet/n", in reading order.
List<String> cutsOf(Rec answer) => [
  for (final c in answer['cuts'] == null ? const [] : jsonDecode(answer['cuts'] as String) as List) '$c',
];

/// How sure the AI was of each marking point, 0 to 100, in the order of the parts and their points.
List<int> pointsOf(Rec answer) => [
  for (final p in answer['points'] == null ? const [] : jsonDecode(answer['points'] as String) as List) (p as num).round(),
];

/// Why the AI wants a person to look (answers.unsure).
String whyUnsure(int? code) => switch (code) {
  1 => 'It is a close call whether one of the marking points is there.',
  2 => 'The marking points and the answer as a whole do not agree.',
  3 => 'The handwriting is hard to read.',
  4 => 'More than one option looks chosen.',
  _ => 'The AI was not confident about this answer.',
};

/// How the student went about the answer, when it did not look confident (answers.manner). For teachers only.
String? lookedLike(int? manner) => switch (manner) {
  2 => 'Looks hesitant',
  3 => 'Looks like a guess',
  4 => 'Looks like the student did not know',
  _ => null,
};

/// Questions a student should do again, the longest ago first: the latest answer did not look confident,
/// whatever mark it got, and is at least a day old. A confident answer settles a question.
List<String> toRedo(Db db, String student, {DateTime? now}) {
  final latest = {for (final r in db.select('SELECT question, manner, updated FROM answers WHERE student = ? ORDER BY updated', [bytesOf(student)])) hexOf(r['question']): r};
  final before = (now ?? DateTime.now()).subtract(const Duration(days: 1)).millisecondsSinceEpoch;
  final open = latest.entries.where((e) => ((e.value['manner'] as int?) ?? 0) > 1 && (e.value['updated'] as int) < before).toList()
    ..sort((a, b) => (a.value['updated'] as int).compareTo(b.value['updated'] as int));
  return [for (final e in open) e.key];
}

/// The answers to a piece of work with the student's name, student by student, in the order they are
/// on the paper. `unsure`: only those the AI was unsure about.
List<Rec> answerRows(Db db, String item, {Object? student, bool unsure = false}) {
  final rows = db.select(
    '''SELECT a.*, s.name FROM answers a LEFT JOIN students s ON s.id = a.student
       WHERE a.item = ?${student == null ? '' : ' AND a.student = ?'}${unsure ? ' AND a.unsure IS NOT NULL' : ''} ORDER BY s.name, a.student, a.question''',
    [bytesOf(item), ?student],
  );
  final page = {for (final h in db.select('SELECT id, page FROM sheets WHERE item = ?', [bytesOf(item)])) hexOf(h['id']): (h['page'] as int?) ?? 0};
  int at(Rec r) {
    final c = cutsOf(r).firstOrNull?.split('/');
    return c == null || c.length != 2 ? 1 << 20 : (page[c[0]] ?? 0) * 1000 + (int.tryParse(c[1]) ?? 0);
  }

  final place = {for (final r in rows) r: at(r)};
  final order = {for (final (i, r) in rows.indexed) r: i};
  return rows.toList()..sort((x, y) {
    final names = '${x['name']}'.compareTo('${y['name']}');
    if (names != 0) return names;
    final kids = hexOf(x['student']).compareTo(hexOf(y['student']));
    if (kids != 0) return kids;
    final places = place[x]!.compareTo(place[y]!);
    return places != 0 ? places : order[x]!.compareTo(order[y]!);
  });
}

/// sheets.status
abstract final class SheetIs {
  static const reading = 0;
  static const read = 1;
  static const marked = 2;
  static const problem = 3;
}

/// A page the school scanned that needs a person (sheets.problem).
abstract final class SheetProblem {
  static const unreadable = 1;
  static const noCode = 2;
  static const questionMissing = 3;
  static const otherStudent = 4;
  static const notYours = 5;
  static const unknown = 6;
  static const markingFailed = 7;
  static const duplicate = 8;
  static const otherWork = 9;
  static const compact = 10;
  static const oldPaper = 11;

  static String words(int? code) => switch (code) {
    unreadable => 'This page could not be read. Scan it again, flat and in good light.',
    noCode => 'The QR code at the top of the page could not be read (on older papers it is at the bottom). Scan the page again, flat and in good light.',
    questionMissing => 'A question\'s code is covered or did not print, so that question is not marked.',
    otherStudent => 'The code on the page is another student\'s.',
    notYours => 'This is a paper from a class or subject you may not scan for, so it was not put with its work.',
    unknown => 'The code is not from a paper of this school.',
    markingFailed => 'Marking did not go through.',
    duplicate => 'This page is in the scan twice. The first one is used.',
    otherWork => 'This page is from another assessment or homework, not this one. Scan it under its own work.',
    compact => 'This is a compact paper. It has no answer spaces, so there is nothing to scan: its answers are in exercise books.',
    oldPaper => 'This page is from an earlier paper. The questions were changed after it was printed, so it is not marked. Print the new paper and scan that.',
    _ => 'This page needs a look.',
  };
}
