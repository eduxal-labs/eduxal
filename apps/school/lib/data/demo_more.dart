// Extra sample rows for Sunrise Academy, one function per area so sections can add what their
// screens need without touching demo.dart. Called inside the seeding transaction.

import 'dart:math';
import 'dart:typed_data';

import 'catalogue.dart';
import 'demo.dart';
import 'ids.dart';

void seedMore(Seed s, Uint8List me) {
  seedChildren(s, me);
  seedClasses(s, me);
  seedOfficeA(s, me);
  seedOfficeB(s, me);
}

void seedChildren(Seed s, Uint8List me) {
  final db = s.db;
  Uint8List? idOf(String sql, [List<Object?> args = const []]) => db.value(sql, args) as Uint8List?;
  final amina = idOf("SELECT id FROM students WHERE name = 'Amina Achieng'");
  final blue = idOf("SELECT st.id FROM streams st JOIN grades g ON g.id = st.grade WHERE g.name = 'Grade 7' AND st.name = 'Blue'");
  final red8 = idOf("SELECT st.id FROM streams st JOIN grades g ON g.id = st.grade WHERE g.name = 'Grade 8' AND st.name = 'Red'");
  final term = idOf('SELECT id FROM terms LIMIT 1');
  if (amina == null || blue == null || red8 == null || term == null) return;
  final teacherOf = {for (final r in db.select("SELECT u.name, u.id FROM users u")) r['name'] as String: r['id'] as Uint8List};
  final nurse = teacherOf['Halima Yusuf'] ?? me;
  final peter = teacherOf['Peter Otieno'] ?? me;
  final ruth = teacherOf['Ruth Chebet'] ?? me;
  final head = teacherOf['Esther Wambui'] ?? me;
  const day = 86400000;

  /// The school day `n` weekdays before today (UTC midnight, like attendance.day).
  int schoolDay(int n) {
    var d = DateTime.fromMillisecondsSinceEpoch(s.today, isUtc: true);
    var left = n;
    while (left > 0) {
      d = d.subtract(const Duration(days: 1));
      if (d.weekday <= 5) left--;
    }
    return d.millisecondsSinceEpoch;
  }

  // Amina: one late day (no reason yet), one sick day
  s.ins('attendance', {'student': amina, 'day': schoolDay(2), 'status': 1, 'staff': me, 'updated': s.ms});
  s.ins('attendance', {'student': amina, 'day': schoolDay(5), 'status': 3, 'reason': 'Fever · excused by the nurse', 'staff': nurse, 'updated': s.ms});

  // allocations in 7 Blue by subject name
  final alloc = <String, Uint8List>{};
  for (final r in db.select('SELECT a.id, sub.name FROM allocations a JOIN subjects sub ON sub.id = a.subject WHERE a.stream = ?', [blue])) {
    alloc[r['name'] as String] = r['id'] as Uint8List;
  }

  // released work with marks
  final work = [
    ('Maths CAT 1', 'Mathematics', 20, 15, 12),
    ('Science quiz', 'Integrated Science', 10, 7, 9),
    ('English composition', 'English', 20, 14, 6),
    ('Maths CAT 2', 'Mathematics', 20, 18, 1),
  ];
  Uint8List? cat2;
  for (final w in work) {
    final a = alloc[w.$2];
    if (a == null) continue;
    final item = s.id();
    final when = s.ms - w.$5 * day;
    s.ins('assessments', {'id': item, 'allocation': a, 'kind': 0, 'title': w.$1, 'marks': w.$3, 'due': when, 'created': when - 3 * day, 'updated': when});
    s.ins('results', {'student': amina, 'item': item, 'kind': 0, 'score': w.$4, 'marker': 0, 'status': 1, 'updated': when, 'released': when + 3600000});
    if (w.$1 == 'Maths CAT 2') cat2 = item;
  }
  if (cat2 != null) {
    final qs = [
      (2, 2, 'Correct'),
      (3, 3, 'Correct'),
      (3, 3, 'Correct'),
      (4, 4, 'Clear working'),
      (2, 4, 'Gradient found, but the line was drawn through the wrong point'),
      (4, 4, 'Correct'),
    ];
    for (final q in qs) {
      s.ins('answers', {'student': amina, 'item': cat2, 'question': s.id('68'), 'score': q.$1, 'marks': q.$2, 'feedback': q.$3, 'updated': s.ms});
    }
  }

  // the opener report: exam, band, comments and subject lines
  final exam = s.id();
  s.ins('exams', {
    'id': exam,
    'name': 'Opener exam',
    'term': term,
    'starts': s.ms - 20 * day,
    'ends': s.ms - 17 * day,
    'status': 2,
    'staff': head,
    'created': s.ms,
    'updated': s.ms,
  });
  final bandOf = {for (final b in db.select('SELECT id, label FROM bands')) b['label'] as String: b['id'] as Uint8List};
  final report = idOf('SELECT id FROM reports WHERE student = ?', [amina]);
  if (report != null) {
    db.execute('UPDATE reports SET exam = ?, mean = 7200, band = ?, rank = 5, cohort = 24, comment = ?, remark = ? WHERE id = ?', [
      exam,
      bandOf['B+'],
      'Amina is hardworking and helps others. She should ask for help with graphs early.',
      'A good start to the year. Keep it up.',
      report,
    ]);
    final lines = [
      ('Mathematics', 7800, 'B+', 'Strong in algebra. Practise graphs.', me),
      ('English', 7000, 'B+', 'Reads widely. Check spelling in compositions.', peter),
      ('Kiswahili', 6600, 'B', 'Insha imeimarika. Endelea kusoma.', head),
      ('Integrated Science', 7400, 'B+', 'Good practical work.', ruth),
      ('Social Studies', 6900, 'B', 'Revise map work.', head),
    ];
    for (final l in lines) {
      final sub = idOf("SELECT sub.id FROM subjects sub JOIN grades g ON g.id = sub.grade WHERE g.name = 'Grade 7' AND sub.name = ?", [l.$1]);
      if (sub == null) continue;
      s.ins('lines', {'report': report, 'subject': sub, 'score': l.$2, 'band': bandOf[l.$3], 'comment': l.$4, 'teacher': l.$5});
    }
  }

  // fees: a bank payment and a past receipt; transport is optional and not chosen yet
  final inv = db.first('SELECT id FROM invoices WHERE student = ?', [amina]);
  if (inv != null) {
    final pid = s.id();
    s.ins('payments', {
      'id': pid,
      'student': amina,
      'amount': 560000,
      'method': 2,
      'reference': 'Equity 771204',
      'payer': 'Grace Achieng',
      'paid': s.ms - 4 * day,
      'status': 0,
      'created': s.ms,
    });
    s.ins('settlements', {'payment': pid, 'invoice': inv['id'], 'amount': 560000, 'created': s.ms});
  }

  // health
  s.ins('conditions', {
    'id': s.id(),
    'student': amina,
    'kind': 0,
    'name': 'Mild asthma',
    'severity': 0,
    'notes': 'Inhaler in her bag',
    'staff': nurse,
    'created': s.ms - 30 * day,
    'updated': s.ms,
  });
  s.ins('visits', {
    'id': s.id(),
    'student': amina,
    'complaint': 'Fever',
    'treatment': 'Rested, temperature checked',
    'outcome': 1,
    'staff': nurse,
    'time': schoolDay(5) + 8 * 3600000,
    'updated': s.ms,
    'notified': schoolDay(5) + 8 * 3600000,
  });

  // a second child: Brian in 8 Red, fees paid, in the sick bay now
  final brian = s.id();
  s.ins('students', {'id': brian, 'name': 'Brian Achieng', 'number': 2301, 'gender': 0, 'status': 0, 'created': s.ms - 400 * day, 'updated': s.ms});
  s.ins('placements', {'stream': red8, 'student': brian, 'joined': s.ms - 300 * day});
  s.ins('guardians', {'student': brian, 'user': me, 'kind': 0, 'primary': 1, 'fees': 1, 'pickup': 1, 'created': s.ms, 'updated': s.ms});
  s.ins('attendance', {'student': brian, 'day': schoolDay(1), 'status': 1, 'reason': 'Bus was late', 'staff': ruth, 'updated': s.ms});
  final g8 = idOf("SELECT id FROM grades WHERE name = 'Grade 8'");
  final str8 = s.id();
  s.ins('structures', {
    'id': str8,
    'name': 'Grade 8 Day Term 1',
    'term': term,
    'resource': 1,
    'object': g8,
    'due': s.ms + 10 * day,
    'status': 1,
    'staff': me,
    'created': s.ms,
    'updated': s.ms,
  });
  final f8 = s.id();
  s.ins('fees', {'id': f8, 'structure': str8, 'name': 'Tuition', 'amount': 2000000, 'optional': 0, 'position': 0});
  final inv8 = s.id();
  s.ins('invoices', {
    'id': inv8,
    'student': brian,
    'structure': str8,
    'number': 100900,
    'total': 2000000,
    'waived': 0,
    'due': s.ms + 10 * day,
    'status': 2,
    'created': s.ms,
    'updated': s.ms,
  });
  s.ins('items', {'id': s.id(), 'invoice': inv8, 'fee': f8, 'name': 'Tuition', 'amount': 2000000});
  final p8 = s.id();
  s.ins('payments', {
    'id': p8,
    'student': brian,
    'amount': 2000000,
    'method': 1,
    'reference': 'SAJ4K1P8XY',
    'payer': '+254711000345',
    'paid': s.ms - 12 * day,
    'status': 0,
    'created': s.ms,
  });
  s.ins('settlements', {'payment': p8, 'invoice': inv8, 'amount': 2000000, 'created': s.ms});
  s.ins('visits', {
    'id': s.id(),
    'student': brian,
    'complaint': 'Headache, fever 38.4',
    'outcome': 3,
    'staff': nurse,
    'time': s.ms - 40 * 60000,
    'updated': s.ms,
  });
}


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

/// People, roles and access, students, terms: what each role allows (with relation guards), a
/// department, more invites and guardians, an official learner number, a draft timetable.
void seedOfficeA(Seed s, Uint8List me) {
  final db = s.db;
  final cat = Catalogue.current;
  if (cat == null) return;
  Uint8List? role(String n) => db.value('SELECT id FROM roles WHERE name = ?', [n]) as Uint8List?;
  Uint8List? user(String n) => db.value('SELECT id FROM users WHERE name = ?', [n]) as Uint8List?;
  void allow(String r, String table, List<String> actions, [int? guard]) {
    final rid = role(r);
    final res = cat.table(table);
    if (rid == null || res == null) return;
    for (final a in actions) {
      final act = res.action(a);
      if (act != null) s.ins('permissions', {'role': rid, 'resource': res.id, 'action': act.id, 'guard': guard, 'created': s.ms});
    }
  }

  // what each role allows (guards: 1 guardian, 2 teaches, 3 class, 4 author, 9 colleague)
  for (final t in ['staff', 'memberships', 'students', 'guardians', 'placements', 'terms', 'streams', 'timetables', 'notices', 'roles', 'relations', 'structures', 'invoices', 'payments']) {
    final res = cat.table(t)!;
    allow('Manager', t, [for (final a in res.actions) if (a.kind != 'local') a.name]);
  }
  allow('Class teacher', 'students', ['list', 'view']);
  allow('Class teacher', 'registers', ['view', 'take', 'reopen'], 3);
  allow('Class teacher', 'attendance', ['view', 'mark', 'excuse', 'reason'], 3);
  allow('Class teacher', 'reports', ['view', 'comment'], 3);
  allow('Class teacher', 'guardians', ['list', 'contact'], 3);
  allow('Subject teacher', 'assessments', ['list', 'view', 'create', 'edit', 'questions'], 2);
  allow('Subject teacher', 'homeworks', ['list', 'view', 'set', 'edit'], 2);
  allow('Subject teacher', 'results', ['view', 'scan', 'score', 'review'], 2);
  allow('Subject teacher', 'students', ['list'], 2);
  allow('Guardian', 'students', ['view'], 1);
  allow('Guardian', 'invoices', ['list', 'view'], 1);
  allow('Guardian', 'payments', ['list', 'view', 'receipt'], 1);
  allow('Guardian', 'reports', ['view'], 1);
  allow('Guardian', 'attendance', ['view', 'reason'], 1);
  allow('Bursar', 'structures', ['list', 'create', 'edit', 'publish', 'close']);
  allow('Bursar', 'invoices', ['list', 'view', 'charge', 'cancel', 'send', 'export']);
  allow('Bursar', 'payments', ['list', 'view', 'cash', 'bank', 'apply', 'reverse', 'receipt']);
  allow('Bursar', 'waivers', ['list', 'create']);
  allow('Bursar', 'requests', ['view', 'push', 'cancel']);
  allow('Bursar', 'students', ['list']);
  allow('Bursar', 'guardians', ['list', 'contact']);
  allow('Nurse', 'visits', ['list', 'view', 'log', 'edit', 'home']);
  allow('Nurse', 'conditions', ['critical', 'view', 'add', 'edit']);
  allow('Nurse', 'students', ['list', 'view']);
  allow('Nurse', 'guardians', ['contact']);
  allow('Register cover', 'registers', ['view', 'take'], 3);
  allow('Register cover', 'attendance', ['view', 'mark'], 3);

  // a custom role, a department that holds a role, temporary roles
  final exams = s.id('66');
  s.ins('roles', {'id': exams, 'name': 'Exams officer', 'description': 'Runs exams and publishes report cards', 'locked': 0, 'enabled': 1, 'source': 0, 'created': s.ms});
  allow('Exams officer', 'exams', ['list', 'create', 'edit', 'schedule', 'publish']);
  allow('Exams officer', 'papers', ['view', 'add', 'edit']);
  allow('Exams officer', 'reports', ['view', 'publish', 'print']);
  s.ins('roles', {'id': s.id('66'), 'name': 'Accounts clerk', 'locked': 0, 'enabled': 0, 'source': 0, 'created': s.ms});
  final sci = s.id();
  s.ins('departments', {'id': sci, 'name': 'Sciences', 'description': 'Science and Maths teachers', 'created': s.ms});
  for (final n in ['Grace Achieng', 'Ruth Chebet']) {
    final u = user(n);
    if (u != null) s.ins('assignments', {'staff': u, 'department': sci, 'head': n == 'Ruth Chebet' ? 1 : 0, 'created': s.ms});
  }
  final esther = user('Esther Wambui'), ruth = user('Ruth Chebet');
  final school = bytesOf(demoSunrise);
  if (esther != null) {
    s.ins('relations', {'role': role('Manager'), 'resource': 0, 'object': school, 'kind': 0, 'holder': esther, 'grantor': me, 'created': s.ms});
    s.ins('relations', {'role': exams, 'resource': 0, 'object': school, 'kind': 0, 'holder': esther, 'grantor': me, 'expires': s.ms + 40 * 86400000, 'created': s.ms});
  }
  if (ruth != null) s.ins('relations', {'role': role('Bursar'), 'resource': 0, 'object': school, 'kind': 0, 'holder': ruth, 'grantor': me, 'expires': s.ms + 25 * 86400000, 'created': s.ms});
  s.ins('relations', {'role': exams, 'resource': 5, 'object': sci, 'kind': 1, 'holder': sci, 'grantor': me, 'created': s.ms});

  // people: a staff member on leave, another invite (older), a cook with no role
  final lydia = s.id();
  s.ins('users', {'id': lydia, 'name': 'Lydia Barasa', 'phone': '+254700000201'});
  s.ins('memberships', {'user': lydia, 'owner': 0, 'status': 1, 'created': s.ms - 400 * 86400000, 'updated': s.ms});
  s.ins('staff', {'user': lydia, 'title': 'Teacher', 'status': 1, 'created': s.ms, 'updated': s.ms});
  s.ins('teachers', {'user': lydia, 'license': 'TSC 551208', 'issuer': 'TSC', 'created': s.ms});
  final joseph = s.id();
  s.ins('users', {'id': joseph, 'name': 'Joseph Ndungu', 'phone': '+254700000202'});
  s.ins('memberships', {'user': joseph, 'owner': 0, 'status': 1, 'created': s.ms - 300 * 86400000, 'updated': s.ms});
  s.ins('staff', {'user': joseph, 'title': 'Cook', 'status': 0, 'created': s.ms, 'updated': s.ms});
  final mary = s.id();
  s.ins('users', {'id': mary, 'name': 'Mary Njeri', 'phone': '+254712000440'});
  s.ins('memberships', {'user': mary, 'owner': 0, 'status': 0, 'inviter': me, 'created': s.ms - 4 * 86400000, 'updated': s.ms});
  s.ins('staff', {'user': mary, 'title': 'Teacher', 'status': 0, 'created': s.ms, 'updated': s.ms});

  // guardians: most of 7 Blue have one in the app; a few only invited
  final blue = db.value("SELECT s.id FROM streams s JOIN grades g ON g.id = s.grade WHERE g.name = 'Grade 7' AND s.name = 'Blue'");
  final kids = db.select('SELECT st.id, st.name FROM placements p JOIN students st ON st.id = p.student WHERE p.stream = ? ORDER BY st.number', [blue]);
  var k = 0;
  for (final c in kids.skip(1).take(16)) {
    final gid = s.id();
    final last = (c['name'] as String).split(' ').last;
    final first = ['Agnes', 'Peter', 'Wanjiru', 'James', 'Mary', 'Hussein', 'Lilian', 'Paul'][k % 8];
    s.ins('users', {'id': gid, 'name': '$first $last', 'phone': '+2547220${(10000 + k).toString()}'});
    s.ins('memberships', {'user': gid, 'owner': 0, 'status': k % 5 == 4 ? 0 : 1, 'created': s.ms - 200 * 86400000, 'updated': s.ms});
    s.ins('guardians', {'student': c['id'], 'user': gid, 'kind': k % 2, 'primary': 1, 'fees': 1, 'pickup': 1, 'created': s.ms, 'updated': s.ms});
    k++;
  }
  final amina = db.value("SELECT id FROM students WHERE name = 'Amina Achieng'");
  if (amina != null) {
    final dad = s.id();
    s.ins('users', {'id': dad, 'name': 'Peter Achieng', 'phone': '+254722111222'});
    s.ins('memberships', {'user': dad, 'owner': 0, 'status': 1, 'created': s.ms, 'updated': s.ms});
    s.ins('guardians', {'student': amina, 'user': dad, 'kind': 1, 'primary': 0, 'fees': 1, 'pickup': 1, 'created': s.ms, 'updated': s.ms});
    s.ins('identifiers', {'student': amina, 'scheme': 'UPI', 'value': 'K4Q7-2231-0091', 'created': s.ms});
    // she started the year in 7 Red and moved to 7 Blue
    final red = db.value("SELECT s.id FROM streams s JOIN grades g ON g.id = s.grade WHERE g.name = 'Grade 7' AND s.name = 'Red'");
    if (red != null) s.ins('placements', {'stream': red, 'student': amina, 'joined': s.ms - 330 * 86400000, 'left': s.ms - 300 * 86400000});
  }

  // terms and timetable: last year's term 3, a second bell schedule, a draft timetable
  final y = s.now.year;
  s.ins('terms', {'id': s.id(), 'year': y - 1, 'number': 3, 'name': 'Term 3 ${y - 1}', 'starts': s.ms - 150 * 86400000, 'ends': s.ms - 90 * 86400000, 'created': s.ms});
  final lower = s.id();
  s.ins('schedules', {'id': lower, 'name': 'Lower primary', 'created': s.ms});
  final times = [(480, 515, 0, 'Period 1'), (515, 550, 0, 'Period 2'), (550, 580, 1, 'Break'), (580, 615, 0, 'Period 3'), (615, 650, 0, 'Period 4'), (650, 720, 2, 'Lunch'), (720, 755, 0, 'Period 5')];
  for (var i = 0; i < times.length; i++) {
    s.ins('periods', {'id': s.id(), 'schedule': lower, 'name': times[i].$4, 'starts': times[i].$1, 'ends': times[i].$2, 'kind': times[i].$3, 'position': i});
  }
  final term = db.value('SELECT id FROM terms WHERE starts <= ? AND ends >= ? LIMIT 1', [s.ms, s.ms]);
  if (term != null) s.ins('timetables', {'id': s.id(), 'term': term, 'name': 'Term 1 $y (draft 2)', 'status': 0, 'staff': me, 'created': s.ms - 86400000, 'updated': s.ms - 3600000});
}
void seedOfficeB(Seed s, Uint8List me) {}
