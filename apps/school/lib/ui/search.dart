// Search: runs on the device (works offline), finds only what this user's data holds (students,
// staff, streams, notices) plus actions they can take. Desktop opens it with Ctrl K.

import '../screens/places.dart' show innerPages;
import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/ids.dart';
import '../data/people.dart';
import '../screens/children.dart' as children;
import '../screens/classes.dart' as classes;
import '../screens/office.dart' as office;
import '../screens/school_tab.dart' as school;
import '../data/access.dart' show Scope;
import '../screens/classes_data.dart' show streamName;
import '../screens/office_a_grant.dart' show GrantPage;
import '../screens/office_a_people.dart' show InvitePage;
import '../screens/office_a_students.dart' show AdmitPage;
import '../screens/office_a_terms.dart' show createAcademicYear;
import '../screens/office_b_fees.dart' show openRecord;
import '../screens/office_b_notices.dart' show WriteNoticePage;
import '../screens/classes_data.dart' as cls;
import '../screens/office_discipline.dart' show IncidentPage;
import '../screens/office_health.dart' show VisitPage;
import 'kit.dart';
import 'shell.dart' show destsFor;
import 'scope.dart';

class Hit {
  Hit(this.icon, this.title, this.meta, this.open);
  final IconData icon;
  final String title;
  final String meta;
  final void Function(BuildContext) open;
}

List<Hit> search(SchoolCtx s, String q) {
  final like = '%${q.trim()}%';
  if (q.trim().length < 2) return const [];
  final db = s.db;
  final out = <Hit>[];
  for (final r in db.select('SELECT id, name, number FROM students WHERE name LIKE ? OR number LIKE ? OR id IN (SELECT student FROM identifiers WHERE value LIKE ?) ORDER BY name LIMIT 20', [like, like, like])) {
    final id = hexOf(r['id']);
    final mine = s.access.children.contains(id);
    out.add(Hit(Icons.person_outline, r['name'] as String, mine ? 'Your child' : 'Student · admission ${r['number'] ?? ''}', (c) => mine ? children.openChild(c, id) : office.openStudent(c, id)));
  }
  for (final r in db.select("SELECT u.id, u.name, coalesce(st.title, 'Owner') AS title FROM users u LEFT JOIN staff st ON st.user = u.id WHERE (st.user IS NOT NULL OR u.id IN ($ownersWithoutStaff)) AND u.name LIKE ? ORDER BY u.name LIMIT 10", [like])) {
    out.add(Hit(Icons.badge_outlined, r['name'] as String, (r['title'] as String?) ?? 'Staff', (c) => office.openPerson(c, hexOf(r['id']))));
  }
  for (final r in db.select("SELECT s.id, s.name, g.name AS grade FROM streams s LEFT JOIN grades g ON g.id = s.grade WHERE (coalesce(g.name, '') || ' ' || s.name) LIKE ? LIMIT 10", [like])) {
    out.add(Hit(Icons.menu_book_outlined, '${r['grade'] ?? ''} ${r['name']}'.trim(), 'Class', (c) => classes.openStream(c, hexOf(r['id']))));
  }
  for (final r in db.select('SELECT id, title FROM notices WHERE published IS NOT NULL AND (title LIKE ? OR body LIKE ?) ORDER BY published DESC LIMIT 10', [like, like])) {
    out.add(Hit(Icons.campaign_outlined, r['title'] as String? ?? 'Notice', 'Notice', (c) => school.openNotice(c, hexOf(r['id']))));
  }
  // Assessments and homework, by the school's one rule: whatever this person may see opens.
  for (final r in db.select('SELECT id FROM assessments WHERE title LIKE ? UNION ALL SELECT id FROM homeworks WHERE title LIKE ? LIMIT 10', [like, like])) {
    final w = cls.workById(db, s.access, hexOf(r['id']));
    if (w != null) out.add(Hit(w.homework ? Icons.assignment_outlined : Icons.description_outlined, w.title, '${w.homework ? 'Homework' : 'Assessment'} · ${w.streamName} · ${cls.shortSubject(w.subjectName)}${w.draft ? ' · Draft' : ''}', (c) => classes.openWork(c, w.id)));
  }
  final ql = q.toLowerCase();
  final a = s.access;
  // Actions: what this person may do, found by their words or the plain words people use for them
  // (e.g. "attendance" finds Take register). Each opens the same screen its button does.
  final acts = <(String, String, IconData, void Function(BuildContext))>[
    if (a.hasChildren) ('Pay fees', 'mpesa money', Icons.account_balance_wallet_outlined, (c) => children.openPay(c)),
    for (final st in a.classStreams.keys)
      if (a.can('registers', 'take', [(scope: Scope.stream, object: st)])) ('Take register · ${streamName(db, st)}', 'attendance roll call absent late', Icons.fact_check_outlined, (c) => classes.openRegister(c, st)),
    if (a.anywhere('assessments', 'create') || a.anywhere('homeworks', 'set')) ('Set new work', 'assessment homework test quiz assignment', Icons.add, (c) => classes.openNewWork(c)),
    if (a.anywhere('students', 'admit')) ('Admit a student', 'new student enrol enroll admission', Icons.person_add_alt, (c) => go(c, const AdmitPage())),
    if (a.anywhere('memberships', 'invite')) ('Invite someone', 'add staff teacher invite member', Icons.person_add_alt, (c) => go(c, const InvitePage())),
    if (a.anywhere('payments', 'cash') || a.anywhere('payments', 'bank')) ('Record a payment', 'cash bank cheque fees receipt', Icons.payments_outlined, (c) => openRecord(c)),
    if (a.anywhere('visits', 'log')) ('Log a sick-bay visit', 'health nurse sick', Icons.medical_services_outlined, (c) => go(c, const VisitPage())),
    if (a.anywhere('incidents', 'report')) ('Report an incident', 'discipline behaviour behavior', Icons.flag_outlined, (c) => go(c, const IncidentPage())),
    if (a.anywhere('notices', 'draft')) ('Write a notice', 'announcement message parents', Icons.campaign_outlined, (c) => go(c, const WriteNoticePage())),
    if (a.anywhere('terms', 'year')) ('Create an academic year', 'new year term terms dates calendar', Icons.event_outlined, (c) => createAcademicYear(c)),
    if (a.anywhere('relations', 'assign')) ('Give a role', 'access permission cover role', Icons.key_outlined, (c) => go(c, const GrantPage())),
    for (final d in destsFor(a)) ('Open ${d.label}', d.group, d.icon, (c) => s.openSection(d.key)),
    for (final p in innerPages(a)) ('Open ${p.title}', p.words, p.icon, (c) => s.openSection(p.key)),
  ];
  for (final x in acts) {
    if (x.$1.toLowerCase().contains(ql) || x.$2.contains(ql)) out.add(Hit(x.$3, x.$1, 'Action', x.$4));
  }
  return out;
}

Future<void> openSearch(BuildContext context, SchoolCtx s) {
  final wide = isWide(context);
  Widget body(BuildContext c) => _SearchBody(ctx: s, outer: context);
  if (wide) {
    return showExDialog<void>(
      context: context,
      builder: (c) => Align(
        alignment: const Alignment(0, -0.6),
        child: Container(
          width: 620,
          height: 520,
          clipBehavior: Clip.antiAlias,
          decoration: panelDecoration(radius: Rad.dialog),
          child: body(c),
        ),
      ),
    );
  }
  return Navigator.of(context, rootNavigator: true).push(MaterialPageRoute(builder: (c) => Scaffold(body: SafeArea(child: body(c)))));
}

class _SearchBody extends StatefulWidget {
  const _SearchBody({required this.ctx, required this.outer});
  final SchoolCtx ctx;
  final BuildContext outer;
  @override
  State<_SearchBody> createState() => _SearchBodyState();
}

class _SearchBodyState extends State<_SearchBody> {
  String _q = '';
  @override
  Widget build(BuildContext context) {
    final hits = search(widget.ctx, _q);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
          child: ExTextField(
            autofocus: true,
            decoration: InputDecoration(
              hintText: 'Search students, staff, classes, notices…',
              prefixIcon: IconButton(icon: const Icon(Icons.chevron_left), tooltip: 'Close', onPressed: () => Navigator.of(context).pop()),
            ),
            onChanged: (v) => setState(() => _q = v),
          ),
        ),
        Expanded(
          child: _q.trim().length < 2
              ? Padding(padding: const EdgeInsets.all(20), child: Text('Search works without internet and finds only what you can see.', style: Ex.text(size: 14, color: kMuted)))
              : hits.isEmpty
              ? Padding(padding: const EdgeInsets.all(20), child: Text('Nothing found for "$_q".', style: Ex.text(size: 14, color: kMuted)))
              : ListView(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  children: [
                    CardList([
                      for (final h in hits)
                        Item(
                          icon: h.icon,
                          title: h.title,
                          meta: h.meta,
                          onTap: () {
                            Navigator.of(context).pop();
                            h.open(widget.outer);
                          },
                        ),
                    ]),
                  ],
                ),
        ),
      ],
    );
  }
}
