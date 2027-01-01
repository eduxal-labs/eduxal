// Demo mode (--dart-define=DEMO=true): signs in a sample user and fills two sample schools on the
// device, so every screen can be seen and tested without a server. Sunrise Academy: the user is an
// owner who teaches Maths and is the parent of Amina (so every section shows). Hillside Junior:
// the user is only a parent (single page, no bar). All names and numbers are invented.

import 'dart:math';
import 'dart:typed_data';

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'term_words.dart';

import '../env.dart';
import '../session.dart';
import 'access.dart';
import 'catalogue.dart';
import 'db.dart';
import 'demo_more.dart';
import 'demo_online.dart';
import 'ids.dart';

const demoMe = '64a000000000000000000001';
const demoSunrise = '64b000000000000000000001';
const demoHillside = '64b000000000000000000002';

/// A school just registered: only its owner, nothing else (to see every empty state).
const demoBlank = '64b000000000000000000004';

/// A school with only its owner and the current term (to see every empty section inside a term).
const demoFresh = '64b000000000000000000005';

class Demo {
  static Future<void> install(Session s) async {
    if (s.tokens.value == null) {
      await s.tokens.set(const Tokens(access: 'demo', refresh: 'demo', expires: 0));
    }
    s.user.putJson('account', {
      'id': demoMe,
      'name': 'Grace Achieng',
      'phone': '+254711000345',
      'email': 'grace@example.com',
      'terms': DateTime(2026, 9, 1).millisecondsSinceEpoch,
    });
    s.user.setSchools([
      {'school': demoSunrise, 'name': 'Sunrise Academy', 'owner': 1, 'status': 1, 'school_status': 1, 'country': 'KE'},
      {'school': demoHillside, 'name': 'Hillside Junior School', 'owner': 0, 'status': 1, 'school_status': 1, 'country': 'KE'},
      {'school': demoBlank, 'name': 'Maple Grove School', 'owner': 1, 'status': 1, 'school_status': 1, 'country': 'KE'},
      if (startAt.startsWith('fresh')) {'school': demoFresh, 'name': 'Cedar Hill School', 'owner': 1, 'status': 1, 'school_status': 1, 'country': 'KE'},
      {'school': '64b000000000000000000003', 'name': 'Baraka Girls High', 'owner': 0, 'status': 0, 'school_status': 1, 'country': 'KE'},
      if (demoOnlineOpen) {'school': demoOnline, 'name': 'Eduxal Online School', 'kind': 1, 'owner': demoFamily ? 0 : 1, 'status': 1, 'school_status': 1, 'country': 'KE'},
    ]);
    s.user.putJson('ready:$demoSunrise', {'owner': true, 'user': demoMe, 'can': []});
    s.user.putJson('ready:$demoHillside', {'owner': false, 'user': demoMe, 'can': _guardianCan()});
    final sun = s.school(demoSunrise).db;
    if (sun.count('SELECT count(*) FROM students') == 0) _sunrise(sun);
    s.user.putJson('ready:$demoBlank', {'owner': true, 'user': demoMe, 'can': []});
    final blank = s.school(demoBlank).db;
    if (blank.count('SELECT count(*) FROM users') == 0) {
      final b = Seed(blank);
      blank.tx(() {
        b.ins('users', {'id': bytesOf(demoMe), 'name': 'Grace Achieng', 'phone': '+254711000345'});
        b.ins('memberships', {'user': bytesOf(demoMe), 'owner': 1, 'status': 1, 'created': b.ms, 'updated': b.ms});
      });
    }
    if (startAt.startsWith('fresh')) {
      s.user.putJson('ready:$demoFresh', {'owner': true, 'user': demoMe, 'can': []});
      final fresh = s.school(demoFresh).db;
      if (fresh.count('SELECT count(*) FROM users') == 0) {
        final b = Seed(fresh);
        fresh.tx(() {
          b.ins('users', {'id': bytesOf(demoMe), 'name': 'Grace Achieng', 'phone': '+254711000345'});
          b.ins('memberships', {'user': bytesOf(demoMe), 'owner': 1, 'status': 1, 'created': b.ms, 'updated': b.ms});
          final yearId = b.id();
          b.ins('years', {'id': yearId, 'name': '${b.now.year}', 'number': b.now.year, 'starts': b.ms - 30 * 86400000, 'ends': b.ms + 160 * 86400000, 'created': b.ms, 'updated': b.ms});
          b.ins('terms', {
            'id': b.id(),
            'academic': yearId,
            'year': b.now.year,
            'number': 1,
            'name': termTitle(1, '${b.now.year}'),
            'starts': b.ms - 30 * 86400000,
            'ends': b.ms + 60 * 86400000,
            'created': b.ms,
          });
        });
      }
    }
    final hill = s.school(demoHillside).db;
    if (hill.count('SELECT count(*) FROM students') == 0) _hillside(hill);
    if (demoOnlineOpen) {
      s.user.putJson('ready:$demoOnline', {'owner': !demoFamily, 'user': demoMe, 'can': demoFamily ? onlineFamilyCan() : const []});
      final online = s.school(demoOnline).db;
      if (online.count('SELECT count(*) FROM students') == 0) seedOnline(online);
    }
  }
}

/// Hillside's Ready grants for a guardian: the Guardian role is held by everyone in the school and
/// its lines apply only for students they are a guardian of (relation 1); Member's own lines.
List<Map<String, Object?>> _guardianCan() {
  final cat = Catalogue.current;
  if (cat == null) return const [];
  final lines = [
    ('students', ['list', 'view'], 1, null),
    ('attendance', ['view', 'reason'], 1, null),
    ('reports', ['view'], 1, null),
    ('invoices', ['list', 'view'], 1, null),
    ('notices', ['list'], 1, null),
    ('memberships', ['view'], null, 0),
  ];
  return [
    for (final (t, actions, rule, guard) in lines)
      for (final a in actions)
        if (cat.table(t)?.action(a) case final act?) Grant(cat.table(t)!.id, act.id, 0, null, guard, rule).toJson(),
  ];
}

class Seed {
  Seed(this.db);
  final Db db;
  int _n = 1;
  final now = DateTime.now();
  late final int today = DateTime.utc(now.year, now.month, now.day).millisecondsSinceEpoch;
  int get ms => now.millisecondsSinceEpoch;

  Uint8List id([String prefix = '65']) {
    final h = '$prefix${(_n++).toRadixString(16).padLeft(22, '0')}';
    return bytesOf(h);
  }

  final _notNull = <String, List<(String, String)>>{};

  /// Inserts a row, filling NOT NULL columns the sample leaves out (0, '', zero id).
  void ins(String table, Map<String, Object?> row0) {
    final cols = _notNull.putIfAbsent(
      table,
      () => [
        for (final c in db.select('PRAGMA table_info("$table")'))
          if (c['notnull'] == 1) (c['name'] as String, (c['type'] as String).toUpperCase()),
      ],
    );
    final row = {...row0};
    for (final c in cols) {
      if (row[c.$1] == null)
        row[c.$1] = c.$2 == 'BLOB'
            ? Uint8List(12)
            : c.$2 == 'TEXT'
            ? ''
            : (c.$1 == 'created' || c.$1 == 'updated' ? ms : 0);
    }
    db.execute('INSERT OR REPLACE INTO "$table" (${row.keys.map((k) => '"$k"').join(', ')}) VALUES (${List.filled(row.length, '?').join(', ')})', row.values.toList());
  }
}

const _first = [
  'Amina',
  'Baraka',
  'Cynthia',
  'Daniel',
  'Esther',
  'Farid',
  'Gloria',
  'Hassan',
  'Irene',
  'John',
  'Kendi',
  'Liam',
  'Mercy',
  'Noah',
  'Olive',
  'Peter',
  'Queen',
  'Ryan',
  'Salma',
  'Tom',
  'Uma',
  'Victor',
  'Wendy',
  'Xavier',
  'Yusuf',
  'Zainab',
  'Abel',
  'Beth',
  'Chris',
  'Diana',
  'Eli',
  'Faith',
  'George',
  'Hope',
  'Ian',
  'Joy',
  'Ken',
  'Lucy',
];
const _last = [
  'Otieno',
  'Mutua',
  'Wafula',
  'Kiprop',
  'Njeri',
  'Ali',
  'Achieng',
  'Omar',
  'Chebet',
  'Kamau',
  'Mwende',
  'Odhiambo',
  'Wanjiku',
  'Barasa',
  'Nyambura',
  'Korir',
  'Atieno',
  'Mwangi',
  'Abdi',
];

void _sunrise(Db db) {
  final s = Seed(db);
  final me = bytesOf(demoMe);
  final r = Random(7);
  db.tx(() {
    // people
    final staff = <String, Uint8List>{'Grace Achieng': me, 'Peter Otieno': s.id(), 'James Kamau': s.id(), 'Halima Yusuf': s.id(), 'Ruth Chebet': s.id(), 'Esther Wambui': s.id()};
    final titles = {
      'Grace Achieng': 'Director',
      'Peter Otieno': 'Teacher',
      'James Kamau': 'Bursar',
      'Halima Yusuf': 'School nurse',
      'Ruth Chebet': 'Teacher',
      'Esther Wambui': 'Deputy Principal',
    };
    var phone = 700000100;
    staff.forEach((name, uid) {
      s.ins('users', {'id': uid, 'name': name, 'phone': '+254${phone++}'});
      s.ins('memberships', {'user': uid, 'owner': name == 'Grace Achieng' ? 1 : 0, 'status': 1, 'created': s.ms - 200 * 86400000, 'updated': s.ms});
      s.ins('staff', {'user': uid, 'title': titles[name], 'status': 0, 'created': s.ms, 'updated': s.ms});
      if (titles[name] == 'Teacher' || name == 'Grace Achieng') s.ins('teachers', {'user': uid, 'created': s.ms});
    });
    final invited = s.id();
    s.ins('users', {'id': invited, 'name': 'Kevin Odhiambo', 'phone': '+254700000999'});
    s.ins('memberships', {'user': invited, 'owner': 0, 'status': 0, 'inviter': me, 'created': s.ms - 5 * 86400000, 'updated': s.ms});

    // roles (ids fixed like the defaults)
    // Subject teacher and Guardian are held by everyone in the school (relations kind 2); their
    // lines carry an "only where" condition (demo_more.dart).
    final roles = {
      'Manager': (s.id('66'), false),
      'Class teacher': (s.id('66'), false),
      'Subject teacher': (s.id('66'), true),
      'Guardian': (s.id('66'), true),
      'Bursar': (s.id('66'), false),
      'Nurse': (s.id('66'), false),
      'Register cover': (s.id('66'), false),
    };
    roles.forEach((name, v) {
      s.ins('roles', {'id': v.$1, 'name': name, 'locked': 0, 'enabled': 1, 'source': 0, 'created': s.ms});
      if (v.$2) s.ins('relations', {'role': v.$1, 'resource': 0, 'object': bytesOf(demoSunrise), 'kind': 2, 'holder': bytesOf(demoSunrise), 'created': s.ms});
    });

    // curriculum
    final cur = s.id();
    s.ins('curriculums', {'id': cur, 'name': 'CBC', 'ranking': 1, 'identifier': 'Assessment number', 'numeric': 0});
    final g7 = s.id(), g8 = s.id();
    s.ins('grades', {'id': g7, 'curriculum': cur, 'name': 'Grade 7', 'position': 7});
    s.ins('grades', {'id': g8, 'curriculum': cur, 'name': 'Grade 8', 'position': 8});
    final subj = <String, Uint8List>{};
    for (final g in [g7, g8]) {
      var p = 0;
      for (final n in ['Mathematics', 'English', 'Kiswahili', 'Integrated Science', 'Social Studies']) {
        final id = s.id();
        subj['${hexOf(g)}$n'] = id;
        s.ins('subjects', {'id': id, 'grade': g, 'name': n, 'position': p++});
      }
    }
    // bands
    var bp = 0;
    for (final b in [('A', 80, 100), ('B+', 70, 79), ('B', 60, 69), ('C', 50, 59), ('D', 0, 49)]) {
      s.ins('bands', {'id': s.id(), 'curriculum': cur, 'label': b.$1, 'min': b.$2, 'max': b.$3, 'points': 5 - bp, 'position': bp++});
    }

    // terms
    final y = s.now.year;
    final term = s.id();
    final yearId = s.id();
    s.ins('years', {'id': yearId, 'name': '$y', 'number': y, 'starts': s.ms - 30 * 86400000, 'ends': s.ms + 160 * 86400000, 'created': s.ms, 'updated': s.ms});
    s.ins('terms', {'id': term, 'academic': yearId, 'year': y, 'number': 1, 'name': termTitle(1, '$y'), 'starts': s.ms - 30 * 86400000, 'ends': s.ms + 60 * 86400000, 'created': s.ms});

    // bell schedule
    final sched = s.id();
    s.ins('schedules', {'id': sched, 'name': 'Main', 'created': s.ms});
    final periods = <Uint8List>[];
    final times = [
      (480, 520, 0),
      (520, 560, 0),
      (560, 580, 1),
      (580, 620, 0),
      (620, 660, 0),
      (660, 680, 1),
      (680, 720, 0),
      (720, 760, 0),
      (760, 820, 2),
      (820, 860, 0),
      (860, 900, 0),
    ];
    for (var i = 0; i < times.length; i++) {
      final pid = s.id();
      periods.add(pid);
      s.ins('periods', {
        'id': pid,
        'schedule': sched,
        'name': times[i].$3 == 0
            ? 'Period ${i + 1}'
            : times[i].$3 == 1
            ? 'Break'
            : 'Lunch',
        'starts': times[i].$1,
        'ends': times[i].$2,
        'kind': times[i].$3,
        'position': i + 1,
      });
    }

    // streams and students
    final streams = <String, Uint8List>{};
    for (final st in [('7 Blue', g7), ('7 Red', g7), ('8 Red', g8)]) {
      final id = s.id();
      streams[st.$1] = id;
      s.ins('streams', {'id': id, 'grade': st.$2, 'name': st.$1.split(' ')[1], 'year': y, 'schedule': sched, 'created': s.ms, 'updated': s.ms});
    }
    final students = <Uint8List>[];
    var adm = 2231;
    var fi = 0;
    final amina = s.id();
    streams.forEach((name, sid) {
      for (var i = 0; i < 24; i++) {
        final stu = (name == '7 Blue' && i == 0) ? amina : s.id();
        final nm = stu == amina ? 'Amina Achieng' : '${_first[fi % _first.length]} ${_last[(fi * 7) % _last.length]}';
        fi++;
        s.ins('students', {'id': stu, 'name': nm, 'number': adm++, 'gender': fi % 2, 'status': 0, 'created': s.ms - (fi < 4 ? 3 : 300) * 86400000, 'updated': s.ms});
        s.ins('placements', {'stream': sid, 'student': stu, 'joined': s.ms - 300 * 86400000});
        students.add(stu);
      }
    });
    s.ins('guardians', {'student': amina, 'user': me, 'kind': 0, 'primary': 1, 'fees': 1, 'pickup': 1, 'created': s.ms, 'updated': s.ms});

    // allocations: I teach Maths 7 Blue + 7 Red; Peter teaches English
    final alloc = <String, Uint8List>{};
    streams.forEach((name, sid) {
      final g = name.startsWith('7') ? g7 : g8;
      for (final sub in ['Mathematics', 'English', 'Integrated Science']) {
        final a = s.id();
        alloc['$name $sub'] = a;
        final teacher = sub == 'Mathematics' && name != '8 Red'
            ? me
            : sub == 'English'
            ? staff['Peter Otieno']!
            : staff['Ruth Chebet']!;
        s.ins('allocations', {'id': a, 'stream': sid, 'subject': subj['${hexOf(g)}$sub'], 'teacher': teacher, 'weekly': 5, 'doubles': 1, 'created': s.ms});
      }
    });
    // I am class teacher of 7 Blue
    s.ins('relations', {'role': roles['Class teacher']!.$1, 'resource': 2, 'object': streams['7 Blue'], 'kind': 0, 'holder': me, 'grantor': me, 'created': s.ms});
    s.ins('relations', {'role': roles['Bursar']!.$1, 'resource': 0, 'object': bytesOf(demoSunrise), 'kind': 0, 'holder': staff['James Kamau'], 'grantor': me, 'created': s.ms});
    s.ins('relations', {'role': roles['Nurse']!.$1, 'resource': 0, 'object': bytesOf(demoSunrise), 'kind': 0, 'holder': staff['Halima Yusuf'], 'grantor': me, 'created': s.ms});
    s.ins('relations', {
      'role': roles['Register cover']!.$1,
      'resource': 2,
      'object': streams['7 Red'],
      'kind': 0,
      'holder': staff['Peter Otieno'],
      'grantor': me,
      'expires': s.ms + 3 * 86400000,
      'created': s.ms,
    });

    // timetable (published): today's lessons for me
    final tt = s.id();
    s.ins('timetables', {'id': tt, 'term': term, 'name': termTitle(1, '$y'), 'status': 1, 'staff': me, 'created': s.ms, 'updated': s.ms});
    for (var d = 1; d <= 5; d++) {
      var p = 0;
      for (final k in alloc.keys) {
        if (p >= periods.length) break;
        while (p < periods.length && times[p].$3 != 0) {
          p++;
        }
        if (p >= periods.length) break;
        s.ins('slots', {
          'id': s.id(),
          'timetable': tt,
          'day': d,
          'period': periods[(p + d) % periods.length],
          'span': 1,
          'week': 0,
          'allocation': alloc[k],
          'room': 'Room ${(p % 9) + 1}',
        });
        p++;
      }
    }

    // assessments with AI marks to review
    final cat2 = s.id();
    s.ins('assessments', {
      'id': cat2,
      'allocation': alloc['7 Red Mathematics'],
      'kind': 0,
      'title': 'Maths CAT 2',
      'marks': 30,
      'due': s.ms - 86400000,
      'created': s.ms - 7 * 86400000,
      'updated': s.ms,
    });
    final hw = s.id();
    s.ins('homeworks', {
      'id': hw,
      'allocation': alloc['7 Blue Mathematics'],
      'title': 'Homework 3: Fractions',
      'marks': 20,
      'due': s.ms + 3600000,
      'created': s.ms - 3 * 86400000,
      'updated': s.ms,
    });
    var k = 0;
    for (final stu in students.sublist(24, 48)) {
      s.ins('results', {'student': stu, 'item': cat2, 'kind': 0, 'score': 12 + r.nextInt(18), 'marker': 0, 'status': k++ < 6 ? 1 : 2, 'updated': s.ms});
    }

    // register: 7 Blue not taken today; absent yesterday
    s.ins('registers', {'stream': streams['8 Red'], 'day': s.today, 'staff': staff['Ruth Chebet'], 'created': s.ms});
    s.ins('attendance', {'student': students[50], 'day': s.today, 'status': 0, 'reason': 'Sick', 'staff': staff['Ruth Chebet'], 'updated': s.ms});

    // fees
    final str = s.id();
    s.ins('structures', {
      'id': str,
      'name': 'Grade 7 Day Term 1',
      'term': term,
      'resource': 1,
      'object': g7,
      'due': s.ms + 10 * 86400000,
      'status': 1,
      'staff': staff['James Kamau'],
      'created': s.ms,
      'updated': s.ms,
    });
    final fees = <(Uint8List, String, int)>[];
    var fp = 0;
    for (final f in [('Tuition', 1800000, 0), ('Lunch', 450000, 0), ('Transport', 600000, 1)]) {
      final fid = s.id();
      fees.add((fid, f.$1, f.$2));
      s.ins('fees', {'id': fid, 'structure': str, 'name': f.$1, 'amount': f.$2, 'optional': f.$3, 'position': fp++});
    }
    var inv = 100000;
    for (final stu in students.sublist(0, 48)) {
      final iid = s.id();
      s.ins('invoices', {
        'id': iid,
        'student': stu,
        'structure': str,
        'number': inv++,
        'total': 2250000,
        'waived': 0,
        'due': s.ms + 10 * 86400000,
        'status': stu == amina ? 1 : r.nextInt(3),
        'created': s.ms,
        'updated': s.ms,
      });
      for (final f in fees.take(2)) {
        s.ins('items', {'id': s.id(), 'invoice': iid, 'fee': f.$1, 'name': f.$2, 'amount': f.$3});
      }
      if (stu == amina || r.nextBool()) {
        final pid = s.id();
        final amt = stu == amina ? 1000000 : 2250000;
        s.ins('payments', {
          'id': pid,
          'student': stu,
          'amount': amt,
          'method': 1,
          'reference': 'SLK${r.nextInt(999999)}',
          'payer': '+2547••••',
          'paid': s.ms - r.nextInt(5) * 3600000,
          'status': 0,
          'created': s.ms,
        });
        s.ins('settlements', {'payment': pid, 'invoice': iid, 'amount': amt, 'created': s.ms});
      }
    }
    s.ins('payments', {
      'id': s.id(),
      'student': students[1],
      'amount': 500000,
      'method': 1,
      'reference': 'SLK550210',
      'payer': 'MARY W 0722…',
      'paid': s.ms - 7200000,
      'status': 1,
      'created': s.ms,
    });
    s.ins('waivers', {
      'id': s.id(),
      'student': students[3],
      'kind': 2,
      'percent': 50,
      'line': 'Tuition',
      'sponsor': 'Rotary',
      'starts': term,
      'reason': 'Bursary',
      'created': s.ms,
    });

    // reports: draft opener reports
    for (final stu in students.sublist(0, 24)) {
      s.ins('reports', {
        'id': s.id(),
        'student': stu,
        'term': term,
        'stream': streams['7 Blue'],
        'mean': 5500 + r.nextInt(3500),
        'rank': 1 + r.nextInt(24),
        'cohort': 24,
        'status': stu == amina ? 1 : 0,
        'published': stu == amina ? s.ms - 2 * 86400000 : null,
        'updated': s.ms - 86400000,
      });
    }

    // health, discipline
    s.ins('visits', {
      'id': s.id(),
      'student': students[30],
      'complaint': 'Headache, fever 38.4',
      'outcome': 3,
      'staff': staff['Halima Yusuf'],
      'time': s.ms - 3600000,
      'updated': s.ms,
    });
    s.ins('visits', {
      'id': s.id(),
      'student': amina,
      'complaint': 'Grazed knee at games',
      'treatment': 'Cleaned and dressed',
      'outcome': 0,
      'staff': staff['Halima Yusuf'],
      'time': s.ms - 26 * 3600000,
      'updated': s.ms,
    });
    final ev = s.id();
    for (final stu in [students[60], students[61], students[62]]) {
      s.ins('incidents', {
        'id': s.id(),
        'event': ev,
        'student': stu,
        'kind': 0,
        'description': 'Fighting at lunch',
        'status': 0,
        'staff': staff['Peter Otieno'],
        'created': s.ms - 7200000,
        'updated': s.ms,
      });
    }

    // notices
    s.ins('notices', {
      'id': s.id(),
      'title': 'Half-term break',
      'body': 'School closes on Friday at 12:30 and opens again on Wednesday at 8:00.',
      'audience': 3,
      'pinned': 1,
      'published': s.ms - 86400000,
      'staff': staff['Esther Wambui'],
      'created': s.ms,
      'updated': s.ms,
    });
    s.ins('notices', {
      'id': s.id(),
      'title': 'Sports day',
      'body': 'Parents are welcome from 9:00. Students wear house colours.',
      'audience': 3,
      'pinned': 0,
      'published': s.ms - 3 * 86400000,
      'staff': me,
      'created': s.ms,
      'updated': s.ms,
    });

    // a refused change
    seedMore(s, me);
    s.ins('changes', {
      'id': s.id('67'),
      'table': 0,
      'action': 0,
      'values': '{"what":"Move Brian Mwangi from 7 Red to 7 Blue","undo":[1]}',
      'status': 3,
      'error': '7 Blue is full: 40 of 40 places. Another change filled the last place before yours arrived.',
      'created': s.ms - 1800000,
    });

    db.touch(db.select("SELECT name FROM sqlite_master WHERE type = 'table'").map((r) => r['name'] as String));
  });
}

void _hillside(Db db) {
  final s = Seed(db);
  final me = bytesOf(demoMe);
  db.tx(() {
    s.ins('users', {'id': me, 'name': 'Grace Achieng', 'phone': '+254711000345'});
    s.ins('memberships', {'user': me, 'owner': 0, 'status': 1, 'created': s.ms, 'updated': s.ms});
    final teacher = s.id();
    s.ins('users', {'id': teacher, 'name': 'Esther Wambui', 'phone': '+254700000581'});
    s.ins('staff', {'user': teacher, 'title': 'Class teacher', 'status': 0, 'created': s.ms, 'updated': s.ms});
    final guardian = s.id('66');
    s.ins('roles', {'id': guardian, 'name': 'Guardian', 'locked': 0, 'enabled': 1, 'source': 0, 'created': s.ms});
    s.ins('relations', {'role': guardian, 'resource': 0, 'object': bytesOf(demoHillside), 'kind': 2, 'holder': bytesOf(demoHillside), 'created': s.ms});
    final g1 = s.id();
    s.ins('grades', {'id': g1, 'name': 'Grade 1', 'position': 1});
    final st = s.id();
    s.ins('streams', {'id': st, 'grade': g1, 'name': 'Rose', 'year': s.now.year, 'created': s.ms, 'updated': s.ms});
    final kid = s.id();
    s.ins('students', {'id': kid, 'name': 'Zawadi Achieng', 'number': 1021, 'gender': 1, 'status': 0, 'created': s.ms, 'updated': s.ms});
    s.ins('placements', {'stream': st, 'student': kid, 'joined': s.ms - 100 * 86400000});
    s.ins('guardians', {'student': kid, 'user': me, 'kind': 0, 'primary': 1, 'fees': 1, 'pickup': 1, 'created': s.ms, 'updated': s.ms});
    final sub = s.id();
    s.ins('subjects', {'id': sub, 'grade': g1, 'name': 'Literacy', 'position': 0});
    s.ins('allocations', {'id': s.id(), 'stream': st, 'subject': sub, 'teacher': teacher, 'weekly': 5, 'created': s.ms});
    seedHillsideTransfer(s, kid, me);
    s.ins('notices', {
      'id': s.id(),
      'title': 'Swimming starts next week',
      'body': 'Pack a swimming costume and towel on Tuesdays.',
      'audience': 2,
      'pinned': 0,
      'published': s.ms - 7200000,
      'staff': teacher,
      'created': s.ms,
      'updated': s.ms,
    });
  });
}
