// An exam the app makes: its page. While it is a draft, the steps go on from where they were left (also on another device). Once the exam timetable is
// made: look at it, change it, make it again (asking only for what is wanted), publish it (teachers get their duties, families the timetable of their child),
// the question papers, and the papers with their marks as for any exam.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../analytics/ui/analysis_page.dart' show openAnalysis;
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../screens/exam_marks.dart' show ExamPage, deleteExamNow, examStates;
import '../screens/office_b_common.dart' show dateRange, longDate;
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'exam_data.dart';
import 'exam_papers.dart';
import 'exam_tt.dart';
import 'generate_exam.dart';
import 'plan.dart';
import 'steps_ctl.dart';
import 'steps_page.dart';
import 'supp_section.dart';
import 'switch_kind.dart';
import 'types_data.dart';
import 'types_ui.dart';
import 'tt_views.dart';

class AutoExamPage extends StatelessWidget {
  const AutoExamPage({super.key, required this.exam});
  final String exam;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<(Map<String, Object?>?, Map<String, Object?>?, List<XmPaper>, ExamTt)>(
      tables: const {'exams', 'exam_setups', 'papers', 'exam_sittings', 'exam_duties', 'results', 'users', 'exam_rules', 'exam_takers', 'exam_marks', 'exam_sources'},
      query: (db, s) => (db.first('SELECT * FROM exams WHERE id = ?', [bytesOf(exam)]), db.first('SELECT * FROM exam_setups WHERE exam = ?', [bytesOf(exam)]), examPapers(db, exam), loadExamTt(db, exam)),
      builder: (context, v) {
        final (e, setup, papers, tt) = v;
        if (e == null) return const DrillPage(title: 'Exam', children: [SizedBox(height: 16), Note('This exam is no longer on this device.', tint: Tint.muted)]);
        final a = s.access;
        final name = (e['name'] as String?) ?? 'Exam';
        final status = ((e['status'] as int?) ?? 0).clamp(0, 4);
        final built = !tt.isEmpty || setup?['built'] != null;
        final published = e['timetable'] != null;
        final plan = ExamPlan.decode(setup?['plan'] as String?);
        final type = examTypeOf(e);
        if (!built) {
          final step = (((setup?['step'] as int?) ?? 0) + 1).clamp(1, stepWords.length);
          return DetailPage(
            kind: 'Exam',
            hero: DetailHero(
              leading: const HeroIcon(Icons.auto_awesome_outlined),
              title: name,
              subtitle: [if (type != typeWritten) typeName(type), dateRange((e['starts'] as int?) ?? 0, (e['ends'] as int?) ?? 0)].join(' · '),
              lines: [Text(keepingShort(type, kindAutomatic), style: Ex.text(size: 13, color: kMuted))],
              chips: [ToneChip('Draft · step $step of ${stepWords.length - (plan.suppExam != null || type == typeSupplementary ? 1 : 0)}', tone: Tone.wait), if (type != typeWritten) ToneChip(typeName(type), tone: Tone.info)],
              closeRoom: false,
            ),
            attention: [(text: 'The steps are kept. Go on from step $step: ${stepWords[step - 1].toLowerCase()}.', tone: Tone.wait)],
            actions: [
              if (a.anywhere('exam_work', 'save')) Tip(icon: Icons.play_arrow_outlined, label: 'Go on', primary: true, onPressed: () => go(context, ExamStepsPage(exam: exam))),
              if (a.anywhere('exams', 'delete')) Tip(icon: Icons.delete_outline, label: 'Delete', danger: true, onPressed: () => _delete(context, e)),
            ],
            facts: type == typeSupplementary
                ? [KeyFact('On the list', '${examTakers(s.db, exam).length}'), KeyFact('Papers', '${plan.allPapers.length}')]
                : [KeyFact('Grades', '${plan.grades.length}'), KeyFact('Papers', '${plan.allPapers.length}')],
            details: [('Starts', longDate((e['starts'] as int?) ?? 0)), ('Ends', longDate((e['ends'] as int?) ?? 0))],
            children: [
              if (type == typeSupplementary) SuppSection(exam: exam),
              DependentsCard(exam: exam),
              if (type != typeWritten) Padding(padding: const EdgeInsets.only(top: 14), child: Note(keepingWords(type, kindAutomatic), tint: Tint.muted)),
              const SizedBox(height: 14),
              const Note('Nothing is shown to teachers or families while this is a draft.', tint: Tint.muted),
              if (a.anywhere('exam_work', 'switch')) Padding(padding: const EdgeInsets.only(top: 14), child: SwitchKindRow(exam: exam)),
            ],
          );
        }
        final missing = [for (final p in papers) if (!tt.sittings.any((x) => x.paper.id == p.id)) p];
        final unstaffed = tt.duties.where((d) => d.staff == null).length;
        final accepted = s.db.count('SELECT count(*) FROM papers WHERE exam = ? AND accepted IS NOT NULL', [bytesOf(exam)]);
        final canPublish = a.anywhere('exam_work', 'publish');
        return DetailPage(
          kind: 'Exam',
          hero: DetailHero(
            leading: const HeroIcon(Icons.auto_awesome_outlined),
            title: name,
            subtitle: dateRange((e['starts'] as int?) ?? 0, (e['ends'] as int?) ?? 0),
            chips: [ToneChip(published ? 'Timetable published' : 'Timetable is a draft', tone: published ? Tone.ok : Tone.wait), ToneChip(examStates[status], tone: status == 4 ? Tone.ok : Tone.info), if (type != typeWritten) ToneChip(typeName(type), tone: Tone.info)],
            closeRoom: false,
          ),
          attention: [
            if (missing.isNotEmpty) (text: '${plural(missing.length, 'paper')} ${missing.length == 1 ? 'has' : 'have'} no place in the exam timetable', tone: Tone.wait),
            if (unstaffed > 0) (text: '${plural(unstaffed, 'class', 'classes')} without an invigilator', tone: Tone.wait),
          ],
          actions: [
            Tip(icon: Icons.calendar_month_outlined, label: 'Exam timetable', primary: true, onPressed: () => go(context, ExamTimetablePage(exam: exam))),
            if (s.db.count('SELECT count(*) FROM results r JOIN papers p ON p.id = r.item WHERE p.exam = ? AND r.status >= 1', [bytesOf(exam)]) > 0) Tip(icon: LucideIcons.chartLine, label: 'Analysis', onPressed: () => openAnalysis(context, exam: exam)),
            if (canPublish && !published) Tip(icon: Icons.campaign_outlined, label: 'Publish', onPressed: () => _publish(context, name, true)),
            if (canPublish && published) Tip(icon: Icons.visibility_off_outlined, label: 'Take back', onPressed: () => _publish(context, name, false)),
            if (a.anywhere('exam_work', 'timetable')) Tip(icon: Icons.replay_outlined, label: 'Make again', onPressed: () => _again(context)),
          ],
          facts: [
            KeyFact('Papers', '${papers.length}'),
            KeyFact('Sittings', '${tt.sittings.length}', tone: missing.isEmpty ? null : Tone.wait),
            KeyFact('Invigilators', unstaffed == 0 ? 'All set' : '$unstaffed missing', tone: unstaffed == 0 ? Tone.ok : Tone.wait),
            KeyFact('Papers checked', '$accepted of ${papers.length}', tone: accepted == papers.length && papers.isNotEmpty ? Tone.ok : null),
          ],
          details: [('Starts', longDate((e['starts'] as int?) ?? 0)), ('Ends', longDate((e['ends'] as int?) ?? 0)), ('State', examStates[status])],
          children: [
            if (type == typeSupplementary) SuppSection(exam: exam),
            if (type != typeWritten) Padding(padding: const EdgeInsets.only(top: 14), child: Note(keepingWords(type, kindAutomatic), tint: Tint.muted)),
            Group(
              title: 'The exam',
              top: 18,
              children: [
                Item(icon: Icons.quiz_outlined, title: 'Question papers', meta: 'Make them from what each paper covers, check them, print them', chevron: true, onTap: () => go(context, ExamPapersPage(exam: exam))),
                Item(icon: Icons.grading_outlined, title: 'Papers and marks', meta: 'Scanning, marking, results and the state of the exam', chevron: true, onTap: () => go(context, ExamPage(exam: exam))),
                if (a.anywhere('exam_work', 'save')) Item(icon: Icons.tune, title: 'The steps', meta: 'Change the grades, papers, days or rules, then make the exam timetable again', chevron: true, onTap: () => go(context, ExamStepsPage(exam: exam))),
              ],
            ),
            DependentsCard(exam: exam),
            const SizedBox(height: 14),
            Note(
              published
                  ? 'The exam timetable is published. Teachers see their duties and families the timetable of their child. Later changes tell only the people they are about.'
                  : 'Nobody but the office sees this exam timetable until you publish it.',
              tint: Tint.muted,
            ),
            if (a.anywhere('exam_work', 'switch') && status < 4) Padding(padding: const EdgeInsets.only(top: 14), child: SwitchKindRow(exam: exam)),
          ],
        );
      },
    );
  }

  Future<void> _again(BuildContext context) async {
    final tt = loadExamTt(School.of(context).db, exam);
    final pick = await pickOne<Regen>(
      context,
      title: 'Make again',
      options: [for (final r in Regen.values) (r, regenWords(r), r == Regen.fixed ? '${plural(tt.sittings.where((x) => x.fixed).length, 'sitting')} fixed' : null)],
    );
    if (pick == null || !context.mounted) return;
    await go<void>(context, ExamGeneratePage(exam: exam, mode: pick));
  }

  Future<void> _publish(BuildContext context, String name, bool on) async {
    final s = School.of(context);
    final ok = await confirm(
      context,
      title: on ? 'Publish the exam timetable of $name?' : 'Take the exam timetable of $name back?',
      body: on ? 'Teachers are told of their invigilation duties and families of the exam timetable of their child. You can take it back.' : 'Teachers and families no longer see it until you publish it again.',
      yes: on ? 'Publish' : 'Take back',
    );
    if (!ok) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    final id = bytesOf(exam);
    s.sync.act(
      'exam_work',
      on ? 'publish' : 'unpublish',
      on ? ExamWorkPublish(exam: id) : ExamWorkUnpublish(exam: id),
      what: on ? 'Publish the exam timetable of $name' : 'Take back the exam timetable of $name',
      local: (l) => l.put('exams', {'id': id, 'timetable': on ? now : null, 'status': on ? ((s.db.value('SELECT status FROM exams WHERE id = ?', [id]) as int?) ?? 0).clamp(1, 4) : s.db.value('SELECT status FROM exams WHERE id = ?', [id]), 'updated': now}),
    );
    done(on ? 'Published. Teachers and families are being told.' : 'Taken back.', offline: !s.sync.online);
  }

  Future<void> _delete(BuildContext context, Map<String, Object?> e) async {
    final s = School.of(context);
    final name = (e['name'] as String?) ?? 'the exam';
    if (!await confirm(context, title: 'Delete $name?', body: 'The draft and its steps go. Only a draft can be deleted.', yes: 'Delete', danger: true)) return;
    deleteExamNow(s, e['id'] as List<int>, name);
    done('$name deleted.', offline: !s.sync.online);
    if (context.mounted) Navigator.of(context).maybePop();
  }
}
