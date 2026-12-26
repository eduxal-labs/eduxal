// One stream's page (tiles, what to do now, students, work this term) and one student as their
// teacher sees them. A student the teacher is also a guardian of is marked "your child".

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:url_launcher/url_launcher.dart';
import 'package:eduxal_school/ui/icons.dart';

import '../data/days.dart';
import '../content/pages.dart';

import '../data/db.dart' show Rec;
import '../data/ids.dart';
import '../ui/kit.dart';
import '../ui/photo.dart' show StudentPhoto;
import '../ui/scope.dart';
import 'classes.dart';
import 'classes_data.dart';
import 'classes_ui.dart';
import 'work_edit.dart' show WorkMenu;

class _Row {
  _Row(this.p, this.att, this.mastery, this.last);
  final Pupil p;
  final double? att;
  final double? mastery;
  final String last;
}

class _StreamData {
  _StreamData({
    required this.name,
    required this.size,
    required this.girls,
    required this.held,
    required this.classTeacher,
    required this.cover,
    required this.subjects,
    required this.register,
    required this.work,
    required this.rows,
    required this.reports,
    required this.classMastery,
  });
  final String name;
  final int size;
  final int girls;
  final bool held;
  final bool classTeacher;
  final int? cover;
  final List<Taught> subjects;
  final ({int created, String staff, int late, int absent})? register;
  final List<Work> work;
  final List<_Row> rows;
  final ReportSet? reports;
  final double? classMastery;

  int get unsure => work.fold(0, (a, w) => a + w.unsure);
  Taught? get subject => subjects.firstOrNull;
}

class StreamPage extends StatelessWidget {
  const StreamPage({super.key, required this.stream});
  final String stream;

  static _StreamData _load(SchoolCtx s, String stream) {
    final db = s.db;
    final a = s.access;
    final subjects = taught(db, a, stream: stream);
    final kids = pupils(db, a, stream);
    final work = works(db, a, stream: stream);
    final mine = {for (final w in work) w.id: w};
    final rows = <_Row>[];
    final sub = subjects.firstOrNull;
    for (final k in kids) {
      var last = '—';
      if (mine.isNotEmpty) {
        final r = db.first('SELECT item, score FROM results WHERE student = ? AND item IN (${List.filled(mine.length, '?').join(', ')}) ORDER BY updated DESC LIMIT 1', [
          bytesOf(k.id),
          ...mine.keys.map(bytesOf),
        ]);
        if (r != null) {
          final w = mine[hexOf(r['item'])]!;
          last = '${w.title.replaceFirst('${shortSubject(w.subjectName)} ', '')} · ${r['score']} / ${w.marks}';
        }
      }
      rows.add(_Row(k, attendanceRate(db, stream, k.id), sub == null ? null : mastery(db, sub.subject, student: k.id), last));
    }
    final cover = coverUntil(a, stream);
    return _StreamData(
      name: streamName(db, stream),
      size: kids.length,
      girls: kids.where((k) => k.gender == 1).length,
      held: a.classStreams.containsKey(stream),
      classTeacher: isClassTeacher(a, stream),
      cover: cover,
      subjects: subjects,
      register: registerToday(db, stream),
      work: work,
      rows: rows,
      reports: reportSet(db, a, stream),
      classMastery: sub == null ? null : mastery(db, sub.subject, stream: stream),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SchoolWatch<_StreamData>(
      tables: classTables,
      query: (db, s) => _load(s, stream),
      builder: (context, d) {
        final wide = isWide(context);
        final teach = d.subjects.map((t) => shortSubject(t.subjectName)).join(' and ');
        final sub = [
          if (d.classTeacher) 'You are the class teacher',
          if (d.cover != null) 'Register cover until ${longDay(d.cover!)}',
          if (teach.isNotEmpty) d.classTeacher || d.cover != null ? 'you teach $teach' : 'You teach $teach',
        ].join(' · ');
        final reg = d.register;
        final weekend = !isSchoolDay(DateTime.now());
        final absent = reg == null ? 0 : reg.absent;
        final due = d.held && reg == null && !weekend;
        final problems = d.work.fold(0, (a, w) => a + w.problems);
        final scans = d.work.where((w) => w.scansDue).toList();
        final facts = [
          KeyFact('Students', '${d.size}'),
          reg != null
              ? KeyFact('Present today', '${d.size - absent}', tone: Tone.ok, onTap: () => openRegister(context, stream))
              : KeyFact('Present today', 'Not taken', tone: due ? Tone.bad : null, onTap: d.held ? () => openRegister(context, stream) : null),
          if (d.subject != null) ...[
            KeyFact('${shortSubject(d.subject!.subjectName)} mastery', pct(d.classMastery == null ? null : d.classMastery! / 100)),
            KeyFact('To mark', '${d.unsure}', tone: d.unsure == 0 ? Tone.ok : Tone.wait),
          ],
        ];
        final attention = <Attention>[
          if (due) (text: 'Today\'s register is not taken yet', tone: Tone.bad),
          if (d.unsure > 0) (text: '${plural(d.unsure, 'AI mark')} to review', tone: Tone.wait),
          if (problems > 0) (text: '${plural(problems, 'scanned page')} to sort out', tone: Tone.wait),
        ];
        final actions = <Tip>[
          if (d.held) Tip(icon: Icons.fact_check_outlined, label: reg == null ? 'Take register' : 'Register', primary: due, onPressed: () => openRegister(context, stream)),
          if (d.subjects.isNotEmpty)
            Tip(
              icon: Icons.add,
              label: 'Set new work',
              primary: !due,
              onPressed: () => openNewWork(context, allocation: d.subject!.allocation),
            ),
          if (scans.isNotEmpty) Tip(icon: Icons.document_scanner_outlined, label: 'Upload scans', onPressed: () => openScan(context, scans.first.id)),
          if (d.subjects.isNotEmpty && d.work.isNotEmpty) Tip(icon: Icons.edit_outlined, label: 'Enter scores', onPressed: () => _pickScores(context, d.work)),
          if (d.reports != null && (d.classTeacher || d.subject != null)) Tip(icon: Icons.edit_note, label: 'Report comments', onPressed: () => openComments(context, stream)),
          if (d.subject != null)
            Tip(
              icon: LucideIcons.bookOpen,
              label: 'Lessons and questions',
              onPressed: () => go(context, SyllabusPage(subject: d.subject!.subject, name: d.subject!.subjectName)),
            ),
        ];
        // per-piece-of-work jobs (the page-wide ones are the actions above)
        final todo = Group(
          title: 'To do',
          children: [
            if (reg != null)
              Item(
                icon: Icons.fact_check_outlined,
                tint: Tint.teal,
                title: 'Today\'s register',
                meta: 'Taken at ${time(reg.created)} · ${reg.absent} absent · ${reg.late} late',
                onTap: () => openRegister(context, stream),
              ),
            for (final w in d.work.where((w) => w.unsure > 0))
              Item(icon: Icons.rate_review_outlined, tint: Tint.amber, title: 'Review ${plural(w.unsure, 'AI mark')}', meta: w.title, onTap: () => openReview(context, w.id)),
            for (final w in d.work.where((w) => w.problems > 0))
              Item(
                icon: Icons.document_scanner_outlined,
                tint: Tint.amber,
                title: 'Sort out ${plural(w.problems, 'scanned page')}',
                meta: w.title,
                onTap: () => openScan(context, w.id),
              ),
            for (final w in scans)
              Item(
                icon: Icons.document_scanner_outlined,
                tint: Tint.ink,
                title: 'Upload scans',
                meta: '${w.title} · due ${dueWords(w.due!)}',
                onTap: () => openScan(context, w.id),
              ),
            if (d.reports != null && (d.classTeacher || d.subject != null))
              Item(
                icon: Icons.edit_note,
                tint: Tint.ink,
                title: 'Report comments',
                meta: d.classTeacher ? '${d.reports!.classWritten} of ${d.reports!.total} written' : '${d.reports!.lineWritten} of ${d.reports!.lineTotal} written',
                onTap: () => openComments(context, stream),
              ),
          ],
        );
        final subName = d.subject == null ? null : shortSubject(d.subject!.subjectName);
        final students = wide
            ? TableCard(
                title: 'Students',
                cols: [
                  const Col('Student', flex: 16),
                  const Col('Adm', flex: 6),
                  const Col('Attendance', flex: 10),
                  if (subName != null) Col(subName, flex: 8),
                  if (subName != null) const Col('Last result', flex: 11),
                ],
                rows: [
                  for (final r in d.rows)
                    [
                      Wrap(
                        spacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(r.p.name, style: Ex.text(size: 14, weight: FontWeight.w600)),
                          if (r.p.mine) const Pill('Your child', tint: Tint.teal),
                        ],
                      ),
                      '${r.p.number}',
                      pct(r.att),
                      if (subName != null) pct(r.mastery == null ? null : r.mastery! / 100),
                      if (subName != null) r.last,
                    ],
                ],
                empty: 'No students are placed here yet.',
                onTap: (i) => openStudent(context, d.rows[i].p.id, stream: stream),
              )
            : Group(
                title: 'Students',
                count: d.rows.isEmpty ? null : d.rows.length,
                empty: 'No students are placed here yet.',
                children: [
                  for (final r in d.rows)
                    Item(
                      icon: Icons.person_outline,
                      leading: Face(r.p.name, size: 36),
                      title: r.p.name,
                      tag: r.p.mine ? 'Your child' : null,
                      tagTint: Tint.teal,
                      meta: ['Adm ${r.p.number}', 'attendance ${pct(r.att)}', if (subName != null && r.mastery != null) '$subName ${pct(r.mastery! / 100)}'].join(' · '),
                      onTap: () => openStudent(context, r.p.id, stream: stream),
                    ),
                ],
              );
        final workGroup = Group(
          title: 'Work this term',
          count: d.work.isEmpty ? null : d.work.length,
          empty: d.subjects.isEmpty ? null : 'No work set yet this term.',
          children: [
            for (final w in d.work)
              Item(
                icon: Icons.description_outlined,
                tint: w.unsure > 0
                    ? Tint.amber
                    : w.got > 0
                    ? Tint.teal
                    : Tint.ink,
                title: w.title,
                meta: '${dayMonth(w.due ?? w.created)} · ${w.state}',
                onTap: () => w.unsure > 0
                    ? openReview(context, w.id)
                    : w.got == 0 || w.problems > 0
                    ? openScan(context, w.id)
                    : openScores(context, w.id),
                trailing: WorkMenu(id: w.id),
              ),
          ],
        );
        return DetailPage(
          kind: 'Class',
          hero: DetailHero(leading: const HeroIcon(Icons.groups_outlined), title: d.name, subtitle: sub, closeRoom: false),
          attention: attention,
          actions: actions,
          facts: facts,
          details: [
            ('Girls', '${d.girls}'),
            ('Boys', '${d.size - d.girls}'),
            ('Class teacher', d.classTeacher ? 'You' : 'Someone else'),
            if (d.cover != null) ('Register cover until', longDay(d.cover!)),
            if (reg == null)
              (
                'Register',
                !d.held
                    ? 'Taken by the class teacher'
                    : weekend
                    ? 'No register due today'
                    : 'Due today',
              ),
          ],
          children: [todo, if (wide) const SizedBox(height: 22), students, workGroup],
        );
      },
    );
  }

  Future<void> _pickScores(BuildContext context, List<Work> list) async {
    if (list.length == 1) return openScores(context, list.first.id);
    final id = await openSheet<String>(
      context,
      title: 'Enter scores for',
      builder: (c) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final w in list) OptionTile(title: w.title, meta: '${dayMonth(w.due ?? w.created)} · out of ${w.marks}', on: false, onTap: () => Navigator.of(c).pop(w.id)),
        ],
      ),
    );
    if (id != null && context.mounted) openScores(context, id);
  }
}

// ---------- one student ----------

class _StudentData {
  _StudentData(
    this.name,
    this.number,
    this.streamName,
    this.mine,
    this.att,
    this.absences,
    this.subject,
    this.mastery,
    this.weak,
    this.report,
    this.guardians,
    this.results,
    this.conditions,
  );
  final String name;
  final int number;
  final String streamName;
  final bool mine;
  final double? att;
  final List<Rec> absences;
  final Taught? subject;
  final double? mastery;
  final String? weak;
  final Rec? report;
  final List<Rec> guardians;
  final List<(Work, Rec)> results;
  final List<Rec> conditions;
}

class StudentPage extends StatelessWidget {
  const StudentPage({super.key, required this.student, this.stream});
  final String student;
  final String? stream;

  static _StudentData _load(SchoolCtx s, String student, String? stream0) {
    final db = s.db;
    final a = s.access;
    final id = bytesOf(student);
    final st = db.first('SELECT name, number FROM students WHERE id = ?', [id]);
    final stream = stream0 ?? hexOf(db.value('SELECT stream FROM placements WHERE student = ? AND "left" IS NULL', [id]));
    final from = (currentTerm(db)?['starts'] as int?) ?? 0;
    final subject = taught(db, a, stream: stream).firstOrNull;
    final work = works(db, a, stream: stream);
    final results = <(Work, Rec)>[];
    for (final w in work) {
      final r = db.first(
        'SELECT score, marker, status, updated, (SELECT count(*) FROM answers a WHERE a.student = r.student AND a.item = r.item AND a.unsure IS NOT NULL) AS unsure FROM results r WHERE student = ? AND item = ? AND status > 0',
        [id, bytesOf(w.id)],
      );
      if (r != null) results.add((w, r));
    }
    return _StudentData(
      (st?['name'] as String?) ?? 'Student',
      (st?['number'] as int?) ?? 0,
      streamName(db, stream),
      a.children.contains(student),
      attendanceRate(db, stream, student),
      db.select('SELECT day, status, reason FROM attendance WHERE student = ? AND day >= ? ORDER BY day DESC', [id, from]),
      subject,
      subject == null ? null : mastery(db, subject.subject, student: student),
      subject == null ? null : weakestTopic(db, subject.subject, student),
      db.first('SELECT mean, rank, cohort, comment FROM reports WHERE student = ? ORDER BY updated DESC LIMIT 1', [id]),
      db.select(
        'SELECT g.kind, g."primary", g.fees, g.pickup, u.name, u.phone, u.id FROM guardians g LEFT JOIN users u ON u.id = g.user WHERE g.student = ? ORDER BY g."primary" DESC',
        [id],
      ),
      results,
      db.select('SELECT name, notes, severity FROM conditions WHERE student = ? ORDER BY severity DESC', [id]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<_StudentData>(
      tables: classTables,
      query: (db, s) => _load(s, student, stream),
      builder: (context, d) {
        final wide = isWide(context);
        final away = d.absences.where((r) => r['status'] != Att.late && r['status'] != Att.leftEarly).length;
        final subName = d.subject == null ? null : shortSubject(d.subject!.subjectName);
        final r = d.report;
        final facts = [
          KeyFact('Attendance', pct(d.att), tone: away == 0 ? Tone.ok : null),
          KeyFact('Days absent', '$away', tone: away > 0 ? Tone.wait : null),
          if (subName != null) KeyFact('$subName mastery', pct(d.mastery == null ? null : d.mastery! / 100), tone: (d.mastery ?? 100) < 60 ? Tone.wait : null),
          if (subName != null || (r != null && r['mean'] != null))
            r != null && r['mean'] != null
                ? KeyFact(
                    r['rank'] == null ? 'Report mean' : 'Report mean · ${ordinal(r['rank'] as int)} of ${r['cohort']}',
                    '${((r['mean'] as int) / 100).round()}%',
                    tone: Tone.ok,
                  )
                : const KeyFact('Report mean', 'Not out yet'),
        ];
        final toReview = d.results.where((x) => (x.$2['unsure'] as int) > 0).length;
        final guardians = Group(
          title: 'Guardians',
          count: d.guardians.isEmpty ? null : d.guardians.length,
          empty: 'No guardian uses the app yet.',
          children: [
            for (final g in d.guardians)
              Item(
                icon: Icons.person_outline,
                title: sameId(g['id'], s.meBytes) ? '${g['name'] ?? 'Guardian'} (you)' : '${g['name'] ?? 'Guardian'}',
                meta: ['Guardian', if (g['primary'] == 1) 'primary', if (g['fees'] == 1) 'pays fees', if (g['pickup'] == 1) 'can collect'].join(' · '),
                trailing: sameId(g['id'], s.meBytes) || (g['phone'] as String? ?? '').isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Call',
                        onPressed: () => _call(context, g['name'] as String? ?? 'Guardian', g['phone'] as String? ?? ''),
                        icon: const Icon(Icons.call_outlined, size: 20),
                      ),
                onTap: sameId(g['id'], s.meBytes) || (g['phone'] as String? ?? '').isEmpty
                    ? null
                    : () => _call(context, g['name'] as String? ?? 'Guardian', g['phone'] as String? ?? ''),
              ),
          ],
        );
        final work = Group(
          title: subName == null ? 'Work with you' : '$subName with you',
          count: d.results.isEmpty ? null : d.results.length,
          empty: subName == null ? null : 'No results yet.',
          children: [
            for (final (w, x) in d.results)
              Item(
                icon: Icons.description_outlined,
                tint: (x['unsure'] as int) > 0 ? Tint.amber : Tint.teal,
                title: w.title,
                meta:
                    '${x['score']} of ${w.marks}${bandFor(s.db, w.marks == 0 ? null : (x['score'] as int) * 100 / w.marks) == null ? '' : ' · ${bandFor(s.db, (x['score'] as int) * 100 / w.marks)}'}${x['status'] == 1 && x['marker'] == 0 ? ' · to review' : ''}',
                right: shortDay(w.due ?? w.created),
                onTap: () => (x['unsure'] as int) > 0 ? openReview(context, w.id, student: student) : openScores(context, w.id),
              ),
          ],
        );
        final absences = Group(
          title: 'Absences and late days',
          count: d.absences.isEmpty ? null : d.absences.length,
          children: [
            for (final a in d.absences)
              Item(
                icon: a['status'] == Att.late || a['status'] == Att.leftEarly ? Icons.schedule : Icons.event_busy_outlined,
                tint: a['status'] == Att.late || a['status'] == Att.leftEarly ? Tint.amber : Tint.red,
                title:
                    '${longDay(a['day'] as int)} · ${a['status'] == Att.late
                        ? 'late'
                        : a['status'] == Att.leftEarly
                        ? 'left early'
                        : 'absent'}',
                meta: (a['reason'] as String?) ?? (a['status'] == Att.late || a['status'] == Att.leftEarly ? 'Reason not given' : 'Reason not known yet'),
              ),
          ],
        );
        final health = Group(
          title: 'For emergencies',
          children: [
            for (final c in d.conditions) Item(icon: Icons.warning_amber_rounded, tint: Tint.amber, title: c['name'] as String? ?? 'Condition', meta: c['notes'] as String?),
          ],
        );
        final note = d.mine
            ? const Padding(
                padding: EdgeInsets.only(top: 22),
                child: Note('You can edit their marks and attendance because you teach them. Because they are your child, each edit is noted for the head.', tint: Tint.muted),
              )
            : const SizedBox.shrink();
        return DetailPage(
          kind: 'Student',
          hero: DetailHero(
            leading: StudentPhoto(student: student, name: d.name, size: wide ? 56 : 72),
            title: d.name,
            subtitle: [d.streamName, if (d.mine) 'your child'].join(' · '),
            closeRoom: false,
          ),
          attention: [
            for (final c in d.conditions.where((c) => (c['severity'] as int? ?? 0) >= 2)) (text: 'Critical condition · ${c['name'] ?? 'see below'}', tone: Tone.bad),
            if (toReview > 0) (text: '${plural(toReview, 'result')} to review', tone: Tone.wait),
          ],
          facts: facts,
          details: [('Admission number', '${d.number}'), ('Class', d.streamName), if (d.weak != null) ('Weakest topic', d.weak!)],
          children: [work, guardians, absences, health, note],
        );
      },
    );
  }

  Future<void> _call(BuildContext context, String name, String phone) async {
    final ok = await confirm(context, title: 'Call $name?', body: '$phone\n\nThis opens your phone app. Calls are not made through Eduxal.', yes: 'Call');
    if (ok) await launchUrl(Uri.parse('tel:${phone.replaceAll(' ', '')}'));
  }
}
