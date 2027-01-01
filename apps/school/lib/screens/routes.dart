// Entry points between sections, so Today, search and notifications can open any screen
// without knowing how it is built. Each section file implements its own entries.

import 'grades.dart' show GradePage, SubjectPage, ClassTopicPage, ClassLessonPage;
import 'grades_class.dart' show AddStudentsPage;
import 'package:material_ui/material_ui.dart';

import '../data/ids.dart';
import '../online/classroom_page.dart' show openClassroom;
import '../online/online_data.dart' show lessonsOf;
import '../online/class_page.dart' show ClassPage;
import '../online/practice.dart' show TaskPage, TasksPage;
import '../ui/account.dart';
import '../ui/kit.dart' show CardList, Item, openSheet;
import '../ui/notifications.dart';
import '../ui/scope.dart';
import '../ui/search.dart';
import '../ui/snooze_button.dart';
import '../ui/today_items.dart';
import 'children.dart' as children;
import 'classes.dart' as classes;
import 'office.dart' as office;
import 'school_tab.dart' as school;
import 'rejected.dart';
import 'salaries_runs.dart' show PayslipPage;
import 'staff_pay.dart' show StaffPayPage;
import '../work/work_page.dart' show WorkPage;

/// Opens what resolves a Today item.
void openItem(BuildContext context, TodayItem item) {
  final s = School.of(context);
  final t = item.target;
  switch (item.go) {
    case Go.pay:
      children.openPay(context, invoice: t);
    case Go.payslip:
      if (t != null) go(context, PayslipPage(run: bytesOf(t), user: s.meBytes, name: 'Me'));
    case Go.advance:
      go(context, const StaffPayPage());
    case Go.child:
      if (t != null) children.openChild(context, t);
    case Go.transfer:
      if (t != null) children.openTransfer(context, t);
    case Go.register:
      if (t != null) classes.openRegister(context, t);
    case Go.review:
      if (t != null) classes.openReview(context, t);
    case Go.work:
      if (t != null) go(context, WorkPage(item: t));
    case Go.scan:
      if (t != null) classes.openScan(context, t);
    case Go.comments:
      if (t != null) classes.openComments(context, t);
    case Go.stream:
      if (t != null) classes.openStream(context, t);
    case Go.notice:
      if (t != null) school.openNotice(context, t);
    case Go.rejected:
      if (t != null) openRejected(context, t);
    case Go.transfers || Go.students:
      s.openSection('students');
    case Go.payments:
      // Fees: credit to apply, prompts that failed and waivers wait on Pending; drafts under Structures; takings under Payments
      s.openSection('fees/${t ?? 'todo'}');
    case Go.waivers:
      s.openSection('fees/todo');
    case Go.invites:
      s.openSection('people.staff.invites');
    case Go.incident:
      s.openSection('discipline');
    case Go.reports:
      s.openSection('exams');
    case Go.term:
      // terms are made in Academics; the Timetable page only keeps timetables and bell times
      s.openSection('academics');
    case Go.timetable:
      s.openSection('terms');
    case Go.visit:
      s.openSection('health');
    case Go.home:
      Navigator.of(context, rootNavigator: true).popUntil((r) => r.isFirst);
    case Go.live:
      final [id, ...who] = t!.split('|');
      final l = lessonsOf(s.db, where: 'm.id = ?', args: [bytesOf(id)]).firstOrNull;
      if (l == null || !l.open()) return s.openSection('lessons');
      openClassroom(context, l, student: who.firstOrNull);
    case Go.task:
      final [task, student] = t!.split('|');
      go(context, TaskPage(student: student, task: task));
    case Go.lessons:
      s.openSection('lessons');
    case Go.none:
      break;
  }
}

/// Everything on Today to deal with: the changes the school refused, then Needs you.
List<TodayItem> needsOf(SchoolCtx s, {List<Map<String, Object?>>? invites}) {
  final d = computeToday(s.db, s.access, cash: s.cash, invites: invites ?? pendingInvites(), school: s.id);
  return [...d.rejected, ...d.needs];
}

/// What the "needs you" pill and the red number on a school do: one thing opens that very thing, as tapping it on
/// Today would; several open a list of them, each opening its own thing.
void openNeeds(BuildContext context, {List<Map<String, Object?>>? invites}) {
  final items = needsOf(School.of(context), invites: invites);
  if (items.isEmpty) return;
  if (items.length == 1) return openItem(context, items.first);
  openSheet<void>(
    context,
    title: 'Needs you',
    builder: (c) => CardList([
        for (final it in items)
          Item(
            icon: it.icon,
            tint: it.tint,
            title: it.title,
            meta: it.meta,
            tag: it.tag,
            action: it.action,
            primary: it.primary,
            trailing: it.snooze == null ? null : SnoozeButton(item: it),
            onTap: () {
              Navigator.of(c).pop();
              openItem(context, it);
            },
          ),
    ]),
  );
}

/// Development (START=school/section/screen): opens a screen by key so it can be checked
/// without tapping through. Each section adds its screens here.
void devOpen(BuildContext context, SchoolCtx ctx, String key) {
  final c = context;
  final first = (String q) => ctx.db.first(q);
  String? hex(String q) {
    final r = first(q);
    return r == null ? null : hexOf(r.values.first);
  }

  switch (key) {
    case 'rejected':
      final id = hex('SELECT id FROM changes WHERE status = 3 LIMIT 1');
      if (id != null) openRejected(c, id);
    case 'search':
      openSearch(c, ctx);
    case 'account':
      openAccount(c, school: ctx);
    case 'notifications':
      openNotifications(c);
    case 'practice' || 'marked' || 'history' when ctx.access.online:
      final t = first('SELECT id, student FROM tasks WHERE status = ${key == 'practice' ? 0 : 2} LIMIT 1');
      if (t != null) go(c, key == 'history' ? TasksPage(student: hexOf(t['student'])) : TaskPage(student: hexOf(t['student']), task: hexOf(t['id'])));
    case 'grade' || 'grade-stream' || 'grade-subjects' || 'grade-attendance' || 'grade-add':
      final st = first('SELECT id, grade, year FROM streams WHERE closed IS NULL ORDER BY year DESC LIMIT 1');
      if (st != null) {
        if (key == 'grade-add') {
          go(c, AddStudentsPage(stream: hexOf(st['id'])));
          return;
        }
        go(c, _GradeDev(grade: hexOf(st['grade']), year: (st['year'] as int?) ?? DateTime.now().year, stream: key == 'grade' ? null : hexOf(st['id']), inner: key == 'grade-subjects' ? 'subjects' : key == 'grade-attendance' ? 'attendance' : 'students'));
      }
    case 'class-topic' || 'class-mastery' || 'class-lesson':
      final al = first('SELECT a.stream, a.subject FROM allocations a JOIN topics t ON t.subject = a.subject LIMIT 1');
      if (al == null) return;
      final t = first("SELECT id FROM topics WHERE subject = x'${hexOf(al['subject'])}' ORDER BY position LIMIT 1");
      if (t == null) return;
      if (key == 'class-lesson') {
        final l = first("SELECT id, name FROM lessons WHERE topic = x'${hexOf(t['id'])}' ORDER BY position LIMIT 1");
        if (l != null) go(c, ClassLessonPage(lesson: hexOf(l['id']), topic: hexOf(t['id']), stream: hexOf(al['stream']), name: (l['name'] as String?) ?? ''));
        return;
      }
      go(c, ClassTopicPage(topic: hexOf(t['id']), stream: hexOf(al['stream']), tab: key == 'class-mastery' ? 'mastery' : 'lessons'));
    case 'subject':
      final id = hex('SELECT id FROM allocations LIMIT 1');
      if (id != null) go(c, SubjectPage(allocation: id));
    case 'class' when ctx.access.online:
      final id = hex('SELECT id FROM streams LIMIT 1');
      if (id != null) go(c, ClassPage(stream: id));
    default:
      children.dev(c, ctx, key);
      classes.dev(c, ctx, key);
      office.dev(c, ctx, key);
      school.dev(c, ctx, key);
  }
}

/// Development: a grade page opened on a class (and its Subjects tab).
class _GradeDev extends StatelessWidget {
  const _GradeDev({required this.grade, required this.year, this.stream, this.inner = 'students'});
  final String grade;
  final int year;
  final String? stream;
  final String inner;
  @override
  Widget build(BuildContext context) => GradePage(grade: grade, year: year, stream: stream, inner: inner);
}
