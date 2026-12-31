// A timetable made in memory (no database): a school of any size, with long subject names, double lessons, a joint lesson, lessons that share
// a time (two options, or weeks A and B), a class on other bell times and a sixth day. Used to look at the printed sheets and to test them.
import 'package:eduxal_school/timetable/tt_data.dart';
import 'package:eduxal_school/ui/swatches.dart';

const shortSubjects = ['Mathematics', 'English', 'Kiswahili', 'Biology', 'Chemistry', 'Physics', 'Geography', 'History', 'Computer Studies', 'Business Studies', 'Arabic', 'Music'];
const longSubjects = [
  'Mathematics',
  'English Language and Literature',
  'Kiswahili',
  'Integrated Science and Technology',
  'Christian Religious Education',
  'Environmental Activities and Creative Arts',
  'Physical Education',
  'Agriculture',
  'Computer Studies',
  'Business Studies',
  'Social Studies',
  'Home Science',
];

const _first = ['Tom', 'Tina', 'Ben', 'Beth', 'Amos', 'Zawadi', 'Juma', 'Neema', 'Otieno', 'Wanjiku', 'Tabitha', 'Omar'];
const _family = ['Odhiambo', 'Wanjiru', 'Kiprop', 'Achieng', 'Mwangi', 'Hassan', 'Ochieng', 'Omondi'];

class SynthTt {
  SynthTt(this.book, this.streams, this.teachers, this.subjects);
  final TtBook book;
  final List<String> streams;
  final List<String> teachers;
  final List<String> subjects;
}

SynthTt synthBook({
  int classes = 12,
  int perGrade = 4,
  int lessons = 8,
  int days = 5,
  bool long = false,
  bool doubles = true,
  bool joint = true,
  bool options = true,
  bool otherBells = true,
  bool colourful = true,
  String school = 'Eduxal Demo School',
}) {
  final names = long ? longSubjects : shortSubjects;
  final streams = <String, TtStream>{};
  final periods = <String, TtPeriod>{};
  final lessonsOut = <TtLesson>[];
  final subjectNames = <String, String>{};
  final subjectGrades = <String, String>{};
  final teacherNames = <String, String>{};
  final streamIds = <String>[];
  // two bell times: the main one, and a shifted one for the last class of each grade
  void bells(String sched, int offset, int count) {
    var t = 8 * 60 + offset, pos = 1;
    for (var i = 0; i < count; i++) {
      periods['$sched-$i'] = TtPeriod('$sched-$i', sched, 'Lesson ${i + 1}', t, t + 40, 0, pos++);
      t += 40;
      if (i == 1) {
        periods['$sched-b1'] = TtPeriod('$sched-b1', sched, long ? 'Long break' : 'Break', t, t + 20, 1, pos++);
        t += 20;
      }
      if (i == 4) {
        periods['$sched-b2'] = TtPeriod('$sched-b2', sched, 'Lunch', t, t + 50, 2, pos++);
        t += 50;
      }
    }
  }

  bells('main', 0, lessons);
  if (otherBells) bells('alt', 10, math(lessons - 1, 4));
  final grades = (classes / perGrade).ceil();
  for (var g = 0; g < grades; g++) {
    for (var k = 0; k < names.length; k++) {
      subjectNames['s$g-$k'] = names[k];
      subjectGrades['s$g-$k'] = 'g$g';
    }
  }
  final nTeachers = names.length * grades;
  for (var t = 0; t < nTeachers; t++) {
    teacherNames['t$t'] = '${_first[t % _first.length]} ${_family[(t ~/ _first.length + t) % _family.length]}';
  }
  for (var c = 0; c < classes; c++) {
    final g = c ~/ perGrade;
    final id = 'c$c';
    final last = (c % perGrade == perGrade - 1) && otherBells && perGrade > 1;
    streamIds.add(id);
    streams[id] = TtStream(id, ['Blue', 'Green', 'Yellow', 'Red', 'Orange', 'Purple', 'White', 'Black'][c % perGrade % 8] + (perGrade > 8 ? '${c % perGrade}' : ''), 'g$g', 'Form ${g + 1}', g + 1, last ? 'alt' : 'main', colourful ? (c % 20) : 0);
  }
  final mainSchedule = {for (final e in streams.entries) e.key: e.value.schedule!};
  final subjectColours = {for (final e in subjectNames.entries) e.key: int.parse(e.key.split('-')[1]) * 2 % 20};
  for (var c = 0; c < classes; c++) {
    final g = c ~/ perGrade;
    final sched = streams['c$c']!.schedule!;
    final ps = periods.values.where((p) => p.schedule == sched && p.kind == 0).toList()..sort((a, b) => a.position.compareTo(b.position));
    for (var d = 1; d <= days; d++) {
      for (var i = 0; i < ps.length; i++) {
        final p = ps[i];
        final k = (c + i + 3 * d) % names.length;
        final sub = 's$g-$k';
        final teacher = 't${k + names.length * g}';
        final isDouble = doubles && (c + d) % 4 == 0 && i == 3 && i + 1 < ps.length;
        if (i > 0 && doubles && (c + d) % 4 == 0 && i == 4) continue;
        final end = isDouble ? ps[i + 1].ends : p.ends;
        final jointHere = joint && i == 5 && d == 1 && c % perGrade < 3 && perGrade >= 3;
        if (jointHere) continue;
        lessonsOut.add(
          TtLesson(
            slots: ['$c-$d-$i'],
            day: d,
            week: 0,
            starts: p.starts,
            ends: end,
            firstEnds: p.ends,
            span: isDouble ? 2 : 1,
            streams: ['c$c'],
            subjects: [sub],
            teachers: [teacher],
            schedules: {sched},
            parts: [(stream: 'c$c', subject: sub, teacher: teacher)],
          ),
        );
        // options: two lessons at the same time for a class (week A and week B, or two subjects)
        if (options && d == 2 && i == 1 && c % 3 == 0) {
          final k2 = (k + 5) % names.length;
          final sub2 = 's$g-$k2';
          final t2 = 't${k2 + names.length * g}';
          lessonsOut.add(
            TtLesson(
              slots: ['$c-$d-$i-b'],
              day: d,
              week: c % 2 == 0 ? 2 : 0,
              starts: p.starts,
              ends: p.ends,
              firstEnds: p.ends,
              streams: ['c$c'],
              subjects: [sub2],
              teachers: [t2],
              schedules: {sched},
              parts: [(stream: 'c$c', subject: sub2, teacher: t2)],
            ),
          );
        }
      }
    }
  }
  if (joint && perGrade >= 3) {
    for (var g = 0; g < grades; g++) {
      final inGrade = [for (var c = g * perGrade; c < math(classes, (g + 1) * perGrade) && c < g * perGrade + 3; c++) c];
      if (inGrade.length < 3) continue;
      final p = periods['main-5'] ?? periods.values.first;
      lessonsOut.add(
        TtLesson(
          slots: ['j$g'],
          day: 1,
          week: 0,
          starts: p.starts,
          ends: p.ends,
          firstEnds: p.ends,
          streams: [for (final c in inGrade) 'c$c'],
          subjects: ['s$g-10', 's$g-8', 's$g-9'].where(subjectNames.containsKey).toList(),
          teachers: ['t${10 + names.length * g}', 't${8 + names.length * g}', 't${9 + names.length * g}'].where(teacherNames.containsKey).toList(),
          joint: 'J$g',
          schedules: {'main'},
          parts: [
            for (final c in inGrade) (stream: 'c$c', subject: 's$g-${8 + c % 3}', teacher: 't${8 + c % 3 + names.length * g}'),
          ],
        ),
      );
    }
  }
  final book = TtBook(
    id: 'tt',
    name: 'Term 1 timetable',
    status: 1,
    termName: 'Term 1',
    streams: streams,
    periods: periods,
    lessons: lessonsOut,
    teacherNames: teacherNames,
    subjectNames: subjectNames,
    jointNames: {for (var g = 0; g < grades; g++) 'J$g': 'Joint'},
    colours: colourful ? Colours.from(subject: subjectColours, stream: {for (final s in streams.values) s.id: s.colour}) : const Colours.from(),
    days: [for (var d = 1; d <= days; d++) d],
    subjectGrades: subjectGrades,
    mainSchedule: mainSchedule,
    classTeachers: {for (var c = 0; c < classes; c++) 'c$c': ['${_first[c % _first.length]} ${_family[c % _family.length]}']},
  );
  return SynthTt(book, streamIds, teacherNames.keys.toList(), subjectNames.keys.toList());
}

int math(int a, int b) => a < b ? a : b;
