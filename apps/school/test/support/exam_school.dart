// Made-up schools for the analysis tests and pictures: a small one (a grade of two classes) and a large one (1,500 students, 12 subjects, 9 exams).
// Marks come from a model of ability, subject, teacher, trend and noise, so the numbers look like a school's. Report cards are written the way
// the school's server writes them (a plain port of services school/src/derive.ts), so the sums can be checked against them.
// Nobody here is a real person: the names are made up from lists.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:eduxal_school/data/db.dart';

import 'dart:io';

import 'package:eduxal_core/eduxal_core.dart' show TokenStore;
import 'package:eduxal_school/data/access.dart';
import 'package:eduxal_school/data/catalogue.dart';
import 'package:eduxal_school/data/schema.dart';
import 'package:eduxal_school/data/user_store.dart';
import 'package:eduxal_school/sync/school.dart';
import 'package:eduxal_school/ui/scope.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'class_school.dart' show cid;

const _first = ['Amina', 'Brian', 'Cynthia', 'David', 'Esther', 'Felix', 'Grace', 'Hassan', 'Irene', 'Joseph', 'Faith', 'Kevin', 'Lucy', 'Mercy', 'Nelson', 'Olive', 'Peter', 'Rose', 'Samuel', 'Tabitha', 'Victor', 'Winnie', 'Yusuf', 'Zainab', 'Alex', 'Beatrice', 'Collins', 'Diana', 'Edwin', 'Fatuma'];
const _last = ['Otieno', 'Wanjiru', 'Mutua', 'Achieng', 'Kamau', 'Njeri', 'Omondi', 'Chebet', 'Mwangi', 'Akinyi', 'Kipchoge', 'Naliaka', 'Odhiambo', 'Wafula', 'Barasa', 'Karanja', 'Jeruto', 'Adhiambo', 'Maina', 'Cheruiyot', 'Atieno', 'Gitau', 'Hussein', 'Abdi', 'Sang', 'Ndung\'u'];
const subjectNames = ['Mathematics', 'English', 'Kiswahili', 'Integrated Science', 'Social Studies', 'Agriculture', 'Creative Arts', 'Pre-Technical Studies', 'Religious Education', 'Computer Science', 'Business Studies', 'Music'];
const _teachers = ['Mr Mwangi', 'Ms Akinyi', 'Mr Barasa', 'Ms Chebet', 'Mr Kamau', 'Ms Njeri', 'Mr Omondi', 'Ms Wafula', 'Mr Gitau', 'Ms Adhiambo', 'Mr Sang', 'Ms Atieno', 'Mr Abdi', 'Ms Jeruto'];

class Spec {
  const Spec({
    this.grades = 1,
    this.classes = 2,
    this.perClass = 30,
    this.subjects = 5,
    this.exams = 3,
    this.seed = 7,
    this.twoPapers = true,
    this.lastYear = false,
    this.answers = false,
    this.missing = 0.0,
    this.absent = 0.02,
    this.ranks = true,
    this.optional = 0,
    this.published = true,
  });
  final int grades, classes, perClass, subjects, exams, seed, optional;
  final bool twoPapers, lastYear, answers, ranks, published;
  final double missing, absent;
}

const small = Spec();
const large = Spec(grades: 5, classes: 6, perClass: 50, subjects: 12, exams: 9, twoPapers: true);

/// Rows by table, as plain maps, ready for [Generated.insertInto].
class Generated {
  final rows = <String, List<Map<String, Object?>>>{};
  void add(String t, Map<String, Object?> r) => (rows[t] ??= []).add(r);
  List<Map<String, Object?>> of(String t) => rows[t] ?? [];

  /// Ids of things worth finding again.
  final exams = <Uint8List>[];
  final grades = <Uint8List>[];
  final classes = <Uint8List>[];
  final students = <Uint8List>[];
  final subjectsOf = <Uint8List, List<Uint8List>>{};
  final names = <String, String>{};

  void insertInto(Db db) {
    db.tx(() {
      for (final e in rows.entries) {
        if (e.value.isEmpty) continue;
        final cols = <String>{for (final r in e.value) ...r.keys}.toList();
        final stmt = db.raw.prepare('INSERT OR REPLACE INTO "${e.key}" (${cols.map((c) => '"$c"').join(',')}) VALUES (${cols.map((_) => '?').join(',')})');
        for (final r in e.value) {
          stmt.execute([for (final c in cols) r[c]]);
        }
        stmt.close();
      }
    });
    db.touch(rows.keys);
  }
}

class _Rng {
  _Rng(int seed) : _r = math.Random(seed);
  final math.Random _r;
  double next() => _r.nextDouble();
  int nextInt(int n) => _r.nextInt(n);
  double gauss() {
    final u = 1 - _r.nextDouble(), v = _r.nextDouble();
    return math.sqrt(-2 * math.log(u)) * math.cos(2 * math.pi * v);
  }
}

int _n = 0x10000;
Uint8List _id() => cid(++_n);

/// Makes a school.
Generated generate(Spec s, {int? now}) {
  _n = 0x10000 + s.seed * 0x100000;
  final g = Generated();
  final rng = _Rng(s.seed);
  final t0 = now ?? DateTime.now().millisecondsSinceEpoch;
  const day = 86400000;
  final year = DateTime.now().year;
  final cur = cid(1);
  g.add('curriculums', {'id': cur, 'name': 'CBC', 'ranking': s.ranks ? 1 : 0});
  var bp = 0;
  for (final b in [('EE', 7500, 10000, 4), ('ME', 5000, 7499, 3), ('AE', 2500, 4999, 2), ('BE', 0, 2499, 1)]) {
    g.add('bands', {'id': _id(), 'curriculum': cur, 'label': b.$1, 'min': b.$2, 'max': b.$3, 'points': b.$4, 'position': bp++});
  }
  // terms: this year's three, and last year's three when asked
  final terms = <(Uint8List, int, int)>[];
  final years = s.lastYear ? [year - 1, year] : [year];
  for (final y in years) {
    for (var n = 1; n <= 3; n++) {
      final id = _id();
      final starts = t0 - ((year - y) * 365 + (3 - n) * 100 + 70) * day;
      g.add('terms', {'id': id, 'year': y, 'number': n, 'name': 'Term $n $y', 'starts': starts, 'ends': starts + 80 * day, 'created': t0});
      terms.add((id, y, n));
    }
  }
  final teachers = <Uint8List>[];
  for (var i = 0; i < _teachers.length; i++) {
    final id = _id();
    teachers.add(id);
    g.add('users', {'id': id, 'name': _teachers[i], 'phone': '+25471100${1000 + i}'});
    g.names[_teachers[i]] = _teachers[i];
  }
  // exams: this year's, spread over its terms; last year's copy them
  final examPlan = <(Uint8List term, int y, int idx, String name, int at)>[];
  final per = (s.exams / 3).ceil();
  for (final tm in terms) {
    for (var k = 0; k < per; k++) {
      final nm = per == 1 ? 'End of term' : (k == 0 ? 'Opener' : k == per - 1 ? 'End of term' : 'Midterm');
      examPlan.add((tm.$1, tm.$2, tm.$3, nm, 0));
    }
  }
  final plan = <(Uint8List, int, int, String)>[];
  for (final y in years) {
    var made = 0;
    for (final e in examPlan) {
      if (e.$2 != y) continue;
      if (y == year && made >= s.exams) break;
      if (y == year - 1 && made >= (s.exams / 1.5).ceil()) break;
      made++;
      plan.add((e.$1, y, e.$3, e.$4));
    }
  }
  final examIds = <Uint8List>[];
  final examStart = <int>[];
  for (var i = 0; i < plan.length; i++) {
    final t = terms.firstWhere((x) => x.$1 == plan[i].$1);
    final k = plan.sublist(0, i + 1).where((e) => e.$1 == plan[i].$1).length;
    final starts = t0 - ((year - t.$2) * 365 + (3 - t.$3) * 100) * day - 70 * day + k * 22 * day;
    final id = _id();
    examIds.add(id);
    examStart.add(starts);
    g.exams.add(id);
    g.add('exams', {'id': id, 'name': plan[i].$4, 'term': plan[i].$1, 'starts': starts, 'ends': starts + 3 * day, 'status': s.published ? 4 : 3, 'staff': cid(3), 'created': t0, 'updated': t0});
  }
  final nSub = math.min(s.subjects, subjectNames.length);
  var student = 0;
  final pace = {for (var i = 0; i < nSub; i++) i: (rng.gauss() * 5).roundToDouble()}; // some subjects are marked harder
  for (var gi = 0; gi < s.grades; gi++) {
    final grade = _id();
    g.grades.add(grade);
    g.add('grades', {'id': grade, 'curriculum': cur, 'name': 'Grade ${7 + gi}', 'position': 7 + gi});
    final subs = <Uint8List>[];
    for (var si = 0; si < nSub; si++) {
      final id = _id();
      subs.add(id);
      g.add('subjects', {'id': id, 'grade': grade, 'name': subjectNames[si], 'position': si, 'optional': si >= nSub - s.optional ? 1 : 0});
      // two papers for some subjects
      if (s.twoPapers && si % 3 == 1) {
        g.add('formats', {'id': cid(0x8000 + gi * 100 + si * 2), 'subject': id, 'code': 'P1', 'name': 'Paper 1', 'marks': 60, 'weight': 40});
        g.add('formats', {'id': cid(0x8000 + gi * 100 + si * 2 + 1), 'subject': id, 'code': 'P2', 'name': 'Paper 2', 'marks': 40, 'weight': 60});
      }
      // topics
      for (var t = 0; t < 4; t++) {
        g.add('topics', {'id': cid(0x20000 + gi * 1000 + si * 10 + t), 'subject': id, 'name': '${subjectNames[si]} topic ${t + 1}', 'position': t});
      }
    }
    g.subjectsOf[grade] = subs;
    // classes
    for (var ci = 0; ci < s.classes; ci++) {
      final cls = _id();
      g.classes.add(cls);
      g.add('streams', {'id': cls, 'grade': grade, 'name': '${7 + gi}${const ['Blue', 'Red', 'Green', 'Yellow', 'North', 'South', 'East', 'West'][ci % 8]}', 'year': year, 'created': t0, 'updated': t0});
      final teacherFor = [for (var si = 0; si < nSub; si++) teachers[(gi * 3 + ci * 5 + si * 7 + rng.nextInt(2)) % teachers.length]];
      final teacherEffect = [for (var si = 0; si < nSub; si++) rng.gauss() * 3.5];
      for (var si = 0; si < nSub; si++) {
        g.add('allocations', {'id': _id(), 'stream': cls, 'subject': subs[si], 'teacher': teacherFor[si], 'weekly': 4, 'doubles': 0, 'created': t0});
      }
      for (var k = 0; k < s.perClass; k++) {
        final st = _id();
        g.students.add(st);
        final girl = rng.next() < 0.5;
        final name = '${_first[rng.nextInt(_first.length)]} ${_last[rng.nextInt(_last.length)]}';
        student++;
        g.add('students', {'id': st, 'name': name, 'number': 1000 + student, 'gender': girl ? 1 : 0, 'status': 0, 'created': t0, 'updated': t0});
        g.add('placements', {'stream': cls, 'student': st, 'joined': t0 - 400 * day});
        final ability = 55 + rng.gauss() * 13 + (ci == 1 ? -3 : 0);
        final trend = rng.gauss() * 1.6;
        final fit = [for (var si = 0; si < nSub; si++) rng.gauss() * 6];
        final takesOpt = rng.next() < 0.5;
        for (var si = 0; si < nSub; si++) {
          if (subjectsOptional(si, nSub, s) && takesOpt) g.add('takes', {'student': st, 'subject': subs[si], 'created': t0});
        }
        for (var ei = 0; ei < examIds.length; ei++) {
          final isLast = plan[ei].$2 != year;
          for (var si = 0; si < nSub; si++) {
            if (subjectsOptional(si, nSub, s) && !takesOpt) continue;
            final base = ability + fit[si] + teacherEffect[si] + pace[si]! + trend * (ei - examIds.length / 2) + rng.gauss() * 5 + (isLast ? -2 : 0);
            final twoP = s.twoPapers && si % 3 == 1;
            final papers = twoP ? [(cid(0x8000 + gi * 100 + si * 2), 60), (cid(0x8000 + gi * 100 + si * 2 + 1), 40)] : [(null, si % 4 == 2 ? 50 : 100)];
            for (var pi = 0; pi < papers.length; pi++) {
              final pid = cid(0x400000 + (ei * 256 + gi * 16 + si) * 4 + pi);
              final marks = papers[pi].$2;
              final lucky = rng.gauss() * 4;
              final score = ((base + lucky).clamp(2.0, 99.0) / 100 * marks).round();
              final roll = rng.next();
              final late = ei == examIds.length - 1 && !s.published;
              if (roll < s.absent) {
                g.add('absences', {'student': st, 'item': pid, 'staff': cid(3), 'created': t0});
              } else if (roll < s.absent + s.missing || (late && rng.next() < 0.2)) {
                // no mark yet
              } else {
                g.add('results', {'student': st, 'item': pid, 'kind': 2, 'score': score, 'marker': 1, 'status': 1, 'updated': t0, 'released': s.published ? t0 : null});
              }
            }
          }
        }
      }
    }
    // the papers of this grade
    for (var ei = 0; ei < examIds.length; ei++) {
      for (var si = 0; si < nSub; si++) {
        final twoP = s.twoPapers && si % 3 == 1;
        for (var pi = 0; pi < (twoP ? 2 : 1); pi++) {
          g.add('papers', {
            'id': cid(0x400000 + (ei * 256 + gi * 16 + si) * 4 + pi),
            'exam': examIds[ei],
            'grade': grade,
            'subject': subs[si],
            'format': twoP ? cid(0x8000 + gi * 100 + si * 2 + pi) : null,
            'marks': twoP ? (pi == 0 ? 60 : 40) : (si % 4 == 2 ? 50 : 100),
          });
        }
      }
    }
  }
  writeReports(g, s);
  if (s.answers) _answers(g, s, rng, examIds.last);
  return g;
}

bool subjectsOptional(int si, int n, Spec s) => si >= n - s.optional;

/// Questions and answers for one exam: 8 questions of 5 marks on Paper 1 of every subject with a single paper of 100... kept small: the first subject only.
void _answers(Generated g, Spec s, _Rng rng, Uint8List exam) {
  final papers = [for (final p in g.of('papers')) if (_same(p['exam'] as Uint8List, exam)) p];
  final students = <String, List<Uint8List>>{};
  for (final st in g.of('placements')) {
    (students[_hex(st['stream'])] ??= []).add(st['student'] as Uint8List);
  }
  final streamsOf = <String, List<Uint8List>>{};
  for (final c in g.of('streams')) {
    (streamsOf[_hex(c['grade'])] ??= []).add(c['id'] as Uint8List);
  }
  for (final p in papers) {
    final sub = g.of('subjects').firstWhere((x) => _same(x['id'] as Uint8List, p['subject'] as Uint8List));
    if ((sub['position'] as int) > 2) continue; // answers for the first three subjects only
    final tops = [for (final t in g.of('topics')) if (_same(t['subject'] as Uint8List, sub['id'] as Uint8List)) t];
    // one lesson per topic
    final lessonOf = <String, Uint8List>{};
    for (final t in tops) {
      final l = cid(0x30000 + (t['id'] as Uint8List).last + 256 * (t['id'] as Uint8List)[10]);
      if (g.of('lessons').every((x) => !_same(x['id'] as Uint8List, l))) g.add('lessons', {'id': l, 'topic': t['id'], 'name': 'Lesson', 'position': 0});
      lessonOf[_hex(t['id'])] = l;
    }
    final marks = p['marks'] as int;
    const q = 8;
    final per = marks ~/ q;
    final difficulty = [for (var i = 0; i < q; i++) 0.25 + rng.next() * 0.6];
    difficulty[3] = 0.12; // one question nobody could do
    for (final cls in streamsOf[_hex(p['grade'])] ?? const <Uint8List>[]) {
      for (final stu in students[_hex(cls)] ?? const <Uint8List>[]) {
        final r = [for (final x in g.of('results')) if (_same(x['student'] as Uint8List, stu) && _same(x['item'] as Uint8List, p['id'] as Uint8List)) x];
        if (r.isEmpty) continue;
        final share = (r.first['score'] as int) / marks;
        var left = (r.first['score'] as int);
        for (var i = 0; i < q; i++) {
          final want = math.max(0.0, math.min(1.0, share + (0.5 - difficulty[i]) * 0.6 + rng.gauss() * 0.15));
          final sc = math.min(left, (want * per).round());
          left -= sc;
          final topic = tops[i % tops.length];
          g.add('answers', {'student': stu, 'item': p['id'], 'question': cid(0x50000 + (_hex(p['id']).hashCode & 0xfff) * 16 + i), 'score': sc, 'marks': per, 'updated': 1, 'lesson': lessonOf[_hex(topic['id'])]});
        }
      }
    }
  }
}

bool _same(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

String _hex(Object? v) => v == null ? '' : (v as List<int>).map((x) => x.toRadixString(16).padLeft(2, '0')).join();

// ---- the school's own report cards, as services school/src/derive.ts writes them ----

int _pct(int score, int marks) => marks > 0 ? ((score * 10000) / marks + 0.5).floor() : 0;

void writeReports(Generated g, Spec s) {
  final papers = {for (final p in g.of('papers')) _hex(p['id']): p};
  final formats = {for (final f in g.of('formats')) _hex(f['id']): f};
  final bands = [for (final b in g.of('bands')) b];
  final stream = <String, String>{}; // student|grade -> stream
  final gradeOfStream = {for (final c in g.of('streams')) _hex(c['id']): _hex(c['grade'])};
  for (final p in g.of('placements')) {
    stream['${_hex(p['student'])}|${gradeOfStream[_hex(p['stream'])]}'] = _hex(p['stream']);
  }
  final byExam = <String, Map<String, Map<String, List<(Map<String, Object?>, Map<String, Object?>)>>>>{};
  for (final r in g.of('results')) {
    if (r['kind'] != 2 || (r['status'] as int) < 1) continue;
    final p = papers[_hex(r['item'])];
    if (p == null) continue;
    ((byExam[_hex(p['exam'])] ??= {})[_hex(r['student'])] ??= {}).putIfAbsent(_hex(p['subject']), () => []).add((r, p));
  }
  String? band(int score) {
    for (final b in bands) {
      if (score >= (b['min'] as int) && score <= (b['max'] as int)) return _hex(b['id']);
    }
    return null;
  }
  final termOf = {for (final e in g.of('exams')) _hex(e['id']): e['term']};
  for (final e in byExam.entries) {
    final list = <({Uint8List student, String stream, int mean, Map<String, int> lines})>[];
    for (final st in e.value.entries) {
      final lines = <String, int>{};
      String? gradeId;
      for (final sub in st.value.entries) {
        final ps = sub.value;
        gradeId = _hex(ps.first.$2['grade']);
        final weighted = ps.every((x) => ((formats[_hex(x.$2['format'])]?['weight'] as int?) ?? 0) > 0);
        if (weighted) {
          var sum = 0, w = 0;
          for (final x in ps) {
            final wt = formats[_hex(x.$2['format'])]!['weight'] as int;
            sum += _pct(x.$1['score'] as int, x.$2['marks'] as int) * wt;
            w += wt;
          }
          lines[sub.key] = (sum / w + 0.5).floor();
        } else {
          lines[sub.key] = _pct(ps.fold(0, (a, x) => a + (x.$1['score'] as int)), ps.fold(0, (a, x) => a + (x.$2['marks'] as int)));
        }
      }
      final cls = stream['${st.key}|$gradeId'];
      if (cls == null) continue;
      final total = lines.values.fold(0, (a, b) => a + b);
      list.add((student: _bytes(st.key), stream: cls, mean: (total / lines.length + 0.5).floor(), lines: lines));
    }
    final byStream = <String, List<({Uint8List student, String stream, int mean, Map<String, int> lines})>>{};
    for (final r in list) {
      (byStream[r.stream] ??= []).add(r);
    }
    for (final c in byStream.entries) {
      c.value.sort((a, b) => b.mean.compareTo(a.mean));
      var rank = 0;
      for (var i = 0; i < c.value.length; i++) {
        final r = c.value[i];
        if (i == 0 || r.mean != c.value[i - 1].mean) rank = i + 1;
        final id = _id();
        g.add('reports', {
          'id': id, 'student': r.student, 'term': termOf[e.key], 'exam': _bytes(e.key), 'stream': _bytes(c.key), 'mean': r.mean, 'band': _bytesN(band(r.mean)),
          'rank': s.ranks ? rank : null, 'cohort': s.ranks ? c.value.length : null, 'status': s.published ? 1 : 0, 'published': s.published ? 1 : null, 'updated': 1,
        });
        for (final l in r.lines.entries) {
          g.add('lines', {'report': id, 'subject': _bytes(l.key), 'score': l.value, 'band': _bytesN(band(l.value))});
        }
      }
    }
  }
}

Uint8List _bytes(String hex) => Uint8List.fromList([for (var i = 0; i < hex.length; i += 2) int.parse(hex.substring(i, i + 2), radix: 16)]);
Uint8List? _bytesN(String? hex) => hex == null ? null : _bytes(hex);

/// For the keys of a JSON file of what was made (not used by the tests themselves).
String describe(Generated g) => jsonEncode({for (final e in g.rows.entries) e.key: e.value.length});


/// A school with its marks, as seen by one kind of person.
/// [role]: owner · head (the right over the whole school) · classTeacher (of the first class) · teacher (teaches the first subject in the first class
/// and the second in the second) · guardian (of the first student) · nobody.
Future<({SchoolCtx ctx, Generated data, Uint8List me})> examSchool(Spec spec, {String role = 'owner', Generated? data, String id = 'bb'}) async {
  SharedPreferences.setMockInitialValues({});
  final raw = jsonDecode(File('assets/catalogue.json').readAsStringSync()) as Map<String, dynamic>;
  Schema.current = Schema.from(raw);
  final cat = Catalogue.parse(raw);
  final tokens = await TokenStore.open('exams$role$id');
  final sync = SchoolSync.memory(id * 12, tokens, UserStore(Db.memory()));
  final db = sync.db;
  final g = data ?? generate(spec);
  final me = Uint8List.fromList(List.filled(12, 10));
  g.add('users', {'id': me, 'name': 'Tom Teacher', 'phone': '+254700000001'});
  if (role == 'teacher') {
    // the first subject in the first class and the second in the second are theirs
    final allocs = g.of('allocations');
    for (final a in allocs) {
      a['teacher'] = (a['teacher'] as Uint8List);
    }
    int taken = 0;
    for (final a in allocs) {
      final cls = _hex(a['stream']);
      final subs = g.subjectsOf[g.grades.first] ?? const [];
      final classes = g.classes;
      for (var ci = 0; ci < 2 && ci < classes.length; ci++) {
        if (cls == _hex(classes[ci]) && subs.length > ci && _hex(a['subject']) == _hex(subs[ci])) {
          a['teacher'] = me;
          taken++;
        }
      }
    }
    assert(taken > 0);
  }
  if (role == 'classTeacher') {
    g.add('roles', {'id': cid(70), 'name': 'Class teacher', 'locked': 0, 'enabled': 1, 'source': 0, 'created': 1});
    g.add('relations', {'role': cid(70), 'resource': 2, 'object': g.classes.first, 'kind': 0, 'holder': me, 'created': 1});
  }
  if (role == 'guardian') {
    g.add('guardians', {'student': g.students.first, 'user': me, 'kind': 0, 'primary': 1, 'fees': 0, 'pickup': 0, 'created': 1, 'updated': 1});
  }
  g.insertInto(db);
  Map<String, Object?> grant(String table, String action, [int? rule]) => {'r': cat.table(table)!.id, 'a': cat.table(table)!.action(action)!.id, 's': 0, 'o': null, 'g': null, 'u': rule};
  final can = switch (role) {
    'head' => [grant('reports', 'view'), grant('results', 'view'), grant('exams', 'view')],
    'classTeacher' => [grant('reports', 'view', 3), grant('results', 'view', 3), grant('exams', 'view')],
    'teacher' => [grant('results', 'view', 2), grant('exams', 'view')],
    'guardian' => [grant('reports', 'view', 1), grant('results', 'view', 1)],
    _ => <Map<String, Object?>>[],
  };
  final meHex = _hex(me);
  final access = Access.compute(db, meHex, cat, {'owner': role == 'owner', 'can': can});
  return (ctx: SchoolCtx(id: id * 12, name: 'Test', sync: sync, access: access, currency: 'KES', openSection: (_) {}), data: g, me: me);
}
