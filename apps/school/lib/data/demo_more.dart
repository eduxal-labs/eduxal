// Extra sample rows for Sunrise Academy, one function per area so sections can add what their
// screens need without touching demo.dart. Called inside the seeding transaction.

import 'dart:typed_data';

import 'ids.dart';
import 'demo.dart';

void seedMore(Seed s, Uint8List me) {
  seedChildren(s, me);
  seedClasses(s, me);
  seedOfficeA(s, me);
  seedOfficeB(s, me);
}

void seedChildren(Seed s, Uint8List me) {}
void seedClasses(Seed s, Uint8List me) {}
void seedOfficeA(Seed s, Uint8List me) {}

/// Office > Exams, Fees, Notices, Health, Discipline: exams with papers, report comments, more
/// structures and unmatched payments, a draft notice with targets and reads, sick-bay visits and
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

  // fees: more structures (one draft), unmatched payments, a failed M-Pesa request, a second waiver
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
  final zero = Uint8List(12);
  s.ins('payments', {
    'id': s.id(),
    'student': zero,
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
    'student': zero,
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
