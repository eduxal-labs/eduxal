// The rows the analysis needs, read once from the school's tables on the device (load.dart) or made by hand in tests.
// Ids are the 24-letter hex text used everywhere in the app.

import 'model.dart';

class AStudent {
  const AStudent(this.id, this.name, this.number, this.gender);
  final String id;
  final String name;
  final int number;

  /// 1 girl, 0 boy, 2 other, as the school keeps it.
  final int gender;
}

class AGrade {
  const AGrade(this.id, this.name, this.position, this.curriculum);
  final String id;
  final String name;
  final int position;
  final String curriculum;
}

class AClass {
  const AClass(this.id, this.name, this.grade, this.year, {this.closed = false, this.group = false});
  final String id;
  final String name;
  final String grade;
  final int year;
  final bool closed;

  /// A group of the online school (one subject): never the class a student's marks belong to.
  final bool group;
}

class ASubject {
  const ASubject(this.id, this.name, this.grade, this.position, {this.optional = false, this.exams = true});
  final String id;
  final String name;
  final String grade;
  final int position;
  final bool optional;

  /// False: no exams, marks or report cards for it.
  final bool exams;
}

class ATerm {
  const ATerm(this.id, this.name, this.year, this.number, this.starts, this.ends);
  final String id;
  final String name;
  final int year;
  final int number;
  final int starts;
  final int ends;
}

class AExam {
  const AExam(this.id, this.name, this.term, this.starts, this.status);
  final String id;
  final String name;
  final String term;
  final int starts;

  /// 0 draft, 1 scheduled, 2 running, 3 marking, 4 finished (published).
  final int status;
}

class APaper {
  const APaper(this.id, this.exam, this.grade, this.subject, this.marks, {this.format, this.formatName, this.weight = 0});
  final String id;
  final String exam;
  final String grade;
  final String subject;
  final int marks;
  final String? format;
  final String? formatName;

  /// The paper's weight in its subject (0: not weighted, the marks are added up).
  final int weight;
}

/// One student's result for one paper.
class ASitting {
  const ASitting(this.student, this.paper, this.score, {this.status = 1, this.released = false});
  final String student;
  final String paper;
  final int score;

  /// 0 not marked yet, 1 marked, 2 checked. Only 1 and 2 count, as on the report cards.
  final int status;

  /// Shown to the family.
  final bool released;
  bool get counts => status >= 1;
}

class APlacement {
  const APlacement(this.stream, this.student, this.joined, this.left);
  final String stream;
  final String student;
  final int joined;
  final int? left;
}

/// A report card row as the school wrote it (used for families, and to check the sums against).
class AReport {
  const AReport(this.id, this.student, this.exam, this.stream, this.mean, this.band, this.rank, this.cohort, this.published, this.lines);
  final String id;
  final String student;
  final String? exam;
  final String stream;
  final int? mean;
  final String? band;
  final int? rank;
  final int? cohort;
  final bool published;

  /// subject -> (score, band id)
  final Map<String, (int?, String?)> lines;
}

class AAllocation {
  const AAllocation(this.stream, this.subject, this.teacher, this.member);
  final String stream;
  final String subject;
  final String teacher;
  final String? member;
}

/// An answer to one question, when the school has them.
class AAnswer {
  const AAnswer(this.student, this.paper, this.question, this.score, this.marks, this.topic, [this.number = 0]);
  final String student;
  final String paper;
  final String question;
  final int score;
  final int marks;

  /// The topic the question belongs to, if known.
  final String? topic;

  /// Its place on the student's paper, counted from 1 (0 when not known).
  final int number;
}

class ATopic {
  const ATopic(this.id, this.subject, this.name, this.position);
  final String id;
  final String subject;
  final String name;
  final int position;
}

class Dataset {
  Dataset({
    this.students = const [],
    this.grades = const [],
    this.classes = const [],
    this.subjects = const [],
    this.terms = const [],
    this.exams = const [],
    this.papers = const [],
    this.sittings = const [],
    this.absences = const {},
    this.placements = const [],
    this.reports = const [],
    this.allocations = const [],
    this.teachers = const {},
    this.scales = const {},
    this.topics = const [],
    this.mastery = const {},
    bool Function(String student, String subject)? takes,
    this.sittingSource,
    this.reportsOfExamSource,
    this.reportsOfStudentSource,
    this.masterySource,
  }) : takes = takes ?? ((_, _) => true) {
    for (final s in students) {
      _student[s.id] = s;
    }
    for (final g in grades) {
      _grade[g.id] = g;
    }
    for (final c in classes) {
      _class[c.id] = c;
    }
    for (final s in subjects) {
      _subject[s.id] = s;
    }
    for (final t in terms) {
      _term[t.id] = t;
    }
    for (final e in exams) {
      _exam[e.id] = e;
    }
    for (final p in papers) {
      _paper[p.id] = p;
      (_papersOfExam[p.exam] ??= []).add(p);
    }
    for (final s in sittings) {
      (_sittingsOfPaper[s.paper] ??= []).add(s);
    }
  }

  final List<AStudent> students;
  final List<AGrade> grades;
  final List<AClass> classes;
  final List<ASubject> subjects;
  final List<ATerm> terms;
  final List<AExam> exams;
  final List<APaper> papers;
  final List<ASitting> sittings;

  /// "student|paper" of those said to be absent.
  final Set<String> absences;
  final List<APlacement> placements;
  final List<AReport> reports;

  /// Where marks, cards and mastery are read from when they are first needed (a school's database), so that opening one exam does not
  /// read all of them. With none, the lists given to the constructor are all there is.
  final List<ASitting> Function(String exam)? sittingSource;
  final List<AReport> Function(String exam)? reportsOfExamSource;
  final List<AReport> Function(String student)? reportsOfStudentSource;
  final Map<String, int> Function(String student)? masterySource;
  final List<AAllocation> allocations;

  /// user id -> name
  final Map<String, String> teachers;

  /// curriculum id -> its grades and whether it ranks
  final Map<String, Scale> scales;
  final List<ATopic> topics;

  /// student -> topic -> mastery 0 to 100 (what the school keeps from their work)
  final Map<String, Map<String, int>> mastery;

  /// Does this student take this subject (optional and joint subjects)?
  final bool Function(String student, String subject) takes;

  final _student = <String, AStudent>{};
  final _grade = <String, AGrade>{};
  final _class = <String, AClass>{};
  final _subject = <String, ASubject>{};
  final _term = <String, ATerm>{};
  final _exam = <String, AExam>{};
  final _paper = <String, APaper>{};
  final _papersOfExam = <String, List<APaper>>{};
  final _sittingsOfPaper = <String, List<ASitting>>{};

  late final Map<String, int> _nameCount = () {
    final m = <String, int>{};
    for (final e in exams) {
      m[e.name.toLowerCase()] = (m[e.name.toLowerCase()] ?? 0) + 1;
    }
    return m;
  }();

  /// The exam's name; with its term when two exams share the name (End of term in every term).
  String examTitle(AExam e) {
    if ((_nameCount[e.name.toLowerCase()] ?? 0) < 2) return e.name;
    final t = _term[e.term];
    return t == null ? e.name : '${e.name}, ${t.name}';
  }

  AStudent? student(String id) => _student[id];
  AGrade? grade(String id) => _grade[id];
  AClass? cls(String id) => _class[id];
  ASubject? subject(String id) => _subject[id];
  ATerm? term(String id) => _term[id];
  AExam? exam(String id) => _exam[id];
  APaper? paper(String id) => _paper[id];
  List<APaper> papersOf(String exam) => _papersOfExam[exam] ?? const [];
  final _loaded = <String>{};
  final _cards = <String, List<AReport>>{};
  final _cardsOf = <String, List<AReport>>{};
  final _masteryOf = <String, Map<String, int>>{};

  /// The marks of one paper. The first ask for an exam reads that exam's marks.
  List<ASitting> sittingsOf(String paper) {
    final p = _paper[paper];
    final src = sittingSource;
    if (p != null && src != null && _loaded.add(p.exam)) {
      for (final s in src(p.exam)) {
        (_sittingsOfPaper[s.paper] ??= []).add(s);
      }
    }
    return _sittingsOfPaper[paper] ?? const [];
  }

  /// Report cards of an exam.
  List<AReport> reportsOfExam(String exam) {
    final src = reportsOfExamSource;
    if (src == null) return [for (final r in reports) if (r.exam == exam) r];
    return _cards.putIfAbsent(exam, () => src(exam));
  }

  /// A student's report cards over all exams.
  List<AReport> reportsOfStudent(String student) {
    final src = reportsOfStudentSource;
    if (src == null) return [for (final r in reports) if (r.student == student) r];
    return _cardsOf.putIfAbsent(student, () => src(student));
  }

  /// Topic -> mastery 0 to 100 for one student.
  Map<String, int> masteryOf(String student) {
    final src = masterySource;
    if (src == null) return mastery[student] ?? const {};
    return _masteryOf.putIfAbsent(student, () => src(student));
  }

  Scale scaleOf(String grade) => scales[_grade[grade]?.curriculum] ?? Scale.none;

  /// Exams that have papers, oldest first.
  List<AExam> get examsInOrder => [for (final e in exams) if (papersOf(e.id).isNotEmpty) e]..sort((a, b) => a.starts.compareTo(b.starts));

  late final Map<String, String?> _placeOf = _places();

  /// "student|grade" -> the class they are in for that grade: a current placement first, else the latest, as the school's report cards do.
  Map<String, String?> _places() {
    final best = <String, APlacement>{};
    for (final p in placements) {
      final c = _class[p.stream];
      if (c == null) continue;
      final key = '${p.student}|${c.grade}';
      final old = best[key];
      if (old == null || _better(p, old)) best[key] = p;
    }
    return {for (final e in best.entries) e.key: e.value.stream};
  }

  bool _better(APlacement a, APlacement b) {
    final ga = _class[a.stream]!.group, gb = _class[b.stream]!.group;
    if (ga != gb) return !ga;
    final la = a.left != null, lb = b.left != null;
    if (la != lb) return !la;
    return a.joined > b.joined;
  }

  /// The class this student's marks in this grade belong to.
  String? classOf(String student, String grade) => _placeOf['$student|$grade'];

  /// Classes of a grade this student has been in.
  Set<String> classesEver(String student, String grade) => {
    for (final p in placements)
      if (p.student == student && _class[p.stream]?.grade == grade && !(_class[p.stream]?.group ?? false)) p.stream,
  };

  late final Map<String, List<String>> _members = () {
    final m = <String, List<String>>{};
    for (final p in placements) {
      if (p.left == null) (m[p.stream] ??= []).add(p.student);
    }
    return m;
  }();

  /// Students placed in a class now.
  List<String> currentMembers(String cls) => _members[cls] ?? const [];

  bool absent(String student, String paper) => absences.contains('$student|$paper');

  /// The teacher of a subject in a class, if one is set (the first when there are two).
  String? teacherOf(String cls, String subject, [String? student]) {
    for (final a in allocations) {
      if (a.stream == cls && a.subject == subject) return a.teacher;
    }
    return null;
  }

  /// The ids of those who teach a subject in a class.
  List<String> teachersOf(String cls, String subject) => [
    for (final a in allocations)
      if (a.stream == cls && a.subject == subject) a.teacher,
  ];
}
