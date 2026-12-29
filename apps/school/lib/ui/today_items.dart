// Today, computed from the school's tables on this device (no table of its own). Each item names
// its context (child, stream or area), opens what resolves it, and disappears when the fact behind
// it changes. Order: changes the school refused, Now (lesson), Needs you (soonest deadline first),
// Updates (last 7 days, newest first).

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/days.dart';
import '../data/dispute_data.dart';
import '../data/access.dart';
import '../data/db.dart';
import '../data/ids.dart';
import '../online/practice.dart' show Task, TaskStatus, tasksOf;
import '../online/online_data.dart' show Lesson, lessonsOf, offersFor, studentLessons, whenWords;
import 'kit.dart';
import '../screens/classes_data.dart' show reportSet, isClassTeacher;
import '../screens/salary_data.dart' show plainCash;
import '../session.dart';

enum Go {
  home,
  pay,
  register,
  review,
  scan,
  comments,
  transfer,
  transfers,
  students,
  visit,
  payments,
  waivers,
  incident,
  reports,
  notice,
  invites,
  term,
  timetable,
  rejected,
  child,
  stream,
  lessons,
  live,
  task,
  payslip,
  advance,
  dispute,
  none,
}

class TodayItem {
  TodayItem({
    required this.icon,
    required this.tint,
    required this.title,
    this.meta = '',
    this.tag,
    this.action,
    this.primary = false,
    this.go = Go.none,
    this.target,
    this.when = 0,
    this.waiting = false,
  });
  final IconData icon;
  final Tint tint;
  final String title;
  final String meta;
  final String? tag;
  final String? action;
  final bool primary;
  final Go go;

  /// The row the item is about (invoice, stream, notice, change …), hex.
  final String? target;

  /// Deadline (Needs you) or event time (Updates), ms.
  final int when;
  final bool waiting;
}

class TodayData {
  TodayData(this.rejected, this.needs, this.updates);
  final List<TodayItem> rejected;
  final List<TodayItem> needs;
  final List<TodayItem> updates;
  bool get empty => rejected.isEmpty && needs.isEmpty && updates.isEmpty;
}

const todayTables = {
  'changes',
  'invoices',
  'settlements',
  'payments',
  'requests',
  'attendance',
  'registers',
  'visits',
  'incidents',
  'reports',
  'results',
  'answers',
  'sheets',
  'notices',
  'reads',
  'waivers',
  'memberships',
  'terms',
  'timetables',
  'structures',
  'assessments',
  'homeworks',
  'transfers',
  'offers',
  'meetings',
  'payslips',
  'runs',
  'advances',
  'staffloans',
  'disbursements',
  'payreceipts',
  'disputes',
  'disputesteps',
};

int dayStart([DateTime? d]) {
  final x = (d ?? DateTime.now()).toUtc();
  return DateTime.utc(x.year, x.month, x.day).millisecondsSinceEpoch;
}

String firstName(String? n) => (n ?? '').split(' ').first;

/// What the red number on a school and the pill on Today show: the changes the school refused plus everything under
/// Needs you, so it is the number of things Today lists to deal with.
int needsCount(Db db, Access a) {
  final d = computeToday(db, a, invites: pendingInvites());
  return d.rejected.length + d.needs.length;
}

List<Map<String, Object?>> pendingInvites() {
  try {
    return session.user.schools().where((x) => x['membership'] == 0).toList();
  } catch (_) {
    return const []; // no signed-in user (a screen test)
  }
}

/// [cash] formats cents in the school's currency (SchoolCtx.cash); without it, plain numbers.
/// [invites]: the user's invitations to other schools (from the user file), shown as Needs you.
TodayData computeToday(Db db, Access a, {String Function(int? cents)? cash, List<Map<String, Object?>> invites = const []}) {
  String money(int cents) => cash?.call(cents) ?? n(cents / 100);
  final now = DateTime.now().millisecondsSinceEpoch;
  final week = now - 7 * 86400000;
  final today = dayStart();
  final rejected = <TodayItem>[];
  final needs = <TodayItem>[];
  final updates = <TodayItem>[];
  final me = bytesOf(a.me);

  // 1. changes the school refused
  if (db.hasTable('changes')) {
    for (final c in db.select('SELECT id, "values", error, created FROM changes WHERE status = 3 ORDER BY created DESC')) {
      final what = RegExp(r'"what":"((?:[^"\\]|\\.)*)"').firstMatch((c['values'] as String?) ?? '')?.group(1);
      rejected.add(
        TodayItem(
          icon: Icons.error_outline,
          tint: Tint.red,
          title: what == null ? 'A change was not applied' : 'Not applied: $what',
          meta: 'The school refused this change. Tap to see why.',
          action: 'Why',
          go: Go.rejected,
          target: hexOf(c['id']),
          when: (c['created'] as int?) ?? 0,
        ),
      );
    }
  }

  // Online school: lessons that start soon or run now (once per child), classes offered to me
  if (a.online) {
    void lesson(Lesson l, String? tag, {String? student}) => needs.add(
      TodayItem(
        icon: LucideIcons.video,
        tint: l.live ? Tint.teal : Tint.ink,
        title: l.subject.name,
        meta: l.live ? 'Live now' : whenWords(l.starts),
        tag: tag,
        action: l.open() ? (student == null ? 'Open' : 'Join') : 'See',
        primary: l.open(),
        go: l.open() ? Go.live : Go.lessons,
        target: student == null ? l.id : '${l.id}|$student',
        when: l.starts,
      ),
    );
    for (final c in a.children) {
      for (final l in studentLessons(db, c, limit: 3).where((l) => l.starts < now + 86400000)) {
        lesson(l, c == a.self ? null : firstName(db.value('SELECT name FROM students WHERE id = ?', [bytesOf(c)]) as String?), student: c);
      }
      // the tests and practice waiting for them, the one due first at the top
      for (final Task t in tasksOf(db, c, limit: 6).where((t) => t.todo)) {
        needs.add(
          TodayItem(
            icon: LucideIcons.pencilLine,
            tint: t.due != null && t.due! < now ? Tint.amber : Tint.ink,
            title: t.kind == 0 ? '${t.subject.name} starting test' : '${t.subject.name} practice',
            meta: t.status == TaskStatus.failed
                ? 'Could not be marked. Hand it in again.'
                : t.due == null
                ? '${t.questions} questions'
                : t.due! < now
                ? 'was for ${whenWords(t.due!)}'
                : 'for ${whenWords(t.due!)}',
            tag: c == a.self ? null : firstName(db.value('SELECT name FROM students WHERE id = ?', [bytesOf(c)]) as String?),
            action: t.answered == 0 ? 'Start' : 'Continue',
            go: Go.task,
            target: '${t.id}|$c',
            when: t.due ?? now + 86400000,
          ),
        );
      }
    }
    if (a.teacher) {
      for (final l in lessonsOf(db, where: 'm.teacher = ? AND m.status <> 4', args: [me], limit: 3).where((l) => l.starts < now + 86400000)) {
        lesson(l, l.streamName);
      }
      for (final o in offersFor(db, me)) {
        needs.add(
          TodayItem(
            icon: Icons.groups_outlined,
            tint: Tint.amber,
            title: o.meeting == null ? 'New class: ${o.subject.name}' : 'Teach one lesson: ${o.subject.name}',
            meta: 'Answer by ${whenWords(o.expires)}',
            tag: o.subject.gradeName,
            action: 'See',
            primary: true,
            go: Go.lessons,
            target: o.id,
            when: o.expires,
          ),
        );
      }
    }
  }

  // Guardian: per child
  final kids = {
    for (final c in a.children) c: firstName(db.value('SELECT name FROM students WHERE id = ?', [bytesOf(c)]) as String?),
  };
  for (final e in kids.entries) {
    final kid = bytesOf(e.key);
    for (final inv in db.select(
      '''SELECT i.id, i.total, i.waived, i.due, coalesce((SELECT sum(amount) FROM settlements WHERE invoice = i.id), 0) AS paid, coalesce(s.name, (SELECT group_concat(j.name, ', ') FROM items t JOIN subjects j ON j.id = t.subject WHERE t.invoice = i.id)) AS sname
         FROM invoices i LEFT JOIN structures s ON s.id = i.structure WHERE i.student = ? AND i.status IN (0, 1)''',
      [kid],
    )) {
      final bal = ((inv['total'] as int?) ?? 0) - ((inv['waived'] as int?) ?? 0) - (inv['paid'] as int);
      if (bal <= 0) continue;
      final due = (inv['due'] as int?) ?? now;
      needs.add(
        TodayItem(
          icon: Icons.account_balance_wallet_outlined,
          tint: due < now ? Tint.red : Tint.amber,
          title: (inv['sname'] as String?) ?? 'School fees',
          meta: '${money(bal)} ${due < now ? 'overdue since' : 'due'} ${date(due)}',
          tag: e.value,
          action: 'Pay',
          primary: true,
          go: Go.pay,
          target: hexOf(inv['id']),
          when: due,
        ),
      );
    }
    for (final at in db.select('SELECT status, reason, updated FROM attendance WHERE student = ? AND day = ?', [kid, today])) {
      const words = ['Absent today', 'Late today', 'Excused today', 'Off sick today', 'Left early today'];
      updates.add(
        TodayItem(
          icon: Icons.event_busy_outlined,
          tint: Tint.amber,
          title: words[(at['status'] as int?)?.clamp(0, 4) ?? 0],
          meta: (at['reason'] as String?) ?? '',
          tag: e.value,
          go: Go.child,
          target: e.key,
          when: (at['updated'] as int?) ?? today,
        ),
      );
    }
    for (final v in db.select('SELECT id, complaint, outcome, time FROM visits WHERE student = ? AND time > ? ORDER BY time DESC', [kid, week])) {
      final out = switch (v['outcome']) {
        1 => 'Sent home',
        2 => 'Taken to hospital',
        0 => 'Back in class',
        _ => 'In the sick bay',
      };
      updates.add(
        TodayItem(
          icon: Icons.medical_services_outlined,
          tint: Tint.red,
          title: '${e.value} visited the sick bay',
          meta: '${v['complaint'] ?? ''} · $out · ${time(v['time'] as int?)}',
          tag: e.value,
          go: Go.child,
          target: e.key,
          when: (v['time'] as int?) ?? 0,
        ),
      );
    }
    for (final r in db.select('SELECT id, mean, rank, cohort, published, updated FROM reports WHERE student = ? AND status = 1 AND coalesce(updated, published) > ?', [
      kid,
      week,
    ])) {
      final mean = r['mean'] == null ? '' : 'Mean ${((r['mean'] as int) / 100).toStringAsFixed(0)}';
      final pos = r['rank'] == null ? '' : ' · ${r['rank']} of ${r['cohort']}';
      updates.add(
        TodayItem(
          icon: Icons.description_outlined,
          tint: Tint.teal,
          title: 'Report is out',
          meta: '$mean$pos',
          tag: e.value,
          go: Go.child,
          target: e.key,
          when: (r['updated'] as int?) ?? 0,
        ),
      );
    }
    final marks = db.select(
      'SELECT r.released, coalesce(a.title, h.title, (SELECT e.name FROM papers p JOIN exams e ON e.id = p.exam WHERE p.id = r.item)) AS title '
      'FROM results r LEFT JOIN assessments a ON a.id = r.item LEFT JOIN homeworks h ON h.id = r.item WHERE r.student = ? AND r.released > ? ORDER BY r.released DESC',
      [kid, week],
    );
    if (marks.isNotEmpty) {
      updates.add(
        TodayItem(
          icon: LucideIcons.circleCheckBig,
          tint: Tint.teal,
          title: marks.length == 1 ? 'New mark' : '${marks.length} new marks',
          meta: [for (final m in marks.take(3)) (m['title'] as String?) ?? 'Work'].join(', '),
          tag: e.value,
          go: Go.child,
          target: e.key,
          when: (marks.first['released'] as int?) ?? now,
        ),
      );
    }
    for (final p in db.select('SELECT amount, paid, method FROM payments WHERE student = ? AND status != 2 AND paid > ? ORDER BY paid DESC', [kid, week])) {
      updates.add(
        TodayItem(
          icon: Icons.payments_outlined,
          tint: Tint.teal,
          title: 'Payment received',
          meta: money((p['amount'] as int?) ?? 0),
          tag: e.value,
          go: Go.child,
          target: e.key,
          when: (p['paid'] as int?) ?? 0,
        ),
      );
    }
    if (db.hasTable('transfers')) {
      for (final t in db.select('SELECT status, created, updated, expires FROM transfers WHERE student = ? AND way = 0 AND status IN (0, 1, 3) ORDER BY created DESC LIMIT 1', [
        kid,
      ])) {
        if (t['status'] == 1) {
          // released by the school but held until the fees are paid (or the school lifts the hold)
          needs.add(
            TodayItem(
              icon: Icons.swap_horiz,
              tint: Tint.red,
              title: '${e.value}\'s transfer is held',
              meta: 'Fees are owed · pay them, or ask the school to lift the hold',
              tag: e.value,
              action: 'Pay',
              primary: true,
              go: Go.pay,
              target: (() {
                final inv = db.first('SELECT id FROM invoices WHERE student = ? AND status IN (0, 1) ORDER BY due LIMIT 1', [kid]);
                return inv == null ? null : hexOf(inv['id']);
              })(),
              when: (t['updated'] as int?) ?? now,
            ),
          );
          continue;
        }
        final ready = t['status'] == 3;
        if (!ready && !a.can('transfers', 'approve', [(scope: Scope.student, object: e.key)])) continue;
        needs.add(
          TodayItem(
            icon: Icons.swap_horiz,
            tint: ready ? Tint.teal : Tint.amber,
            title: ready ? 'Transfer code ready' : 'Approve ${e.value}\'s transfer',
            meta: ready ? 'Give it to the new school · works until ${date((t['expires'] as int?) ?? now)}' : 'The school released ${e.value} · choose which records go',
            tag: e.value,
            action: ready ? 'Code' : 'Approve',
            primary: !ready,
            go: Go.transfer,
            target: e.key,
            when: (t['updated'] as int?) ?? now,
          ),
        );
      }
    }
    for (final i in db.select('SELECT description, kind, notified FROM incidents WHERE student = ? AND notified > ?', [kid, week])) {
      updates.add(
        TodayItem(
          icon: Icons.flag_outlined,
          tint: Tint.red,
          title: 'Incident reported',
          // guardians get their own row without the description, which may name other students
          meta: ((i['description'] as String?)?.isNotEmpty == true ? i['description'] as String : null) ?? const ['Misconduct', 'Bullying', 'Absenteeism', 'Damage to property', 'Other'][((i['kind'] as int?) ?? 0).clamp(0, 4)],
          tag: e.value,
          go: Go.child,
          target: e.key,
          when: (i['notified'] as int?) ?? 0,
        ),
      );
    }
  }

  // Class teacher / cover: today's register
  if (isSchoolDay(DateTime.now())) {
    for (final s in a.classStreams.keys.where((k) => !a.shut.contains(k))) {
      final taken = db.count('SELECT count(*) FROM registers WHERE stream = ? AND day = ?', [bytesOf(s), today]) > 0;
      if (taken || !a.can('registers', 'take', [(scope: Scope.stream, object: s)])) continue;
      final name = _stream(db, s);
      final size = db.count('SELECT count(*) FROM placements WHERE stream = ? AND "left" IS NULL', [bytesOf(s)]);
      needs.add(
        TodayItem(
          icon: Icons.fact_check_outlined,
          tint: Tint.red,
          title: 'Take register',
          meta: plural(size, 'student'),
          tag: name,
          action: 'Take',
          primary: true,
          go: Go.register,
          target: s,
          when: today + 9 * 3600000,
        ),
      );
    }
  }

  // Register cover: starting (given in the last 7 days) and ending (within a day)
  for (final c in a.classStreams.entries.where((e) => !a.shut.contains(e.key))) {
    final until = c.value;
    if (until == null) continue;
    final name = _stream(db, c.key);
    final given =
        db.value('SELECT max(created) FROM relations WHERE kind = 0 AND holder = ? AND resource = ? AND object = ? AND expires = ?', [
              bytesOf(a.me),
              Scope.stream,
              bytesOf(c.key),
              until,
            ])
            as int?;
    if (until - now < 86400000) {
      updates.add(
        TodayItem(
          icon: LucideIcons.timer,
          tint: Tint.amber,
          title: 'Register cover ends ${time(until)}',
          meta: 'After that $name leaves your Classes',
          tag: name,
          go: Go.stream,
          target: c.key,
          when: until - 86400000,
        ),
      );
    } else if (given != null && given > week) {
      updates.add(
        TodayItem(
          icon: LucideIcons.calendarCheck,
          tint: Tint.teal,
          title: 'You cover $name',
          meta: 'Register until ${date(until)}',
          tag: name,
          go: Go.stream,
          target: c.key,
          when: given,
        ),
      );
    }
  }

  // Report comments missing once a class's reports exist (class comment and subject lines)
  for (final st in a.streams) {
    final r = reportSet(db, a, st);
    if (r == null) continue;
    final missing = (isClassTeacher(a, st) ? r.total - r.classWritten : 0) + (r.lineTotal - r.lineWritten);
    if (missing <= 0) continue;
    final name = _stream(db, st);
    needs.add(
      TodayItem(
        icon: Icons.edit_note,
        tint: Tint.amber,
        title: 'Write ${plural(missing, 'report comment')}',
        meta: r.title,
        tag: name,
        action: 'Write',
        go: Go.comments,
        target: st,
        when: now + 2 * 86400000,
      ),
    );
  }

  // Subject teacher: AI marks to review, scans to upload
  for (final t in a.liveTeaching) {
    final alloc = bytesOf(t.allocation);
    for (final w in db.select(
      '''SELECT x.id, x.title, x.due, (SELECT count(*) FROM answers a WHERE a.item = x.id AND a.unsure IS NOT NULL) AS unsure,
                (SELECT count(*) FROM sheets h WHERE h.item = x.id AND h.status = 3) AS problems,
                (SELECT count(*) FROM results r WHERE r.item = x.id) + (SELECT count(*) FROM sheets h WHERE h.item = x.id) AS got
         FROM (SELECT id, title, due FROM assessments WHERE allocation = ? UNION ALL SELECT id, title, due FROM homeworks WHERE allocation = ?) x''',
      [alloc, alloc],
    )) {
      final name = _stream(db, t.stream);
      if ((w['unsure'] as int) > 0) {
        needs.add(
          TodayItem(
            icon: Icons.rate_review_outlined,
            tint: Tint.amber,
            title: 'Review ${plural(w['unsure'] as int, 'AI mark')}',
            meta: '${w['title']} · answers the AI was unsure about',
            tag: name,
            action: 'Review',
            go: Go.review,
            target: hexOf(w['id']),
            when: (w['due'] as int?) ?? now,
          ),
        );
      }
      if ((w['problems'] as int) > 0) {
        needs.add(
          TodayItem(
            icon: Icons.document_scanner_outlined,
            tint: Tint.amber,
            title: 'Sort out ${plural(w['problems'] as int, 'scanned page')}',
            meta: '${w['title']} · could not be read or matched to a student',
            tag: name,
            action: 'Open',
            go: Go.scan,
            target: hexOf(w['id']),
            when: (w['due'] as int?) ?? now,
          ),
        );
      } else if ((w['got'] as int) == 0 && w['due'] != null && (w['due'] as int) <= now + 86400000 && (w['due'] as int) > now - 14 * 86400000) {
        needs.add(
          TodayItem(
            icon: Icons.document_scanner_outlined,
            tint: Tint.ink,
            title: 'Upload scans',
            meta: '${w['title']} · due ${date(w['due'] as int)}',
            tag: name,
            action: 'Scan',
            go: Go.scan,
            target: hexOf(w['id']),
            when: w['due'] as int,
          ),
        );
      }
    }
  }

  // Office areas: each item only when this person may do what it asks (holding an area through
  // one action, e.g. teachers reporting incidents, must not ask them to decide on incidents)
  final areaKeys = {for (final x in a.officeAreas) x.key};
  if (areaKeys.contains('fees')) {
    final credit = db.count('SELECT count(*) FROM payments p WHERE p.status = 1 AND EXISTS (SELECT 1 FROM invoices i WHERE i.student = p.student AND i.status IN (0, 1))');
    if (credit > 0 && a.anywhere('payments', 'apply'))
      needs.add(
        TodayItem(
          icon: Icons.link,
          tint: Tint.amber,
          title: 'Apply ${plural(credit, 'credit')}',
          meta: 'Unused credit for students who owe on an invoice',
          tag: 'Fees',
          action: 'Apply',
          go: Go.payments,
          when: now,
        ),
      );
    final drafts = db.count('SELECT count(*) FROM structures WHERE status = 0');
    if (drafts > 0 && a.anywhere('structures', 'publish'))
      needs.add(
        TodayItem(
          icon: Icons.receipt_long_outlined,
          tint: Tint.ink,
          title: 'Publish ${plural(drafts, 'fee structure')}',
          meta: 'Drafts are not billed yet',
          tag: 'Fees',
          action: 'Open',
          go: Go.payments,
          target: 'structures',
          when: now + 86400000,
        ),
      );
    final waivers = db.count('SELECT count(*) FROM waivers WHERE staff IS NULL AND ended IS NULL');
    if (waivers > 0 && a.anywhere('waivers', 'approve'))
      needs.add(
        TodayItem(
          icon: Icons.volunteer_activism_outlined,
          tint: Tint.amber,
          title: 'Approve ${plural(waivers, 'waiver')}',
          meta: 'Discounts and sponsorships waiting',
          tag: 'Fees',
          action: 'Open',
          go: Go.waivers,
          when: now,
        ),
      );
    final failed = db.count(
      "SELECT count(*) FROM requests r WHERE r.status IN (3, 4) AND r.updated > ? AND NOT EXISTS (SELECT 1 FROM requests n WHERE n.student = r.student AND coalesce(n.invoice, x'00') = coalesce(r.invoice, x'00') AND n.created > r.created)",
      [now - 86400000],
    );
    if (failed > 0 && a.anywhere('requests', 'push'))
      needs.add(
        TodayItem(
          icon: Icons.sms_failed_outlined,
          tint: Tint.amber,
          title: '${plural(failed, 'M-Pesa prompt')} did not go through',
          meta: 'Send again or share the paybill',
          tag: 'Fees',
          action: 'Open',
          go: Go.payments,
          when: now,
        ),
      );
    final sum = (db.value('SELECT sum(amount) FROM payments WHERE status != 2 AND paid >= ?', [today]) as int?) ?? 0;
    final cnt = db.count('SELECT count(*) FROM payments WHERE status != 2 AND paid >= ?', [today]);
    final last = (db.value('SELECT max(paid) FROM payments WHERE status != 2 AND paid >= ?', [today]) as int?) ?? today;
    if (cnt > 0)
      updates.add(
        TodayItem(icon: Icons.payments_outlined, tint: Tint.teal, title: '${money(sum)} collected today', meta: plural(cnt, 'payment'), tag: 'Fees', go: Go.payments, target: 'payments', when: last),
      );
  }
  if (areaKeys.contains('people')) {
    final old = db.count('SELECT count(*) FROM memberships WHERE status = 0 AND created < ?', [now - 3 * 86400000]);
    if (old > 0 && a.anywhere('memberships', 'resend'))
      needs.add(
        TodayItem(
          icon: Icons.person_add_alt,
          tint: Tint.amber,
          title: '${plural(old, 'invite')} not accepted',
          meta: 'Sent more than 3 days ago',
          tag: 'People',
          action: 'Resend',
          go: Go.invites,
          when: now,
        ),
      );
  }
  if (areaKeys.contains('discipline')) {
    final open = db.count('SELECT count(DISTINCT event) FROM incidents WHERE status = 0 AND action IS NULL');
    if (open > 0 && a.anywhere('incidents', 'decide'))
      needs.add(
        TodayItem(
          icon: Icons.flag_outlined,
          tint: Tint.red,
          title: 'Decide on ${plural(open, 'incident')}',
          meta: 'Reported and waiting for an action',
          tag: 'Discipline',
          action: 'Decide',
          go: Go.incident,
          when: now,
        ),
      );
  }
  if (areaKeys.contains('exams')) {
    final ready = db.count('SELECT count(*) FROM reports WHERE status = 0');
    if (ready > 0 && (a.anywhere('reports', 'publish') || a.anywhere('reports', 'publish_all')))
      needs.add(
        TodayItem(
          icon: Icons.description_outlined,
          tint: Tint.amber,
          title: 'Publish reports',
          meta: '${plural(ready, 'report')} in draft',
          tag: 'Reports',
          action: 'Publish',
          primary: true,
          go: Go.reports,
          when: now,
        ),
      );
  }
  if (areaKeys.contains('terms') && a.offline) {
    final next = db.count('SELECT count(*) FROM terms WHERE starts > ?', [now]);
    final current = db.count('SELECT count(*) FROM terms WHERE starts <= ? AND ends >= ?', [now, now]);
    if (next == 0 && current > 0 && a.anywhere('terms', 'create'))
      needs.add(
        TodayItem(
          icon: Icons.event_outlined,
          tint: Tint.amber,
          title: 'Create next term',
          meta: 'Fee structures and the timetable need it',
          tag: 'Terms',
          action: 'Create',
          go: Go.term,
          when: now + 7 * 86400000,
        ),
      );
    final drafts = db.count('SELECT count(*) FROM timetables WHERE status = 0');
    if (drafts > 0 && a.anywhere('timetables', 'publish'))
      needs.add(
        TodayItem(
          icon: Icons.calendar_view_week_outlined,
          tint: Tint.ink,
          title: 'Timetable draft waiting',
          meta: 'Publish it so teachers and guardians see it',
          tag: 'Timetable',
          action: 'Open',
          go: Go.timetable,
          when: now + 86400000,
        ),
      );
  }
  if (areaKeys.contains('health')) {
    final inBay = db.count('SELECT count(*) FROM visits WHERE outcome = 3');
    if (inBay > 0 && a.anywhere('visits', 'edit'))
      needs.add(
        TodayItem(
          icon: Icons.medical_services_outlined,
          tint: Tint.red,
          title: '${plural(inBay, 'student')} in the sick bay',
          meta: 'Record an outcome for each',
          tag: 'Health',
          action: 'Open',
          go: Go.visit,
          when: now,
        ),
      );
  }
  if (areaKeys.contains('students') && db.hasTable('transfers')) {
    final held = db.count('SELECT count(*) FROM transfers WHERE way = 0 AND status = 1');
    if (held > 0 && (a.anywhere('transfers', 'release') || a.anywhere('transfers', 'override'))) {
      needs.add(
        TodayItem(
          icon: Icons.swap_horiz,
          tint: Tint.red,
          title: '${plural(held, 'transfer')} held for fees',
          meta: a.anywhere('transfers', 'override') ? 'Fees are owed · settle them or lift the hold' : 'Fees are owed before the student can leave',
          tag: 'Students',
          action: 'Open',
          go: Go.transfers,
          when: now,
        ),
      );
    }
    final ready = db.count('SELECT count(*) FROM transfers WHERE way = 0 AND status = 3');
    if (ready > 0 && a.anywhere('transfers', 'release')) {
      needs.add(
        TodayItem(
          icon: Icons.qr_code,
          tint: Tint.teal,
          title: '${plural(ready, 'transfer code')} ready',
          meta: 'The new school uses the code to receive the student',
          tag: 'Students',
          action: 'Open',
          go: Go.transfers,
          when: now + 86400000,
        ),
      );
    }
  }
  if (areaKeys.contains('students')) {
    final adm = db.count('SELECT count(*) FROM students WHERE created > ?', [week]);
    final newest = (db.value('SELECT max(created) FROM students WHERE created > ?', [week]) as int?) ?? week;
    if (adm > 0)
      updates.add(TodayItem(icon: Icons.person_add_alt, tint: Tint.ink, title: '${plural(adm, 'new admission')}', meta: 'In the last 7 days', tag: 'Students', go: Go.students, when: newest));
  }

  // Everyone: invitations to other schools (answered on the schools list)
  for (final inv in invites) {
    needs.add(
      TodayItem(
        icon: LucideIcons.mail,
        tint: Tint.teal,
        title: 'Invited to ${inv['name']}',
        meta: 'Accept or decline on your schools list',
        action: 'Open',
        go: Go.home,
        when: now,
      ),
    );
  }

  // Everyone: pinned notices not read (new ones are listed under Notices on the same page)
  for (final nt in db.select(
    'SELECT id, title, pinned, published FROM notices n WHERE published IS NOT NULL AND (expires IS NULL OR expires > ?) AND (published > ? OR pinned = 1) AND NOT EXISTS (SELECT 1 FROM reads r WHERE r.notice = n.id AND r.user = ?) ORDER BY published DESC',
    [now, week, me],
  )) {
    final item = TodayItem(
      icon: Icons.campaign_outlined,
      tint: Tint.ink,
      title: nt['title'] as String? ?? 'Notice',
      meta: 'New notice · ${ago(nt['published'] as int?)}',
      tag: 'Notice',
      action: 'Read',
      go: Go.notice,
      target: hexOf(nt['id']),
      when: (nt['published'] as int?) ?? 0,
    );
    if (nt['pinned'] == 1) needs.add(item);
  }

  needs.sort((x, y) => x.when.compareTo(y.when));
  // Your pay, once it is paid: each month's payslip arrives only to the person it is for, and only after the school has paid it.
  // A payment sent by M-Pesa shows as soon as it is paid, with its receipt, even while the rest of the run is still being paid.
  if (a.anywhere('payslips', 'mine') && db.hasTable('payslips')) {
    final withPayouts = db.hasTable('disbursements');
    for (final r in db.select(
      withPayouts
          ? 'SELECT p.net AS net, p.run AS run, r.month AS month, COALESCE(r.paid, d.settled) AS paid, d.receipt AS receipt, d.provider AS provider FROM payslips p JOIN runs r ON r.id = p.run LEFT JOIN disbursements d ON d.run = p.run AND d.user = p.user AND d.purpose = 0 AND d.state = 4 WHERE p.user = ? AND p.expense IS NOT NULL AND COALESCE(r.paid, d.settled) > ? ORDER BY COALESCE(r.paid, d.settled) DESC LIMIT 3'
          : 'SELECT p.net AS net, p.run AS run, r.month AS month, r.paid AS paid, NULL AS receipt, NULL AS provider FROM payslips p JOIN runs r ON r.id = p.run WHERE p.user = ? AND r.status = 2 AND p.expense IS NOT NULL AND r.paid > ? ORDER BY r.paid DESC LIMIT 3',
      [bytesOf(a.me), now - 45 * 86400000],
    )) {
      final month = const ['', 'January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'][(r['month'] as int) % 100];
      final sent = r['receipt'] != null;
      updates.add(TodayItem(
        icon: Icons.payments_outlined,
        tint: Tint.teal,
        title: 'Your $month pay of ${plainCash(money(r['net'] as int))} was ${sent ? 'sent' : 'paid'}',
        meta: sent ? '${r['provider'] == 2 ? 'Simulated M-Pesa' : 'M-Pesa'} · Receipt ${r['receipt']} · Open your payslip' : 'Open your payslip',
        tag: 'Pay',
        go: Go.payslip,
        target: hexOf(r['run']),
        when: r['paid'] as int,
      ));
    }
  }
  // A loan: the terms to read and accept, then paid out.
  if (a.anywhere('staffloans', 'request') && db.hasTable('staffloans')) {
    for (final r in db.select('SELECT id, amount, status, note, updated FROM staffloans WHERE user = ? AND status IN (1, 3, 5) AND updated > ? ORDER BY updated DESC LIMIT 3', [bytesOf(a.me), now - 30 * 86400000])) {
      final st = r['status'] as int;
      final item = TodayItem(
        icon: st == 5 ? Icons.block : Icons.account_balance_outlined,
        tint: st == 5 ? Tint.amber : Tint.teal,
        title: st == 1 ? 'Your loan of ${plainCash(money(r['amount'] as int))} is agreed: read the terms and accept' : st == 3 ? 'Your loan of ${plainCash(money(r['amount'] as int))} was paid out' : 'Your loan request was not approved',
        meta: st == 5 && r['note'] != null ? '${r['note']}' : 'Open your pay',
        tag: 'Pay',
        action: st == 1 ? 'Read' : null,
        go: Go.advance,
        target: hexOf(r['id']),
        when: r['updated'] as int,
      );
      (st == 1 ? needs : updates).add(item);
    }
  }
  // An advance you asked for: approved, refused or paid out.
  if (a.anywhere('advances', 'request') && db.hasTable('advances')) {
    for (final r in db.select('SELECT id, amount, status, note, updated FROM advances WHERE user = ? AND status IN (1, 2, 3) AND updated > ? ORDER BY updated DESC LIMIT 3', [bytesOf(a.me), now - 14 * 86400000])) {
      final st = r['status'] as int;
      updates.add(TodayItem(
        icon: st == 3 ? Icons.block : Icons.request_quote_outlined,
        tint: st == 3 ? Tint.amber : Tint.teal,
        title: st == 1 ? 'Your advance of ${plainCash(money(r['amount'] as int))} was approved' : st == 2 ? 'Your advance of ${plainCash(money(r['amount'] as int))} was paid out' : 'Your advance request was not approved',
        meta: st == 3 && r['note'] != null ? '${r['note']}' : 'Open your pay',
        tag: 'Pay',
        go: Go.advance,
        target: hexOf(r['id']),
        when: r['updated'] as int,
      ));
    }
  }
  // Disputes: what waits for this person. The person: finance answered, or an owner decided and they may open it once more. Finance: to answer.
  // Owners: with an owner, or overdue. Nobody sees their own dispute as something to answer.
  for (final x in disputeNeeds(db, a)) {
    final d = x.d, n = numberOf(d['number']);
    final name = firstName(d['name'] as String?);
    final what = paidKind(d['kind']);
    final amt = plainCash(money(d['amount'] as int));
    final overdue = d['overdue'] != null;
    final since = (d['since'] as int?) ?? now;
    final waiting = since < now - day ? '${((now - since) ~/ day)} days' : 'today';
    needs.add(TodayItem(
      icon: Icons.flag_outlined,
      tint: overdue ? Tint.red : Tint.amber,
      title: switch (x.role) {
        'person' when d['status'] == dAnswered => 'Finance answered your dispute $n: say if you got it',
        'person' => 'An owner decided dispute $n: you may open it once more',
        'owner' when d['status'] == dOwner => '$name says the $what of $amt is still not received ($n)',
        _ => '$name says a $what of $amt did not arrive ($n)',
      },
      meta: x.role == 'person' ? 'Open it to read the answer' : '${overdue ? 'OVERDUE · ' : ''}${disputeChip(d)} · waiting $waiting',
      tag: 'Disputes',
      action: 'Open',
      primary: x.role == 'person',
      go: Go.dispute,
      target: hexOf(d['id']),
      when: since,
    ));
  }
  needs.sort((x, y) => x.when.compareTo(y.when));
  updates.sort((x, y) => y.when.compareTo(x.when));
  return TodayData(rejected, needs, updates);
}

String _stream(Db db, String hex) {
  final r = db.first('SELECT s.name, g.name AS grade FROM streams s LEFT JOIN grades g ON g.id = s.grade WHERE s.id = ?', [bytesOf(hex)]);
  if (r == null) return 'Class';
  final g = (r['grade'] as String?) ?? '';
  final digits = RegExp(r'\d+').firstMatch(g)?.group(0);
  return '${digits ?? g} ${r['name']}'.trim();
}
