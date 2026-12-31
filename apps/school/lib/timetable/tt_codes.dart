// The short codes of a timetable, made in this one place and used by every printed sheet and every small box on the screen: a code for each subject
// (KISW, ENG, MATH), each class (F4B, G10) and each teacher (their initials), and the two letters of a day (Mo, Tu). The data has no codes of its own
// (a teacher's licence number is theirs, not the school's, and is never used), so they are made here, and every code is unique in the school: two
// subjects, classes or teachers never share one. They do not depend on what is on a page, so a code means the same on every sheet.

import 'tt_data.dart';

/// Codes for the subjects most schools teach; a name not in the list gets one made from its letters.
const _known = <String, String>{
  'mathematics': 'MATH',
  'maths': 'MATH',
  'math': 'MATH',
  'english': 'ENG',
  'kiswahili': 'KISW',
  'swahili': 'KISW',
  'biology': 'BIO',
  'chemistry': 'CHEM',
  'physics': 'PHY',
  'history': 'HST',
  'geography': 'GEO',
  'business studies': 'BST',
  'business': 'BUS',
  'computer studies': 'COMP',
  'computer science': 'COMP',
  'computer': 'COMP',
  'arabic': 'ARB',
  'french': 'FRE',
  'german': 'GER',
  'agriculture': 'AGR',
  'music': 'MUS',
  'art': 'ART',
  'art and design': 'ART',
  'home science': 'HSC',
  'physical education': 'PE',
  'christian religious education': 'CRE',
  'islamic religious education': 'IRE',
  'hindu religious education': 'HRE',
  'religious education': 'RE',
  'social studies': 'SST',
  'science': 'SCI',
  'integrated science': 'ISC',
  'life skills': 'LS',
  'literacy': 'LIT',
  'numeracy': 'NUM',
  'literature': 'LITR',
  'drama': 'DRA',
};

const _stop = {'and', 'of', 'the', 'to', 'in', 'for', '&'};
const _titles = {'mr', 'mrs', 'ms', 'miss', 'dr', 'prof', 'sir', 'madam', 'mx', 'rev', 'fr'};

String _letters(String s) => s.replaceAll(RegExp(r'[^A-Za-z0-9]'), '');

List<String> _words(String s) => [
  for (final w in s.split(RegExp(r'[^A-Za-z0-9]+')))
    if (w.isNotEmpty) w,
];

/// Gives each key a code from its candidates, in order, never one that is used: the first free candidate, else the last with a number.
Map<K, String> _unique<K>(List<K> keys, List<String> Function(K) candidates) {
  final used = <String>{};
  final out = <K, String>{};
  for (final k in keys) {
    final list = candidates(k).where((c) => c.isNotEmpty).toList();
    if (list.isEmpty) list.add('X');
    var pick = list.firstWhere((c) => !used.contains(c), orElse: () => '');
    if (pick.isEmpty) {
      var n = 2;
      final base = list.last;
      while (used.contains('$base$n')) {
        n++;
      }
      pick = '$base$n';
    }
    used.add(pick);
    out[k] = pick;
  }
  return out;
}

List<String> _subjectCandidates(String name) {
  final key = _words(name).map((w) => w.toLowerCase()).join(' ');
  final out = <String>[if (_known[key] != null) _known[key]!];
  final words = [
    for (final w in _words(name))
      if (!_stop.contains(w.toLowerCase())) w,
  ];
  if (words.isEmpty) return out;
  if (words.length == 1) {
    final w = words.first.toUpperCase();
    for (var n = _min(4, w.length); n <= w.length && n <= 6; n++) {
      out.add(w.substring(0, n));
    }
    out.add(w.length > 4 ? w.substring(0, 4) : w);
  } else {
    final initials = words.map((w) => w[0].toUpperCase()).join();
    final first = words.first.toUpperCase();
    out.add(initials.length > 4 ? initials.substring(0, 4) : initials);
    final rest = words.skip(1).map((w) => w[0].toUpperCase()).join();
    for (var n = 2; n <= 4 && n <= first.length; n++) {
      out.add(first.substring(0, n) + rest);
    }
  }
  return out;
}

int _min(int a, int b) => a < b ? a : b;

String _gradeCode(String gradeName) {
  final digits = RegExp(r'\d+').firstMatch(gradeName)?.group(0);
  final words = _words(gradeName.replaceAll(RegExp(r'\d+'), ' '));
  if (digits != null) return '${words.isEmpty ? '' : words.first[0].toUpperCase()}$digits';
  if (words.isEmpty) return '';
  return words.length == 1 ? words.first.substring(0, _min(2, words.first.length)).toUpperCase() : words.map((w) => w[0].toUpperCase()).join();
}

List<String> _teacherCandidates(String name) {
  final parts = [
    for (final w in _words(name))
      if (!_titles.contains(w.toLowerCase())) w,
  ];
  if (parts.isEmpty) return ['XX'];
  if (parts.length == 1) {
    final w = parts.first.toUpperCase();
    return [for (var n = _min(2, w.length); n <= _min(4, w.length); n++) w.substring(0, n)];
  }
  final initials = parts.map((w) => w[0].toUpperCase()).toList();
  final first = initials.take(parts.length - 1).join();
  final last = parts.last.toUpperCase();
  final out = <String>[];
  // "TO", then "TOD", "TODH" (more of the family name), then more of the first name too
  for (var n = 1; n <= _min(3, last.length); n++) {
    out.add(first + last.substring(0, n));
  }
  final f = parts.first.toUpperCase();
  for (var n = 2; n <= _min(3, f.length); n++) {
    out.add(f.substring(0, n) + last.substring(0, _min(2, last.length)));
  }
  return out.map((c) => c.length > 4 ? c.substring(0, 4) : c).toList();
}

/// Every code of a timetable's school.
class TtCodes {
  TtCodes._(this._subject, this._stream, this._teacher, this._book);

  final Map<String, String> _subject;
  final Map<String, String> _stream;
  final Map<String, String> _teacher;
  final TtBook _book;

  factory TtCodes.of(TtBook b) {
    // one code for a subject's NAME (Mathematics of every grade shares MATH); distinct names get distinct codes
    final names = {for (final n in b.subjectNames.values) n.trim().toLowerCase(): n.trim()};
    final order = names.keys.toList()..sort();
    final byName = _unique<String>(order, (k) => _subjectCandidates(names[k]!));
    final subject = {for (final e in b.subjectNames.entries) e.key: byName[e.value.trim().toLowerCase()] ?? 'X'};
    final streamIds = b.streams.keys.toList()
      ..sort((a, c) {
        final x = b.streams[a]!, y = b.streams[c]!;
        return x.gradePosition != y.gradePosition ? x.gradePosition.compareTo(y.gradePosition) : (x.name != y.name ? x.name.compareTo(y.name) : a.compareTo(c));
      });
    final perGrade = <String, int>{};
    for (final id in streamIds) {
      final g = b.streams[id]!.grade;
      perGrade[g] = (perGrade[g] ?? 0) + 1;
    }
    final stream = _unique<String>(streamIds, (id) {
      final s = b.streams[id]!;
      final g = _gradeCode(s.gradeName);
      final n = _letters(s.name).toUpperCase();
      if (n.isEmpty) return [g.isEmpty ? 'C' : g];
      if (perGrade[s.grade] == 1 && g.isNotEmpty) return [g, '$g${n[0]}', if (n.length > 1) '$g${n.substring(0, 2)}'];
      return [for (var k = 1; k <= _min(3, n.length); k++) '$g${n.substring(0, k)}'];
    });
    final teacherIds = b.teacherNames.keys.toList()
      ..sort((a, c) {
        final r = b.teacherNames[a]!.toLowerCase().compareTo(b.teacherNames[c]!.toLowerCase());
        return r != 0 ? r : a.compareTo(c);
      });
    final teacher = _unique<String>(teacherIds, (id) => _teacherCandidates(b.teacherNames[id]!));
    return TtCodes._(subject, stream, teacher, b);
  }

  String subject(String id) => _subject[id] ?? 'X';
  String stream(String id) => _stream[id] ?? 'X';
  String teacher(String id) => _teacher[id] ?? 'X';

  /// Codes of several, without repeats, in the order given: ["PHY", "HST"].
  List<String> subjects(Iterable<String> ids) => {for (final i in ids) subject(i)}.toList();
  List<String> streams(Iterable<String> ids) => {for (final i in ids) stream(i)}.toList();
  List<String> teachers(Iterable<String> ids) => {for (final i in ids) teacher(i)}.toList();

  /// The two letters of a day: Mo, Tu, We, Th, Fr, Sa, Su.
  static String day(int weekday) => const ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su'][(weekday - 1).clamp(0, 6)];

  /// What the codes in use stand for, for the key under a table: (code, name), one for each, in order of the code.
  List<(String, String)> keyOfSubjects(Iterable<String> ids) {
    final seen = <String, String>{};
    for (final i in ids) {
      seen.putIfAbsent(subject(i), () => _book.subjectName(i));
    }
    return _sorted(seen);
  }

  List<(String, String)> keyOfTeachers(Iterable<String> ids) {
    final seen = <String, String>{};
    for (final i in ids) {
      seen.putIfAbsent(teacher(i), () => _book.teacherName(i));
    }
    return _sorted(seen);
  }

  List<(String, String)> keyOfStreams(Iterable<String> ids) {
    final seen = <String, String>{};
    for (final i in ids) {
      seen.putIfAbsent(stream(i), () => _book.streamLabel(i));
    }
    return _sorted(seen);
  }

  static List<(String, String)> _sorted(Map<String, String> m) => [for (final k in (m.keys.toList()..sort())) (k, m[k]!)];
}
