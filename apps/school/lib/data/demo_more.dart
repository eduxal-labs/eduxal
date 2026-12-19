// Extra sample rows for Sunrise Academy, one function per area so sections can add what their
// screens need without touching demo.dart. Called inside the seeding transaction.

import 'dart:typed_data';

import 'demo.dart';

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

void seedClasses(Seed s, Uint8List me) {}
void seedOfficeA(Seed s, Uint8List me) {}
void seedOfficeB(Seed s, Uint8List me) {}
