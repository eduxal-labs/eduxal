// What a student's scanned paper still lacks, in plain words. The rule is the school's (school/src/marking/paper.ts, `lacks`): pages whose codes
// say how long the paper is (layout 2 and later) are marked only when every page and question is here; this says what is not, so a row can
// show it and a missing page can be scanned.

import 'dart:convert';

import 'compose.dart' show Pinned;

class PaperState {
  const PaperState({required this.known, this.pages = const [], this.questions = const [], this.unnamed = 0, this.of = 0});

  /// The page codes say how long the paper is.
  final bool known;

  /// Pages of the paper not scanned (from 1).
  final List<int> pages;

  /// Numbers (from 1, in paper order) of questions whose code was not on the pages, when the pinned list says which they are.
  final List<int> questions;

  /// Questions missing that cannot be named (no pinned list).
  final int unnamed;
  final int of;

  bool get complete => !known || (pages.isEmpty && questions.isEmpty && unnamed == 0);

  /// "Page 2 of 3 is missing", "Pages 2 and 3 of 5 are missing", "Question 4 is missing", or null when nothing is.
  String? get message {
    if (complete) return null;
    if (pages.isNotEmpty) return '${pages.length == 1 ? 'Page' : 'Pages'} ${_list(pages)} of $of ${pages.length == 1 ? 'is' : 'are'} missing';
    if (questions.isNotEmpty) return '${questions.length == 1 ? 'Question' : 'Questions'} ${_list(questions)} ${questions.length == 1 ? 'is' : 'are'} missing';
    return unnamed == 1 ? 'A question is missing' : '$unnamed questions are missing';
  }
}

String _list(List<int> xs) => xs.length == 1 ? '${xs.first}' : '${xs.take(xs.length - 1).join(', ')} and ${xs.last}';

/// [sheets] are the student's `sheets` rows for the work (page, pages, questions, cuts, status); [pin] their pinned questions, when there are any.
PaperState paperState(Iterable<Map<String, Object?>> sheets, {List<Pinned>? pin}) {
  // As the school counts them (paper.ts, assemble): a page being read is not one yet, nor one that could not be cut. Pages the school could
  // not place belong to no student, so they are not in a student's rows.
  final here = [for (final h in sheets) if (h['status'] != 0 && h['cuts'] != null && h['page'] != null) h];
  final told = here.where((h) => h['pages'] != null).firstOrNull;
  if (told == null) return const PaperState(known: false);
  final total = told['pages'] as int;
  final have = {for (final h in here) h['page'] as int};
  final pages = [for (var n = 1; n <= total; n++) if (!have.contains(n)) n];
  if (pages.isNotEmpty) return PaperState(known: true, pages: pages, of: total);
  final seen = <String>{};
  for (final h in here) {
    for (final c in (jsonDecode(h['cuts'] as String) as List).cast<List>()) {
      if (c.first != null) seen.add('${c.first}');
    }
  }
  final want = (told['questions'] as int?) ?? 0;
  if (seen.length >= want) return PaperState(known: true, of: total);
  final named = pin == null ? <int>[] : [for (final (i, q) in pin.indexed) if (!seen.contains(q.question)) i + 1];
  // A pinned list that does not match the paper (an older paper, another choice) is not used to name what is missing.
  if (named.isNotEmpty && named.length == want - seen.length) return PaperState(known: true, questions: named, of: total);
  return PaperState(known: true, unnamed: want - seen.length, of: total);
}
