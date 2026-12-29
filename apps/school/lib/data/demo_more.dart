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
  seedTimetable(s, me);
  seedTransfers(s, me);
  seedPay(s, me);
  // the school's paybill (copied from System)
  s.ins('channels', {'id': newId(), 'provider': 0, 'kind': 0, 'number': '522533', 'name': 'Sunrise Academy', 'account': 'Invoice or admission number', 'primary': 1, 'status': 2});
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
    s.ins('results', {'student': amina, 'item': item, 'kind': 0, 'score': w.$4, 'marker': 0, 'status': 2, 'updated': when, 'released': when + 3600000});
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
    'status': 4,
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
    'kind': 1,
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
  s.ins('visits', {'id': s.id(), 'student': brian, 'complaint': 'Headache, fever 38.4', 'outcome': 3, 'staff': nurse, 'time': s.ms - 40 * 60000, 'updated': s.ms});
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
        s.ins('attendance', {
          'student': k,
          'day': d,
          'status': const [0, 1, 3, 2][pick],
          'reason': const [null, null, 'Sick', 'Excused'][pick],
          'staff': staff ?? me,
          'updated': d + 9 * 3600000,
        });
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
      s.ins('assessments', {
        'id': id,
        'allocation': allocBlue,
        'item': topicIds[c.$2 > 10 ? 0 : 1],
        'kind': 0,
        'title': c.$1,
        'marks': 20,
        'due': s.ms - c.$2 * day,
        'created': s.ms - (c.$2 + 5) * day,
        'updated': s.ms - c.$2 * day,
      });
      for (final k in blueKids) {
        final score = ((strength[hexOf(k)] ?? 60) / 100 * 20 + r.nextInt(5) - 2).round().clamp(2, 20);
        s.ins('results', {
          'student': k,
          'item': id,
          'kind': 0,
          'score': score,
          'marker': 0,
          'status': 2,
          'updated': s.ms - (c.$2 - 1) * day,
          'released': c.$3 ? s.ms - (c.$2 - 2) * day : null,
        });
      }
    }
  }

  // 7 Red CAT 2: the answers the AI was unsure about
  final cat2 = allocRed == null ? null : one("SELECT id FROM assessments WHERE allocation = ? AND title = 'Maths CAT 2'", [allocRed]);
  if (cat2 != null) {
    const unsure = [(2, 4, 1), (2, 3, 2), (2, 4, 1), (1, 3, 1), (4, 4, 3), (1, 3, 2)];
    final open = db.select('SELECT student FROM results WHERE item = ? AND marker = 0 AND status = 1 ORDER BY student', [cat2]);
    for (var i = 0; i < open.length && i < unsure.length; i++) {
      final sheet = s.id();
      s.ins('sheets', {
        'id': sheet,
        'scan': sheet,
        'item': cat2,
        'student': open[i]['student'],
        'page': 1,
        'pages': 1,
        'questions': 1,
        'marks': unsure[i].$2,
        'cuts': '[["x","y"]]',
        'status': 2,
        'staff': s.id(),
        'created': s.ms,
        'updated': s.ms,
      });
      s.ins('answers', {
        'student': open[i]['student'],
        'item': cat2,
        'question': bytesOf('6763a1f0a1b2c3d4e5f6010${i % 4}'),
        'version': bytesOf('6763a1f0a1b2c3d4e5f6aa01'),
        'lesson': bytesOf('6763a1f0a1b2c3d4e5f60001'),
        'score': unsure[i].$1,
        'marks': unsure[i].$2,
        'unsure': unsure[i].$3,
        'manner': const [2, 1, 3, 4, 1, 1][i],
        'points': '[92, 55, 12, 88]',
        'cuts': '["${hexOf(sheet)}/0"]',
        'marker': 0,
        'updated': s.ms,
      });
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
    for (final x in db.select("SELECT sb.id, sb.name FROM subjects sb JOIN grades g ON g.id = sb.grade WHERE g.name = 'Grade 7' ORDER BY sb.position"))
      (x['id'] as Uint8List, x['name'] as String),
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
        'comment': mine && n % 9 == 4
            ? null
            : mine
            ? (n.isEven ? 'Good progress. Practise graphs.' : 'Works carefully. Check signs in algebra.')
            : 'Keep it up.',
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
  s.ins('conditions', {
    'id': s.id(),
    'student': blueKids[1],
    'kind': 0,
    'name': 'Peanut allergy',
    'severity': 2,
    'notes': 'EpiPen in the office',
    'staff': user['Halima Yusuf'],
    'created': s.ms,
    'updated': s.ms,
  });
}

/// People, roles and access, students, terms: what each role allows (with relation guards), a
/// department, more invites and guardians, an official learner number, a draft timetable.
void seedOfficeA(Seed s, Uint8List me) {
  final db = s.db;
  final cat = Catalogue.current;
  if (cat == null) return;
  Uint8List? role(String n) => db.value('SELECT id FROM roles WHERE name = ?', [n]) as Uint8List?;
  Uint8List? user(String n) => db.value('SELECT id FROM users WHERE name = ?', [n]) as Uint8List?;
  // `only` is the line's "only where" condition (1 guardian, 2 teaches, 3 class teacher, …).
  void allow(String r, String table, List<String> actions, [int? only]) {
    final rid = role(r);
    final res = cat.table(table);
    if (rid == null || res == null) return;
    for (final a in actions) {
      final act = res.action(a);
      if (act != null)
        s.ins('permissions', {'role': rid, 'resource': res.id, 'action': act.id, 'anchor': only == null ? null : cat.conditions[only]?.anchor, 'relation': only, 'created': s.ms});
    }
  }

  // what each role allows. Class teacher and Register cover are given on a class, so their lines
  // need no condition; Subject teacher and Guardian are held by everyone, so theirs carry one.
  for (final t in [
    'staff',
    'memberships',
    'students',
    'guardians',
    'placements',
    'terms',
    'streams',
    'timetables',
    'notices',
    'roles',
    'relations',
    'structures',
    'invoices',
    'payments',
  ]) {
    final res = cat.table(t)!;
    allow('Manager', t, [
      for (final a in res.actions)
        if (a.kind != 'local') a.name,
    ]);
  }
  allow('Class teacher', 'students', ['list', 'view']);
  allow('Class teacher', 'registers', ['view', 'take', 'reopen']);
  allow('Class teacher', 'attendance', ['view', 'mark', 'excuse', 'reason']);
  allow('Class teacher', 'reports', ['view', 'comment']);
  allow('Class teacher', 'guardians', ['list', 'contact']);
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
  allow('Register cover', 'registers', ['view', 'take']);
  allow('Register cover', 'attendance', ['view', 'mark']);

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
  if (ruth != null)
    s.ins('relations', {'role': role('Bursar'), 'resource': 0, 'object': school, 'kind': 0, 'holder': ruth, 'grantor': me, 'expires': s.ms + 25 * 86400000, 'created': s.ms});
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
    s.ins('identifiers', {'student': amina, 'scheme': hexOf(s.db.value('SELECT id FROM curriculums LIMIT 1')), 'value': 'A2231009', 'created': s.ms});
    // she started the year in 7 Red and moved to 7 Blue
    final red = db.value("SELECT s.id FROM streams s JOIN grades g ON g.id = s.grade WHERE g.name = 'Grade 7' AND s.name = 'Red'");
    if (red != null) s.ins('placements', {'stream': red, 'student': amina, 'joined': s.ms - 330 * 86400000, 'left': s.ms - 300 * 86400000});
  }

  // terms and timetable: last year's term 3, a second bell schedule, a draft timetable
  final y = s.now.year;
  s.ins('terms', {'id': s.id(), 'year': y - 1, 'number': 3, 'name': 'Term 3 ${y - 1}', 'starts': s.ms - 150 * 86400000, 'ends': s.ms - 90 * 86400000, 'created': s.ms});
  s.ins('terms', {'id': s.id(), 'year': y - 1, 'number': 2, 'name': 'Term 2 ${y - 1}', 'starts': s.ms - 250 * 86400000, 'ends': s.ms - 170 * 86400000, 'created': s.ms});
  s.ins('terms', {'id': s.id(), 'year': y - 1, 'number': 1, 'name': 'Term 1 ${y - 1}', 'starts': s.ms - 350 * 86400000, 'ends': s.ms - 270 * 86400000, 'created': s.ms});
  s.ins('terms', {'id': s.id(), 'year': y, 'number': 2, 'name': 'Term 2 $y', 'starts': s.ms + 75 * 86400000, 'ends': s.ms + 160 * 86400000, 'created': s.ms});
  final lower = s.id();
  s.ins('schedules', {'id': lower, 'name': 'Lower primary', 'created': s.ms});
  final times = [
    (480, 515, 0, 'Period 1'),
    (515, 550, 0, 'Period 2'),
    (550, 580, 1, 'Break'),
    (580, 615, 0, 'Period 3'),
    (615, 650, 0, 'Period 4'),
    (650, 720, 2, 'Lunch'),
    (720, 755, 0, 'Period 5'),
  ];
  for (var i = 0; i < times.length; i++) {
    s.ins('periods', {'id': s.id(), 'schedule': lower, 'name': times[i].$4, 'starts': times[i].$1, 'ends': times[i].$2, 'kind': times[i].$3, 'position': i + 1});
  }
  final term = db.value('SELECT id FROM terms WHERE starts <= ? AND ends >= ? LIMIT 1', [s.ms, s.ms]);
  if (term != null)
    s.ins('timetables', {'id': s.id(), 'term': term, 'name': 'Term 1 $y (draft 2)', 'status': 0, 'staff': me, 'created': s.ms - 86400000, 'updated': s.ms - 3600000});
}

/// Office > Exams, Fees, Notices, Health, Discipline: exams with papers, report comments, more
/// structures and payments held as credit, a draft notice with targets and reads, sick-bay visits and
/// conditions, and decided and closed incidents.
void seedOfficeB(Seed s, Uint8List me) {
  final db = s.db;
  const day = 86400000;
  final ms = s.ms;
  Uint8List b(Object? v) => v as Uint8List;
  final term = db.first('SELECT id FROM terms ORDER BY starts LIMIT 1');
  if (term == null) return;
  final t = b(term['id']);
  final streams = {
    for (final r in db.select('SELECT s.id, s.name, g.name AS grade, g.id AS gid FROM streams s JOIN grades g ON g.id = s.grade'))
      '${(r['grade'] as String).replaceAll('Grade ', '')} ${r['name']}': (b(r['id']), b(r['gid'])),
  };
  List<Uint8List> kids(String stream) => [
    for (final r in db.select('SELECT student FROM placements WHERE stream = ? ORDER BY student', [streams[stream]!.$1])) b(r['student']),
  ];
  Uint8List staff(String name) => b(db.value('SELECT id FROM users WHERE name = ?', [name]));
  final nurse = staff('Halima Yusuf'), deputy = staff('Esther Wambui'), peter = staff('Peter Otieno'), bursar = staff('James Kamau'), ruth = staff('Ruth Chebet');

  // exams and papers
  final opener = s.id(), mid = s.id();
  s.ins('exams', {
    'id': opener,
    'name': 'Opener exam',
    'term': t,
    'starts': ms - 25 * day,
    'ends': ms - 22 * day,
    'status': 3,
    'staff': deputy,
    'created': ms - 40 * day,
    'updated': ms,
  });
  s.ins('exams', {
    'id': mid,
    'name': 'Mid-term exam',
    'term': t,
    'starts': ms + 20 * day,
    'ends': ms + 23 * day,
    'status': 1,
    'staff': deputy,
    'created': ms - 10 * day,
    'updated': ms,
  });
  for (final g in db.select('SELECT id FROM grades')) {
    var i = 0;
    for (final sub in db.select('SELECT id FROM subjects WHERE grade = ? ORDER BY position', [g['id']])) {
      s.ins('papers', {'id': s.id(), 'exam': opener, 'grade': g['id'], 'subject': sub['id'], 'marks': 50, 'date': ms - (25 - i % 4) * day});
      s.ins('papers', {'id': s.id(), 'exam': mid, 'grade': g['id'], 'subject': sub['id'], 'marks': 100, 'date': ms + (20 + i % 4) * day});
      i++;
    }
  }
  // 7 Blue reports (from demo.dart) belong to the opener; all but two have comments
  final blue = db.select('SELECT id, student FROM reports WHERE term = ? ORDER BY rank', [t]);
  for (var i = 0; i < blue.length; i++) {
    db.execute('UPDATE reports SET exam = ?, comment = ? WHERE id = ?', [
      opener,
      i < blue.length - 2 ? 'Works hard and helps others. Keep practising graphs.' : null,
      blue[i]['id'],
    ]);
  }
  for (final (cls, status) in [('7 Red', 0), ('8 Red', 1)]) {
    final list = kids(cls);
    for (var i = 0; i < list.length; i++) {
      s.ins('reports', {
        'id': s.id(),
        'student': list[i],
        'term': t,
        'exam': opener,
        'stream': streams[cls]!.$1,
        'mean': 5200 + (i * 137) % 3800,
        'rank': i + 1,
        'cohort': list.length,
        'comment': 'A steady term. Reads more at home.',
        'status': status,
        'published': status == 1 ? ms - 3 * day : null,
        'updated': ms - day,
      });
    }
  }

  // fees: more structures (one draft), payments held as credit (every payment has a student), a failed M-Pesa request, a second waiver
  final g8 = streams['8 Red']!.$2, g7 = streams['7 Blue']!.$2;
  final str8 = s.id(), boarding = s.id();
  s.ins('structures', {
    'id': str8,
    'name': 'Grade 8 Day Term 1',
    'term': t,
    'resource': 1,
    'object': g8,
    'due': ms + 10 * day,
    'status': 1,
    'staff': bursar,
    'created': ms - 30 * day,
    'updated': ms,
  });
  s.ins('structures', {
    'id': boarding,
    'name': 'Grade 7 Boarding Term 1',
    'term': t,
    'resource': 1,
    'object': g7,
    'due': ms + 12 * day,
    'status': 0,
    'staff': bursar,
    'created': ms - 2 * day,
    'updated': ms,
  });
  var p = 0;
  for (final f in [('Tuition', 2000000, 0), ('Lunch', 450000, 0), ('Exam fee', 80000, 0), ('School trip', 150000, 1)]) {
    s.ins('fees', {'id': s.id(), 'structure': str8, 'name': f.$1, 'amount': f.$2, 'optional': f.$3, 'position': p++});
  }
  p = 0;
  for (final f in [('Tuition', 1800000, 0), ('Boarding', 800000, 0), ('Meals', 300000, 0), ('Transport', 500000, 1)]) {
    s.ins('fees', {'id': s.id(), 'structure': boarding, 'name': f.$1, 'amount': f.$2, 'optional': f.$3, 'position': p++});
  }
  final amina = b(db.value("SELECT id FROM students WHERE name = 'Amina Achieng'"));
  final myPhone = (db.value('SELECT phone FROM users WHERE id = ?', [me]) as String?) ?? '';
  final local = myPhone.startsWith('+254') ? '0${myPhone.substring(4)}' : myPhone;
  final blue7 = kids('7 Blue');
  final adm = db.value('SELECT number FROM students WHERE id = ?', [blue7[5]]);
  s.ins('payments', {
    'id': s.id(),
    'student': amina,
    'amount': 1200000,
    'method': 1,
    'reference': 'SAK7X2Q9LM',
    'payer': '$local · GRACE ACHIENG',
    'paid': ms - 3 * 3600000,
    'status': 1,
    'created': ms,
  });
  s.ins('payments', {
    'id': s.id(),
    'student': blue7[5],
    'amount': 350000,
    'method': 2,
    'reference': 'EQ448120 $adm FEES',
    'payer': 'Equity deposit slip',
    'paid': ms - 26 * 3600000,
    'status': 1,
    'created': ms,
  });
  s.ins('requests', {
    'id': s.id(),
    'checkout': 'ws_CO_1912',
    'student': amina,
    'phone': myPhone,
    'amount': 500000,
    'status': 3,
    'result': '1032 Request cancelled by user',
    'user': me,
    'created': ms - 5 * 3600000,
    'updated': ms - 5 * 3600000,
  });
  s.ins('waivers', {'id': s.id(), 'student': blue7[8], 'kind': 0, 'amount': 600000, 'line': 'Transport', 'starts': t, 'reason': 'Two siblings in school', 'created': ms - day});

  // notices: a draft with a grade target, reads for the published ones
  final draft = s.id();
  s.ins('notices', {
    'id': draft,
    'title': 'Grade 8 exam fees',
    'body': 'National exam registration closes on 30 January. Please pay the registration fee with the school paybill by 26 January.',
    'audience': 2,
    'pinned': 0,
    'staff': me,
    'created': ms - 3600000,
    'updated': ms - 3600000,
  });
  s.ins('targets', {'notice': draft, 'resource': 1, 'object': g8});
  final staffIds = [for (final r in db.select('SELECT user FROM staff')) b(r['user'])];
  for (final nt in db.select('SELECT id FROM notices WHERE published IS NOT NULL')) {
    s.ins('targets', {'notice': nt['id'], 'resource': 0, 'object': bytesOf('64b000000000000000000001')});
    for (final u in staffIds.take(3)) {
      if (sameId(u, me)) continue;
      s.ins('reads', {'notice': nt['id'], 'user': u, 'read': ms - 3600000});
    }
  }

  // health: two students resting in the sick bay now (outcome 3), more visits, conditions
  db.execute("UPDATE visits SET outcome = 3, treatment = 'Paracetamol 250 mg', time = ? WHERE complaint LIKE 'Headache%'", [ms - 50 * 60000]);
  final red8 = kids('8 Red'), red7 = kids('7 Red');
  s.ins('visits', {'id': s.id(), 'student': red7[4], 'complaint': 'Stomach ache', 'outcome': 3, 'staff': nurse, 'time': ms - 20 * 60000, 'updated': ms});
  s.ins('visits', {
    'id': s.id(),
    'student': red8[2],
    'complaint': 'Twisted ankle at games',
    'treatment': 'Ice and bandage',
    'outcome': 0,
    'staff': nurse,
    'time': ms - 2 * day,
    'updated': ms,
  });
  s.ins('visits', {
    'id': s.id(),
    'student': blue7[3],
    'complaint': 'Fever 38.9',
    'treatment': 'Paracetamol, rested',
    'outcome': 1,
    'notified': ms - 3 * day,
    'staff': nurse,
    'time': ms - 3 * day,
    'updated': ms,
  });
  s.ins('conditions', {
    'id': s.id(),
    'student': red8[6],
    'kind': 0,
    'name': 'Severe peanut allergy',
    'severity': 2,
    'notes': 'EpiPen in the office',
    'staff': nurse,
    'created': ms - 90 * day,
    'updated': ms,
  });
  s.ins('conditions', {
    'id': s.id(),
    'student': red7[9],
    'kind': 1,
    'name': 'Asthma',
    'severity': 2,
    'notes': 'Inhaler in the bag',
    'staff': nurse,
    'created': ms - 60 * day,
    'updated': ms,
  });
  s.ins('conditions', {
    'id': s.id(),
    'student': amina,
    'kind': 1,
    'name': 'Mild asthma',
    'severity': 0,
    'notes': 'Inhaler in her bag',
    'staff': nurse,
    'created': ms - 20 * day,
    'updated': ms,
  });
  s.ins('conditions', {'id': s.id(), 'student': blue7[10], 'kind': 2, 'name': 'Daily antihistamine', 'severity': 1, 'staff': nurse, 'created': ms - 20 * day, 'updated': ms});

  // discipline: one decided but guardians not told, one told and still open, two closed
  final e1 = s.id(), e2 = s.id();
  s.ins('incidents', {
    'id': s.id(),
    'event': e1,
    'student': red7[7],
    'kind': 0,
    'description': 'Phone in class',
    'action': 1,
    'status': 0,
    'staff': ruth,
    'created': ms - day,
    'updated': ms,
  });
  s.ins('incidents', {
    'id': s.id(),
    'event': e2,
    'student': blue7[12],
    'kind': 2,
    'description': 'Late to class 3 times',
    'action': 0,
    'notified': ms - 2 * day,
    'status': 0,
    'staff': me,
    'created': ms - 3 * day,
    'updated': ms,
  });
  s.ins('incidents', {
    'id': s.id(),
    'event': s.id(),
    'student': red8[11],
    'kind': 0,
    'description': 'Missed homework three times',
    'action': 1,
    'notified': ms - 8 * day,
    'status': 1,
    'staff': peter,
    'created': ms - 9 * day,
    'updated': ms,
  });
  s.ins('incidents', {
    'id': s.id(),
    'event': s.id(),
    'student': red8[14],
    'kind': 3,
    'description': 'Broke a window with a ball',
    'action': 2,
    'notified': ms - 12 * day,
    'status': 1,
    'staff': peter,
    'created': ms - 12 * day,
    'updated': ms,
  });
}

/// Enough teaching for "Make a draft automatically" to give a realistic week: every class has five
/// subjects (32 of its 40 lesson periods), two more teachers take Kiswahili and Social Studies, and
/// Ruth Chebet (Science everywhere, Maths in 8 Red) is busy, so the solver has real work to do.
void seedTimetable(Seed s, Uint8List me) {
  final db = s.db;
  final ms = s.ms;
  // more lessons for the subjects demo.dart allocates: (weekly, doubles)
  const plan = {'Mathematics': (7, 1), 'English': (7, 1), 'Integrated Science': (7, 2)};
  plan.forEach((name, v) {
    db.execute('UPDATE allocations SET weekly = ?, doubles = ? WHERE subject IN (SELECT id FROM subjects WHERE name = ?)', [v.$1, v.$2, name]);
  });
  Uint8List teacher(String name, String phone) {
    final id = s.id();
    s.ins('users', {'id': id, 'name': name, 'phone': phone});
    s.ins('memberships', {'user': id, 'owner': 0, 'status': 1, 'created': ms - 250 * 86400000, 'updated': ms});
    s.ins('staff', {'user': id, 'title': 'Teacher', 'status': 0, 'created': ms, 'updated': ms});
    s.ins('teachers', {'user': id, 'created': ms});
    return id;
  }

  final samuel = teacher('Samuel Kiptoo', '+254700000203');
  final naomi = teacher('Naomi Wanjiru', '+254700000204');
  for (final r in db.select('SELECT s.id, s.grade FROM streams s JOIN grades g ON g.id = s.grade WHERE g.name IN (?, ?)', ['Grade 7', 'Grade 8'])) {
    for (final (subject, who, weekly, doubles) in [('Kiswahili', samuel, 6, 1), ('Social Studies', naomi, 5, 0)]) {
      final sub = db.value('SELECT id FROM subjects WHERE grade = ? AND name = ?', [r['grade'], subject]);
      if (sub == null) continue;
      s.ins('allocations', {'id': s.id(), 'stream': r['id'], 'subject': sub, 'teacher': who, 'weekly': weekly, 'doubles': doubles, 'created': ms});
    }
  }
}

/// Transfers in every state the screens show, and M-Pesa prompts that were paid or not answered.
/// Amina (the user's own child): released, waiting for her guardian to approve. Someone who owes:
/// held for fees. Someone ready with a code. A student who arrived from Hillside. One cancelled.
void seedTransfers(Seed s, Uint8List me) {
  final db = s.db;
  const day = 86400000;
  final ms = s.ms;
  Uint8List? one(String sql) => db.value(sql) as Uint8List?;
  final amina = one("SELECT id FROM students WHERE name = 'Amina Achieng'");
  final owing = one(
    "SELECT i.student FROM invoices i JOIN students st ON st.id = i.student WHERE st.name != 'Amina Achieng' AND i.status IN (0, 1) "
    'AND i.total - i.waived - coalesce((SELECT sum(amount) FROM settlements WHERE invoice = i.id), 0) > 0 ORDER BY st.name LIMIT 1',
  );
  final others = [
    for (final r in db.select(
      "SELECT st.id FROM students st JOIN placements p ON p.student = st.id AND p.\"left\" IS NULL WHERE st.name NOT LIKE '% Achieng' ORDER BY st.number DESC LIMIT 6",
    ))
      r['id'] as Uint8List,
  ]..removeWhere((x) => owing != null && hexOf(x) == hexOf(owing));
  void t(Uint8List? student, {int way = 0, required int status, String? code, String? school, bool health = true, bool incidents = false, required int ago}) {
    if (student == null) return;
    s.ins('transfers', {
      'id': newId(),
      'student': student,
      'way': way,
      'school': school,
      'code': code,
      'health': health ? 1 : 0,
      'incidents': incidents ? 1 : 0,
      'status': status,
      'user': me,
      'expires': ms - ago + 30 * day,
      'created': ms - ago,
      'updated': ms - ago ~/ 2,
    });
  }

  t(amina, status: 0, ago: day);
  t(owing, status: 1, ago: 2 * day);
  if (others.isNotEmpty) t(others[0], status: 3, code: 'K7QM-3XRP', incidents: true, ago: 3 * day);
  if (others.length > 1) {
    t(others[1], way: 1, status: 4, school: 'Hillside Junior School', ago: 4 * day);
    db.execute('UPDATE students SET created = ? WHERE id = ?', [ms - 2 * day, others[1]]);
  }
  if (others.length > 2) t(others[2], status: 5, ago: 6 * day);

  // M-Pesa: a prompt nobody answered (send again from Fees) and an old cancelled one
  if (others.length > 3) {
    s.ins('requests', {
      'id': newId(),
      'checkout': 'ws_CO_2004',
      'student': others[3],
      'phone': '+254722000418',
      'amount': 1200000,
      'status': 4,
      'user': me,
      'created': ms - 3 * 3600000,
      'updated': ms - 3 * 3600000 + 180000,
    });
  }
  if (amina != null) {
    s.ins('requests', {
      'id': newId(),
      'checkout': 'ws_CO_1877',
      'student': amina,
      'phone': '+254711000345',
      'amount': 300000,
      'status': 2,
      'user': me,
      'created': ms - 30 * day,
      'updated': ms - 30 * day,
    });
  }
}

/// Hillside (the user is only a parent there): Zawadi's transfer is ready, with the code to give.
void seedHillsideTransfer(Seed s, Uint8List kid, Uint8List me) {
  s.ins('transfers', {
    'id': newId(),
    'student': kid,
    'way': 0,
    'code': 'HJ4P-82QD',
    'health': 1,
    'incidents': 0,
    'status': 3,
    'user': me,
    'expires': s.ms + 25 * 86400000,
    'created': s.ms - 5 * 86400000,
    'updated': s.ms - 3600000,
  });
}

/// Pay for the sample school: what is paid, a salary run paid by simulated M-Pesa, a loan being paid back and one waiting, and a payout waiting to be approved.
void seedPay(Seed s, Uint8List me) {
  final db = s.db;
  Uint8List? userOf(String name) => db.value('SELECT id FROM users WHERE name = ?', [name]) as Uint8List?;
  final ruth = userOf('Ruth Chebet'), peter = userOf('Peter Otieno'), james = userOf('James Kamau'), head = userOf('Esther Wambui');
  if (ruth == null || peter == null || james == null || head == null) return;
  const day = 86400000;
  final last = DateTime(s.now.year, s.now.month - 1);
  final lastMonth = last.year * 100 + last.month;
  final next = DateTime(s.now.year, s.now.month + 1);
  final nextMonth = next.year * 100 + next.month;
  final basics = {me: 9000000, ruth: 7500000, peter: 8000000, james: 7000000, head: 12000000};
  for (final e in basics.entries) {
    if (db.value('SELECT count(*) FROM staff WHERE user = ?', [e.key]) == 0) s.ins('staff', {'user': e.key, 'title': 'Teacher', 'status': 0, 'created': s.ms, 'updated': s.ms});
    s.ins('pay', {'user': e.key, 'basic': e.value, 'staff': head, 'updated': s.ms});
  }
  s.ins('payrules', {'id': bytesOf(demoSunrise), 'cap': 100, 'open': 1, 'months': 12, 'staff': head, 'updated': s.ms});
  s.ins('loanlimits', {'id': bytesOf(demoSunrise), 'months': 3, 'staff': head, 'created': s.ms, 'updated': s.ms});
  // last month: a run paid by simulated M-Pesa, with a loan instalment taken from Ruth's pay
  final run = s.id();
  s.ins('runs', {'id': run, 'month': lastMonth, 'status': 2, 'creator': head, 'approver': me, 'payer': me, 'paid': s.ms - 20 * day, 'method': 1, 'created': s.ms - 30 * day, 'total': 9000000 + 7500000 - 500000, 'updated': s.ms});
  final loan = s.id();
  final loan2 = s.id();
  s.ins('payslips', {'run': run, 'user': me, 'basic': 9000000, 'allowances': 0, 'deductions': 0, 'net': 9000000, 'lines': '[]', 'expense': s.id()});
  s.ins('payslips', {
    'run': run, 'user': ruth, 'basic': 7500000, 'allowances': 0, 'deductions': 500000, 'net': 7000000,
    'lines': '[[3,"Loan instalment: School fees (left after: 45000.00)",500000]]', 'expense': s.id(),
  });
  for (final (u, net, receipt) in [(me, 9000000, 'SIMA1B2C3D'), (ruth, 7000000, 'SIME4F5G6H')]) {
    s.ins('disbursements', {
      'id': s.id(), 'purpose': 0, 'run': run, 'user': u, 'provider': 2, 'method': 1, 'entitlement': net, 'amount': net, 'carry': 0, 'state': 4, 'attempt': 1,
      'hint': '+254••••123', 'receipt': receipt, 'flag': 0, 'preparer': head, 'approver': peter, 'approved': s.ms - 21 * day, 'sender': james, 'sent': s.ms - 20 * day, 'settled': s.ms - 20 * day,
      'checks': 0, 'created': s.ms - 22 * day, 'updated': s.ms - 20 * day,
    });
  }
  // Ruth's loan: 50,000 at 5,000 a month, being paid back
  s.ins('staffloans', {
    'id': loan, 'user': ruth, 'by': ruth, 'asked': 5000000, 'amount': 5000000, 'monthly': 500000, 'months': 10, 'first': lastMonth, 'reason': 'School fees', 'status': 3,
    'approver': head, 'approved': s.ms - 40 * day, 'accepted': s.ms - 39 * day, 'payer': me, 'paid': s.ms - 38 * day, 'method': 1, 'reference': 'SIMLOAN01', 'left': 4500000, 'created': s.ms - 41 * day, 'updated': s.ms - 20 * day,
  });
  s.ins('loanevents', {'id': s.id(), 'loan': loan, 'kind': 6, 'amount': 5000000, 'created': s.ms - 39 * day, 'reason': 'KES 5,000 a month'});
  s.ins('loanevents', {'id': s.id(), 'loan': loan, 'kind': 1, 'amount': 500000, 'due': 500000, 'month': lastMonth, 'run': run, 'created': s.ms - 30 * day});
  // James asks for 52,000 at 5,000 a month: 10 months of 5,000 and a last one of 2,000
  s.ins('staffloans', {
    'id': loan2, 'user': james, 'by': james, 'asked': 5200000, 'amount': 5200000, 'monthly': 500000, 'months': 11, 'first': nextMonth, 'reason': 'A motorbike for the school run', 'status': 0, 'left': 0, 'created': s.ms - 2 * day, 'updated': s.ms - 2 * day,
  });
  // this month: a draft run is not shown to staff; one payout waits for approval (an advance for Peter)
  final adv = s.id();
  s.ins('advances', {'id': adv, 'user': peter, 'asked': 3000000, 'amount': 3000000, 'months': 3, 'reason': 'Rent', 'status': 1, 'approver': head, 'approved': s.ms - day, 'left': 0, 'created': s.ms - 3 * day, 'updated': s.ms - day});
  s.ins('disbursements', {
    'id': s.id(), 'purpose': 1, 'ref': adv, 'user': peter, 'provider': 2, 'method': 1, 'entitlement': 3000000, 'amount': 3000000, 'carry': 0, 'state': 0, 'attempt': 1,
    'hint': '+254••••456', 'flag': 0, 'preparer': head, 'checks': 0, 'created': s.ms - day, 'updated': s.ms - day,
  });
  s.ins('payset', {'id': bytesOf(demoSunrise), 'enabled': 0, 'paused': 0, 'per': 0, 'day': 0, 'updated': s.ms});
  seedReceipts(s, me, run: run, loan: loan, ruth: ruth, peter: peter, james: james, head: head);
}

/// A few payments marked paid, and one dispute that needs the viewer: an advance paid by hand with no reference, which they say never came; finance answered.
void seedReceipts(Seed s, Uint8List me, {required Uint8List run, required Uint8List loan, required Uint8List ruth, required Uint8List peter, required Uint8List james, required Uint8List head}) {
  const day = 86400000;
  String h(Uint8List u) => hexOf(u);
  void receipt(Uint8List id, Uint8List user, int kind, Uint8List ref, int amount, int provider, int paid, {String? reference, String? hint, int? method, required List<Uint8List> by, int? confirmed, Uint8List? dispute}) {
    s.ins('payreceipts', {
      'id': id, 'key': '$kind:${h(ref)}:${h(user)}', 'user': user, 'kind': kind, 'ref': ref, 'amount': amount, 'provider': provider, 'method': method, 'paid': paid, 'reference': reference, 'hint': hint,
      'handlers': by.map(h).join(','), 'state': 0, 'confirmed': confirmed, 'dispute': dispute, 'created': paid, 'updated': s.ms,
    });
  }

  // this month's school pay, sent by simulated M-Pesa
  receipt(s.id(), me, 0, run, 9000000, 2, s.ms - 20 * day, reference: 'SIMA1B2C3D', hint: '+254••••123', by: [james, head, peter], confirmed: s.ms - 19 * day);
  receipt(s.id(), ruth, 0, run, 7000000, 2, s.ms - 20 * day, reference: 'SIME4F5G6H', hint: '+254••••123', by: [james, head, peter]);
  receipt(s.id(), ruth, 2, loan, 5000000, 2, s.ms - 38 * day, reference: 'SIMLOAN01', hint: '+254••••123', by: [head, peter]);
  // an advance paid to the viewer in cash, with nothing written down: they say it never came, and finance answered
  final adv = s.id(), rec = s.id(), dispute = s.id();
  s.ins('advances', {'id': adv, 'user': me, 'asked': 2000000, 'amount': 2000000, 'months': 2, 'reason': 'Medical', 'status': 2, 'left': 2000000, 'approver': peter, 'approved': s.ms - 14 * day, 'payer': head, 'paid': s.ms - 12 * day, 'method': 0, 'created': s.ms - 15 * day, 'updated': s.ms - 12 * day});
  receipt(rec, me, 1, adv, 2000000, 0, s.ms - 12 * day, method: 0, by: [head, peter], dispute: dispute);
  s.ins('disputes', {
    'id': dispute, 'number': 1, 'user': me, 'receipt': rec, 'kind': 1, 'ref': adv, 'amount': 2000000, 'claim': 0, 'status': 1, 'slot': 'p:${h(rec)}', 'opener': me, 'opened': s.ms - 5 * day, 'since': s.ms - 4 * day, 'answered': s.ms - 4 * day,
    'disagreed': 0, 'reopens': 0, 'credit': 0, 'refunded': 0, 'planned': 0, 'recover': 0, 'ask': 0, 'updated': s.ms - 4 * day,
  });
  void step(int kind, Uint8List? who, int at, {String? text, String? reference, int? amount}) =>
      s.ins('disputesteps', {'id': s.id(), 'dispute': dispute, 'user': me, 'kind': kind, 'who': who, 'at': at, 'text': text, 'reference': reference, 'amount': amount, 'picture': 0});
  step(0, me, s.ms - 5 * day, text: 'It never arrived. I was not there that day.');
  step(3, ruth, s.ms - 4 * day, text: 'The cash was counted out on the 12th in the bursar\'s office and the book was signed. Please check the page again.', reference: 'Cash book p. 14', amount: 2000000);
}
