// Extra sample rows for Sunrise Academy, one function per area so sections can add what their
// screens need without touching demo.dart. Called inside the seeding transaction.

import 'dart:math';
import 'dart:typed_data';

import 'demo.dart';
import 'ids.dart';

void seedMore(Seed s, Uint8List me) {
  seedChildren(s, me);
  seedClasses(s, me);
  seedOfficeA(s, me);
  seedOfficeB(s, me);
}

void seedChildren(Seed s, Uint8List me) {}
/// Classes: register cover for the user on 8 Red, Maths topics and lessons for Grade 7, mastery,
/// past registers with a few absences, marked CATs in 7 Blue, the answers behind the AI marks to
/// review in 7 Red, report comments (two missing) and Maths lines for 7 Blue, more guardians.
void seedClasses(Seed s, Uint8List me) {
  final db = s.db;
  final r = Random(11);
  const day = 86400000;
  Uint8List? one(String sql, [List<Object?> a = const []]) => db.value(sql, a) as Uint8List?;
  Uint8List? stream(String grade, String name) => one('SELECT s.id FROM streams s JOIN grades g ON g.id = s.grade WHERE g.name = ? AND s.name = ?', [grade, name]);
  final blue = stream('Grade 7', 'Blue'), red7 = stream('Grade 7', 'Red'), red8 = stream('Grade 8', 'Red');
  final maths = one("SELECT sb.id FROM subjects sb JOIN grades g ON g.id = sb.grade WHERE g.name = 'Grade 7' AND sb.name = 'Mathematics'");
  if (blue == null || red7 == null || red8 == null || maths == null) return;
  final allocBlue = one('SELECT id FROM allocations WHERE stream = ? AND subject = ?', [blue, maths]);
  final allocRed = one('SELECT id FROM allocations WHERE stream = ? AND subject = ?', [red7, maths]);
  final user = {for (final u in db.select('SELECT id, name FROM users')) u['name'] as String: u['id'] as Uint8List};
  List<Uint8List> kids(Uint8List st) => [
    for (final x in db.select('SELECT p.student FROM placements p JOIN students t ON t.id = p.student WHERE p.stream = ? ORDER BY t.number', [st])) x['student'] as Uint8List,
  ];
  final blueKids = kids(blue), redKids = kids(red7), red8Kids = kids(red8);

  // register cover on 8 Red for four days, given by the deputy
  final cover = one("SELECT id FROM roles WHERE name = 'Register cover'");
  if (cover != null) {
    s.ins('relations', {'role': cover, 'resource': 2, 'object': red8, 'kind': 0, 'holder': me, 'grantor': user['Esther Wambui'], 'expires': s.ms + 4 * day, 'created': s.ms - day});
  }

  // Grade 7 Maths topics and lessons
  const topics = {
    'Integers': ['Adding and subtracting integers', 'Multiplying integers'],
    'Fractions': ['Equivalent fractions', 'Adding fractions', 'Dividing fractions'],
    'Decimals': ['Decimals and fractions', 'Rounding'],
    'Linear equations': ['Forming equations', 'Solving one-step equations', 'Solving two-step equations'],
    'Area of triangles': ['Area of a triangle', 'Composite shapes'],
    'Straight-line graphs': ['Plotting points', 'Gradient'],
  };
  final topicIds = <Uint8List>[];
  var tp = 0;
  topics.forEach((name, lessons) {
    final t = s.id();
    topicIds.add(t);
    s.ins('topics', {'id': t, 'subject': maths, 'name': name, 'position': tp++});
    var lp = 0;
    for (final l in lessons) {
      s.ins('lessons', {'id': s.id(), 'topic': t, 'name': l, 'minutes': 40, 'position': lp++});
    }
  });

  // mastery per student and topic (0 to 100)
  final strength = <String, int>{};
  for (final k in [...blueKids, ...redKids]) {
    final base = 35 + r.nextInt(50);
    strength[hexOf(k)] = base;
    for (final t in topicIds) {
      s.ins('progress', {'student': k, 'item': t, 'kind': 0, 'status': 1, 'mastery': (base + r.nextInt(30) - 15).clamp(5, 100), 'updated': s.ms - r.nextInt(10) * day});
    }
  }

  // past registers (last ten school days) with a few late and absent students
  final schoolDays = <int>[];
  for (var d = s.today - day; schoolDays.length < 10; d -= day) {
    if (DateTime.fromMillisecondsSinceEpoch(d, isUtc: true).weekday <= 5) schoolDays.add(d);
  }
  void registers(Uint8List st, List<Uint8List> ks, Uint8List? staff) {
    for (final d in schoolDays) {
      s.ins('registers', {'stream': st, 'day': d, 'staff': staff ?? me, 'created': d + 8 * 3600000 + 5 * 60000});
      for (var i = 0; i < r.nextInt(3); i++) {
        final k = ks[1 + r.nextInt(ks.length - 1)];
        final pick = r.nextInt(4);
        s.ins('attendance', {'student': k, 'day': d, 'status': const [0, 1, 3, 2][pick], 'reason': const [null, null, 'Sick', 'Excused'][pick], 'staff': staff ?? me, 'updated': d + 9 * 3600000});
      }
    }
  }

  registers(blue, blueKids, me);
  registers(red7, redKids, user['Peter Otieno']);
  registers(red8, red8Kids, user['Ruth Chebet']);
  // Amina: one sick day and one late day
  final amina = blueKids.first;
  s.ins('attendance', {'student': amina, 'day': schoolDays[2], 'status': 3, 'reason': 'Sick', 'staff': me, 'updated': s.ms});
  s.ins('attendance', {'student': amina, 'day': schoolDays[4], 'status': 1, 'staff': me, 'updated': s.ms});

  // 7 Blue: two marked CATs (the first released to guardians)
  if (allocBlue != null) {
    for (final c in [('Maths CAT 1', 13, true), ('Maths CAT 2', 6, false)]) {
      final id = s.id();
      s.ins('assessments', {'id': id, 'allocation': allocBlue, 'item': topicIds[c.$2 > 10 ? 0 : 1], 'kind': 0, 'title': c.$1, 'marks': 20, 'due': s.ms - c.$2 * day, 'created': s.ms - (c.$2 + 5) * day, 'updated': s.ms - c.$2 * day});
      for (final k in blueKids) {
        final score = ((strength[hexOf(k)] ?? 60) / 100 * 20 + r.nextInt(5) - 2).round().clamp(2, 20);
        s.ins('results', {'student': k, 'item': id, 'kind': 0, 'score': score, 'marker': 0, 'status': 1, 'updated': s.ms - (c.$2 - 1) * day, 'released': c.$3 ? s.ms - (c.$2 - 2) * day : null});
      }
    }
  }

  // 7 Red CAT 2: the answers the AI was unsure about
  final cat2 = allocRed == null ? null : one("SELECT id FROM assessments WHERE allocation = ? AND title = 'Maths CAT 2'", [allocRed]);
  if (cat2 != null) {
    const unsure = [
      (2, 4, 'Working is right, but the last line is wrong: 18 ÷ 3 is 6.'),
      (2, 3, 'Correct value, but no unit. I am not sure if you take a mark off for that.'),
      (2, 4, 'Right answer with no working shown. The scheme gives 2 marks for the answer.'),
      (1, 3, 'Stopped at 15/40, which is not fully simplified.'),
      (4, 4, 'Looks fully correct, but the 6 in 680 is hard to read.'),
      (1, 3, 'Used base × height without the half. Unit is correct.'),
    ];
    final open = db.select('SELECT student FROM results WHERE item = ? AND status = 0 ORDER BY student', [cat2]);
    for (var i = 0; i < open.length && i < unsure.length; i++) {
      s.ins('answers', {'student': open[i]['student'], 'item': cat2, 'question': s.id(), 'score': unsure[i].$1, 'marks': unsure[i].$2, 'feedback': unsure[i].$3, 'updated': s.ms});
    }
  }

  // 7 Blue reports: class teacher comments (two missing) and subject lines
  const says = [
    'is hardworking and helps others. Keep asking questions early.',
    'has improved this term. Finish homework on time.',
    'reads widely and writes well. Work on showing working in Maths.',
    'is a steady worker. More practice with fractions will help.',
    'leads well in group work. Revise map work.',
    'is careful and neat. Speak up more in class.',
  ];
  final subjects = [
    for (final x in db.select("SELECT sb.id, sb.name FROM subjects sb JOIN grades g ON g.id = sb.grade WHERE g.name = 'Grade 7' ORDER BY sb.position")) (x['id'] as Uint8List, x['name'] as String),
  ];
  var n = 0;
  for (final rep in db.select('SELECT r.id, r.mean, t.name FROM reports r JOIN students t ON t.id = r.student WHERE r.stream = ? ORDER BY t.number', [blue])) {
    final name = rep['name'] as String;
    final first = name.split(' ').first;
    if (first != 'Hassan' && first != 'Queen') {
      db.execute('UPDATE reports SET comment = ? WHERE id = ?', ['$first ${says[n % says.length]}', rep['id']]);
    }
    final mean = (rep['mean'] as int?) ?? 6000;
    for (final sb in subjects) {
      final mine = sb.$2 == 'Mathematics';
      s.ins('lines', {
        'report': rep['id'],
        'subject': sb.$1,
        'score': (mean + r.nextInt(2400) - 1200).clamp(2000, 9900),
        'comment': mine && n % 9 == 4 ? null : mine ? (n.isEven ? 'Good progress. Practise graphs.' : 'Works carefully. Check signs in algebra.') : 'Keep it up.',
        'teacher': mine ? me : null,
      });
    }
    n++;
  }

  // more guardians, and a condition teachers must know about
  final dad = s.id();
  s.ins('users', {'id': dad, 'name': 'David Achieng', 'phone': '+254722000418'});
  s.ins('guardians', {'student': amina, 'user': dad, 'kind': 1, 'primary': 0, 'fees': 0, 'pickup': 1, 'created': s.ms, 'updated': s.ms});
  final agnes = s.id();
  s.ins('users', {'id': agnes, 'name': 'Agnes Mutua', 'phone': '+254733000212'});
  s.ins('guardians', {'student': blueKids[1], 'user': agnes, 'kind': 0, 'primary': 1, 'fees': 1, 'pickup': 1, 'created': s.ms, 'updated': s.ms});
  s.ins('conditions', {'id': s.id(), 'student': blueKids[1], 'kind': 0, 'name': 'Peanut allergy', 'severity': 3, 'notes': 'EpiPen in the office', 'staff': user['Halima Yusuf'], 'created': s.ms, 'updated': s.ms});
}
void seedOfficeA(Seed s, Uint8List me) {}
void seedOfficeB(Seed s, Uint8List me) {}
