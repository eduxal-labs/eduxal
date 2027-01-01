// Settings > Academics > Promotion. Off at first. When on: each year or each term; when (so many days after it ends, or on a date); what decides (the average of the period, its last
// exam, or the exams of one type); the pass mark or the lowest passing grade, which a grade may change for itself; how many of a student's subjects must have a mark; and how it
// happens: prepared for a person to confirm (the first choice), or by itself. Below, the promotions made so far and the periods that can be prepared by hand.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../../data/ids.dart';
import '../../proto/actions.pb.dart';
import '../../ui/kit.dart';
import '../../ui/scope.dart';
import 'calendar_page.dart' show monthNames;
import 'fields.dart';
import 'promotion_data.dart';
import 'promotion_run_page.dart';
import 'years_data.dart';

/// What the settings say in a line, for the row in Settings.
String promotionWords(PromotionSettings p) {
  if (!p.enabled) return 'Off';
  final when = p.timing == 0 ? (p.after == 0 ? 'when it ends' : '${plural(p.after, 'day')} after it ends') : 'on ${p.day} ${monthNames[p.month - 1]}';
  return '${p.each == 0 ? 'Each year' : 'Each term'}, $when · ${p.auto ? 'by itself' : 'you confirm'}';
}

class PromotionPage extends StatefulWidget {
  const PromotionPage({super.key});
  @override
  State<PromotionPage> createState() => _PromotionPageState();
}

class _PromotionPageState extends State<PromotionPage> {
  late PromotionSettings _saved;
  late PromotionSettings _p;
  bool _ready = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    _ready = true;
    _saved = _p = readPromotion(School.of(context).db);
  }

  void _set(PromotionSettings p) => setState(() => _p = p);

  String? get _problem {
    if (!_p.enabled) return null;
    if (_p.rule == 1 && _p.points == null) return 'Choose the lowest grade that passes.';
    if (_p.basis == 2 && _p.etype == null) return 'Choose the exam type that decides.';
    return null;
  }

  Future<void> _save() async {
    final s = School.of(context);
    final p = _p;
    s.sync.act(
      'settings',
      'promotion',
      SettingsPromotion(
        enabled: p.enabled,
        each: Int64(p.each),
        timing: Int64(p.timing),
        after: Int64(p.after),
        month: Int64(p.month),
        day: Int64(p.day),
        basis: Int64(p.basis),
        etype: p.basis == 2 ? Int64(p.etype!) : null,
        rule: Int64(p.rule),
        pass: Int64(p.pass),
        points: p.rule == 1 ? Int64(p.points!) : null,
        enough: Int64(p.enough),
        auto: p.auto,
      ),
      what: p.enabled ? 'Switch promotion on' : 'Switch promotion off',
      local: (l) {
        final now = DateTime.now().millisecondsSinceEpoch;
        final wasOn = _saved.enabled;
        l.put('promotion', {
          'id': bytesOf(s.id),
          'enabled': p.enabled ? 1 : 0,
          'since': p.enabled ? (wasOn ? _saved.since : now) : _saved.since,
          'each': p.each,
          'timing': p.timing,
          'after': p.after,
          'month': p.month,
          'day': p.day,
          'basis': p.basis,
          'etype': p.basis == 2 ? p.etype : null,
          'rule': p.rule,
          'pass': p.pass,
          'points': p.rule == 1 ? p.points : null,
          'enough': p.enough,
          'auto': p.auto ? 1 : 0,
          'updated': now,
        });
      },
    );
    done(p.enabled ? 'Promotion is on.' : 'Promotion is off.', offline: !s.sync.online);
    setState(() => _saved = _p);
  }

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final p = _p;
    final grades = passGrades(s.db);
    final problem = _problem;
    return SchoolWatch<({List<YearRow> years, List<Run> runs, Map<String, GradeRule> rules, List<Map<String, Object?>> grades})>(
      tables: const {'years', 'terms', 'promotions', 'promotion_items', 'promotion_rules', 'grades'},
      query: (db, _) {
        final years = readYears(db);
        return (years: years, runs: readRuns(db, years), rules: readRules(db), grades: db.select('SELECT id, name FROM grades ORDER BY position'));
      },
      builder: (context, d) {
        final now = DateTime.now().millisecondsSinceEpoch;
        final waiting = waitingPeriods(d.years, d.runs, _saved.each, now);
        return DrillPage(
          title: 'Promotion',
          subtitle: 'Students go up to the next grade',
          action: 'Save',
          onAction: _p != _saved && problem == null ? _save : null,
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      decoration: BoxDecoration(color: Ex.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: kCardBorder)),
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: ExSwitchTile(
                        title: Text('Promote students', style: Ex.text(size: 15, weight: FontWeight.w600)),
                        subtitle: Text(p.enabled ? 'On. Students who pass go to the next grade; the others stay.' : 'Off. Students stay in their class until someone moves them.', style: Ex.text(size: 13, color: kMuted)),
                        value: p.enabled,
                        onChanged: (v) => _set(p.copy(enabled: v)),
                      ),
                    ),
                    if (p.enabled) ...[
                      const SizedBox(height: 22),
                      const GroupTitle('How often'),
                      const SizedBox(height: 10),
                      Segments<int>(items: const [(0, 'Each year'), (1, 'Each term')], value: p.each, height: 44, onChanged: (v) => _set(p.copy(each: v))),
                      const SizedBox(height: 22),
                      const GroupTitle('When'),
                      const SizedBox(height: 10),
                      Segments<int>(items: const [(0, 'After it ends'), (1, 'On a date')], value: p.timing, height: 44, onChanged: (v) => _set(p.copy(timing: v))),
                      const SizedBox(height: 12),
                      if (p.timing == 0)
                        NumberBox(label: 'Days after the ${p.each == 0 ? 'year' : 'term'} ends', value: p.after, width: 220, max: 365, onChanged: (v) => _set(p.copy(after: v ?? 0)))
                      else
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                              width: 104,
                              child: ExSelect<int>(label: 'Day', choices: [for (var i = 1; i <= 31; i++) ExChoice(i, '$i')], value: p.day, onChanged: (v) => v == null ? null : _set(p.copy(day: v))),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: ExSelect<int>(label: 'Month', choices: [for (var m = 1; m <= 12; m++) ExChoice(m, monthNames[m - 1])], value: p.month, onChanged: (v) => v == null ? null : _set(p.copy(month: v))),
                            ),
                          ],
                        ),
                      Hint(p.timing == 0 ? 'Students are looked at ${p.after == 0 ? 'as soon as' : '${plural(p.after, 'day')} after'} the ${p.each == 0 ? 'year' : 'term'} ends.' : 'The first time that day comes after the ${p.each == 0 ? 'year' : 'term'} ends.'),
                      const SizedBox(height: 22),
                      const GroupTitle('What decides'),
                      const SizedBox(height: 10),
                      ExSelect<int>(
                        label: 'Marks looked at',
                        choices: [for (final e in basisWords.entries) ExChoice(e.key, e.value == 'The average of the year' && p.each == 1 ? 'The average of the term' : e.value)],
                        value: p.basis,
                        onChanged: (v) => v == null ? null : _set(p.copy(basis: v)),
                      ),
                      if (p.basis == 2) ...[
                        const SizedBox(height: 12),
                        ExSelect<int>(label: 'Exam type', choices: [for (final e in examTypeWords.entries) ExChoice(e.key, e.value)], value: p.etype, hint: 'Choose', onChanged: (v) => v == null ? null : _set(p.copy(etype: v))),
                      ],
                      const SizedBox(height: 22),
                      const GroupTitle('To pass'),
                      const SizedBox(height: 10),
                      Segments<int>(items: const [(0, 'Pass mark'), (1, 'Pass grade')], value: p.rule, height: 44, onChanged: (v) => _set(p.copy(rule: v))),
                      const SizedBox(height: 12),
                      if (p.rule == 0)
                        NumberBox(label: 'Pass mark', value: p.pass ~/ 100, width: 180, suffix: '%', max: 100, onChanged: (v) => _set(p.copy(pass: (v ?? 0) * 100)))
                      else
                        ExSelect<int>(
                          label: 'The lowest grade that passes',
                          choices: [for (final (l, pts) in grades) ExChoice(pts, '$l · $pts points')],
                          value: p.points,
                          hint: grades.isEmpty ? 'The curriculum has no grading yet' : 'Choose',
                          onChanged: (v) => v == null ? null : _set(p.copy(points: v)),
                        ),
                      Hint(p.rule == 0 ? 'A student whose mark is ${p.pass ~/ 100}% or more goes up.' : 'A student whose overall grade is the one chosen, or better, goes up.'),
                      const SizedBox(height: 16),
                      NumberBox(label: 'Subjects that need a mark', value: p.enough, width: 220, suffix: '%', max: 100, onChanged: (v) => _set(p.copy(enough: v == null || v < 1 ? 1 : v))),
                      const Hint('A student with marks in fewer subjects than this is never moved or kept back by the school: a person decides.'),
                      const SizedBox(height: 22),
                      const GroupTitle('How it happens'),
                      const SizedBox(height: 10),
                      Segments<int>(items: const [(0, 'A person confirms'), (1, 'By itself')], value: p.auto ? 1 : 0, height: 44, onChanged: (v) => _set(p.copy(auto: v == 1))),
                      Hint(p.auto ? 'The school moves the students as soon as it is time. You can still undo it while nothing has been built on it.' : 'The school prepares it and waits. You see who goes where, change anyone, then confirm.'),
                      if (d.grades.isNotEmpty) ...[
                        const SizedBox(height: 22),
                        Group(
                          title: 'By grade',
                          top: 0,
                          children: [
                            for (final g in d.grades)
                              Item(
                                icon: Icons.school_outlined,
                                title: (g['name'] as String?) ?? '',
                                meta: _ruleWords(d.rules[hexOf(g['id'])], p),
                                chevron: true,
                                onTap: () => _gradeRule(context, hexOf(g['id']), (g['name'] as String?) ?? '', d.rules[hexOf(g['id'])], grades),
                              ),
                          ],
                        ),
                      ],
                    ],
                    if (problem != null) Hint(problem, bad: true),
                    if (d.runs.isNotEmpty || (_saved.enabled && waiting.isNotEmpty) || waiting.isNotEmpty)
                      Group(
                        title: 'Promotions',
                        count: d.runs.length,
                        children: [
                          for (final r in d.runs) _RunRow(run: r),
                          if (waiting.isNotEmpty && s.access.anywhere('placements', 'prepare'))
                            Item(
                              icon: Icons.checklist,
                              tint: Tint.amber,
                              title: 'Prepare a promotion',
                              meta: 'For ${waiting.first.name}${waiting.length > 1 ? ' or an earlier ${_saved.each == 0 ? 'year' : 'term'}' : ''}',
                              chevron: true,
                              onTap: () => _prepare(context, waiting),
                            ),
                        ],
                      ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  String _ruleWords(GradeRule? r, PromotionSettings p) {
    if (r == null) return 'As the school does';
    if (r.skip) return 'Left alone: promoted by hand';
    final rule = r.rule ?? p.rule;
    if (rule == 0) return 'Pass mark ${(r.pass ?? p.pass) ~/ 100}%';
    return 'Pass grade: at least ${r.points ?? p.points ?? 0} points';
  }

  Future<void> _gradeRule(BuildContext context, String grade, String name, GradeRule? now, List<(String, int)> grades) async {
    final s = School.of(context);
    var mode = now == null ? 0 : (now.skip ? 3 : (now.rule ?? _p.rule) == 0 ? (now.pass != null || now.rule == 0 ? 1 : 0) : 2);
    var pass = (now?.pass ?? _p.pass) ~/ 100;
    int? points = now?.points ?? _p.points;
    await openSheet<bool>(
      context,
      title: name,
      action: 'Save',
      builder: (c) => StatefulBuilder(
        builder: (c, set) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Segments<int>(items: const [(0, 'As the school'), (1, 'Pass mark'), (2, 'Pass grade'), (3, 'Left alone')], value: mode, height: 44, onChanged: (v) => set(() => mode = v)),
            const SizedBox(height: 14),
            if (mode == 1) NumberBox(label: 'Pass mark', value: pass, suffix: '%', max: 100, onChanged: (v) => pass = v ?? 0),
            if (mode == 2)
              ExSelect<int>(label: 'The lowest grade that passes', choices: [for (final (l, pts) in grades) ExChoice(pts, '$l · $pts points')], value: points, hint: 'Choose', onChanged: (v) => set(() => points = v)),
            if (mode == 0) const Hint('This grade follows what the school does for all grades.'),
            if (mode == 3) const Hint('Nobody of this grade is looked at: the school moves none of them. Use it for a grade you promote by hand.'),
          ],
        ),
      ),
      onAction: (c) async {
        if (mode == 2 && points == null) return null;
        s.sync.act(
          'settings',
          'promotion_grade',
          mode == 0
              ? SettingsPromotionGrade(grade: bytesOf(grade), clear_6: true)
              : SettingsPromotionGrade(grade: bytesOf(grade), rule: mode == 2 ? Int64(1) : (mode == 1 ? Int64(0) : null), pass: mode == 1 ? Int64(pass * 100) : null, points: mode == 2 ? Int64(points!) : null, skip: mode == 3),
          what: 'Promotion of $name',
          local: (l) {
            if (mode == 0) return l.remove('promotion_rules', {'grade': bytesOf(grade)});
            l.put('promotion_rules', {
              'grade': bytesOf(grade),
              'rule': mode == 2 ? 1 : (mode == 1 ? 0 : null),
              'pass': mode == 1 ? pass * 100 : null,
              'points': mode == 2 ? points : null,
              'skip': mode == 3 ? 1 : 0,
              'updated': DateTime.now().millisecondsSinceEpoch,
            });
          },
        );
        return true;
      },
    );
  }

  Future<void> _prepare(BuildContext context, List<Waiting> waiting) async {
    final s = School.of(context);
    final pick = waiting.length == 1 ? waiting.first : await pickOne<int>(context, title: 'Prepare a promotion for', options: [for (final (i, w) in waiting.indexed) (i, w.name, null)]).then((i) => i == null ? null : waiting[i]);
    if (pick == null || !context.mounted) return;
    s.sync.act('placements', 'prepare', PlacementsPrepare(kind: Int64(pick.kind), period: bytesOf(pick.id)), what: 'Prepare the promotion of ${pick.name}');
    done('Preparing the promotion of ${pick.name}. It shows here when the school has made it.', offline: !s.sync.online);
  }
}

class _RunRow extends StatelessWidget {
  const _RunRow({required this.run});
  final Run run;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final c = runCounts(s.db, run.id);
    final (words, tint) = switch (run.state) {
      sPrepared => ('Waiting for you to confirm', Tint.amber),
      sRunning => ('Moving students', Tint.teal),
      sDone => ('Done ${date(run.ran)}', Tint.teal),
      sUndone => ('Undone ${date(run.undone)}', Tint.muted),
      _ => ('Set aside', Tint.muted),
    };
    final waitingFor = c[kUndecided] ?? 0;
    return Item(
      icon: Icons.trending_up,
      tint: tint,
      title: 'Promotion of ${run.name}',
      tag: run.state == sPrepared ? 'To confirm' : null,
      tagTint: Tint.amber,
      meta: '$words${waitingFor > 0 && run.state != sUndone && run.state != sAside ? ' · $waitingFor to decide' : ''}',
      chevron: true,
      onTap: () => go(context, PromotionRunPage(run: run.id)),
    );
  }
}
