// Demo mode's online school: START=online/... opens it as its owner, who also teaches and has two
// children there; START=family/... as a parent only. It is a school of the user's only then;
// otherwise Home offers to join it.

import 'dart:typed_data';

import '../env.dart';
import '../online/online_data.dart' show Enrolled, Meeting;
import '../online/times.dart';
import 'access.dart';
import 'catalogue.dart';
import 'db.dart';
import 'demo.dart';
import 'ids.dart';

const demoOnline = '64b000000000000000000009';
final demoFamily = startAt.startsWith('family');
final demoOnlineOpen = demoFamily || startAt.startsWith('online');

List<Map<String, Object?>> onlineFamilyCan() {
  final cat = Catalogue.current;
  if (cat == null) return const [];
  const lines = {
    'students': ['list', 'view'],
    'reports': ['view'],
    'invoices': ['list', 'view'],
    'enrolments': ['view', 'join', 'pause', 'resume', 'stop', 'move'],
    'hours': ['view', 'set'],
    'meetings': ['view'],
  };
  return [
    for (final e in lines.entries)
      for (final a in e.value)
        if (cat.table(e.key)?.action(a) case final act?) Grant(cat.table(e.key)!.id, act.id, 0, null, null, 1).toJson(),
  ];
}

void seedOnline(Db db) {
  final s = Seed(db);
  final me = bytesOf(demoMe);
  db.tx(() {
    Uint8List person(String name, String? title) {
      final id = name == 'Grace Achieng' ? me : s.id();
      s.ins('users', {'id': id, 'name': name, 'phone': '+254700000${200 + name.length}'});
      s.ins('memberships', {'user': id, 'owner': id == me && !demoFamily ? 1 : 0, 'status': 1, 'created': s.ms, 'updated': s.ms});
      if (title != null) {
        s.ins('staff', {'user': id, 'title': title, 'status': 0, 'created': s.ms, 'updated': s.ms});
        s.ins('teachers', {'user': id, 'created': s.ms});
      }
      return id;
    }

    person('Grace Achieng', demoFamily ? null : 'Director');
    final peter = person('Peter Otieno', 'Teacher'), ruth = person('Ruth Chebet', 'Teacher');
    final cur = s.id();
    s.ins('curriculums', {'id': cur, 'name': 'CBC', 'ranking': 0});
    final subjects = <String, Uint8List>{}, grades = <String, Uint8List>{};
    for (final (i, g) in ['Grade 7', 'Grade 8', 'Grade 9'].indexed) {
      final gid = grades[g] = s.id();
      s.ins('grades', {'id': gid, 'curriculum': cur, 'name': g, 'position': i});
      for (final (j, n) in ['Mathematics', 'English', 'Integrated Science'].indexed) {
        final sid = subjects['$g $n'] = s.id();
        s.ins('subjects', {'id': sid, 'grade': gid, 'name': n, 'position': j});
        for (final kind in [0, 1]) {
          if (g != 'Grade 9') s.ins('prices', {'subject': sid, 'kind': kind, 'amount': kind == 1 ? 150000 : 250000, 'updated': s.ms});
        }
      }
    }
    final topics = [
      for (final (i, n) in ['Fractions', 'Ratio and proportion', 'Algebraic expressions'].indexed)
        () {
          final id = s.id();
          s.ins('topics', {'id': id, 'subject': subjects['Grade 7 Mathematics'], 'name': n, 'position': i});
          return id;
        }(),
    ];
    s.ins('settings', {'id': bytesOf(demoOnline), 'low': 5, 'high': 20, 'minutes': 60, 'daily': 0, 'weekly': 3, 'updated': s.ms});
    s.ins('rates', {'id': s.id(), 'amount': 80000, 'updated': s.ms});
    s.ins('rates', {'id': s.id(), 'subject': subjects['Grade 8 Mathematics'], 'amount': 100000, 'updated': s.ms});
    void hours(Uint8List holder, int kind, List<Span> spans) {
      for (final x in spans) {
        s.ins('hours', {'holder': holder, 'day': x.day, 'starts': x.starts, 'ends': x.ends, 'kind': kind, 'zone': myZone, 'updated': s.ms});
      }
    }

    // students
    final students = [
      for (final (i, n) in ['Amina Achieng', 'Brian Achieng', 'Cynthia Wafula', 'Daniel Kiprop', 'Esther Njeri', 'Farid Ali', 'Gloria Omar', 'Hassan Chebet', 'Irene Kamau'].indexed)
        () {
          final id = s.id();
          s.ins('students', {'id': id, 'name': n, 'number': 101 + i, 'gender': 1, 'status': 0, 'created': s.ms, 'updated': s.ms});
          return id;
        }(),
    ];
    for (final kid in students.take(2)) {
      s.ins('guardians', {'student': kid, 'user': me, 'kind': 0, 'primary': 1, 'fees': 1, 'pickup': 1, 'created': s.ms, 'updated': s.ms});
    }
    hours(students[0], 0, const [Span(1, 1020, 1200), Span(2, 1020, 1200), Span(3, 1020, 1200), Span(4, 1020, 1200), Span(5, 1020, 1200), Span(6, 540, 720)]);
    if (!demoFamily) {
      hours(me, 1, const [Span(1, 1020, 1260), Span(3, 1020, 1260), Span(5, 1020, 1260), Span(6, 480, 780)]);
      s.ins('skills', {'teacher': me, 'subject': subjects['Grade 7 Mathematics'], 'created': s.ms});
      s.ins('skills', {'teacher': me, 'subject': subjects['Grade 8 Mathematics'], 'created': s.ms});
    }
    s.ins('skills', {'teacher': ruth, 'subject': subjects['Grade 7 Integrated Science'], 'created': s.ms});

    Uint8List stream(String name, String subject, {Uint8List? teacher, required int size, int kind = 1, required List<Span> times}) {
      final id = s.id();
      s.ins('streams', {'id': id, 'grade': grades[subject.substring(0, 7)], 'name': name, 'year': s.now.year, 'subject': subjects[subject], 'kind': kind, 'adult': 0, 'created': s.ms, 'updated': s.ms});
      hours(id, 2, times);
      for (final x in students.take(size)) {
        s.ins('placements', {'stream': id, 'student': x, 'joined': s.ms});
        s.ins('enrolments', {'student': x, 'subject': subjects[subject], 'kind': kind, 'status': teacher == null ? Enrolled.forming : Enrolled.active, 'since': s.ms, 'created': s.ms, 'updated': s.ms});
      }
      if (teacher != null) s.ins('allocations', {'id': s.id(), 'stream': id, 'subject': subjects[subject], 'teacher': teacher, 'weekly': times.length, 'created': s.ms});
      return id;
    }

    final maths = stream('Maths 7 A', 'Grade 7 Mathematics', teacher: demoFamily ? peter : me, size: 8, times: const [Span(1, 1080, 1140), Span(3, 1080, 1140), Span(5, 1080, 1140)]);
    final science = stream('Science 7 A', 'Grade 7 Integrated Science', teacher: ruth, size: 6, times: const [Span(2, 1080, 1140), Span(6, 600, 660)]);
    final fresh = stream('Maths 8 A', 'Grade 8 Mathematics', size: 5, kind: 0, times: const [Span(1, 1140, 1200), Span(3, 1140, 1200)]);
    s.ins('enrolments', {'student': students[0], 'subject': subjects['Grade 7 English'], 'kind': 1, 'status': Enrolled.waiting, 'since': s.ms, 'created': s.ms + 1, 'updated': s.ms});
    s.ins('enrolments', {'student': students[2], 'subject': subjects['Grade 7 English'], 'kind': 1, 'status': Enrolled.waiting, 'since': s.ms, 'created': s.ms, 'updated': s.ms});
    if (!demoFamily) s.ins('offers', {'id': s.id(), 'stream': fresh, 'teacher': me, 'amount': 100000, 'status': 0, 'expires': s.ms + 20 * 3600000, 'created': s.ms, 'updated': s.ms});

    final day = DateTime(s.now.year, s.now.month, s.now.day);
    void lesson(Uint8List stream, Uint8List teacher, DateTime at, {int status = Meeting.planned, Uint8List? topic}) {
      final t = at.millisecondsSinceEpoch;
      s.ins('meetings', {'id': s.id(), 'stream': stream, 'teacher': teacher, 'item': topic, 'kind': topic == null ? null : 0, 'starts': t, 'ends': t + 3600000, 'slot': t, 'status': status, 'created': s.ms, 'updated': s.ms});
    }

    final teacher = demoFamily ? peter : me;
    lesson(maths, teacher, s.now.subtract(const Duration(minutes: 5)), status: Meeting.live, topic: topics[0]);
    for (var i = 1; i < 4; i++) {
      lesson(maths, teacher, day.add(Duration(days: i * 2, hours: 18)), topic: topics[i % 3]);
      lesson(science, ruth, day.add(Duration(days: i * 2 - 1, hours: 17)), status: i == 2 ? Meeting.uncovered : Meeting.planned);
    }
    db.touch(db.select("SELECT name FROM sqlite_master WHERE type = 'table'").map((r) => r['name'] as String));
  });
}
