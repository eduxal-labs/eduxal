// Shared pieces for People, Roles, Students, and Terms and timetable:
// plain words for tables and places, rows still waiting for the school, a desktop table, an area
// heading with its main action, and the form page (asks before leaving with unsaved changes).

import 'dart:convert';

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/access.dart';
import '../data/catalogue.dart';
import '../data/db.dart';
import '../data/ids.dart';
import '../ui/kit.dart';
import '../ui/selection.dart';
import '../ui/scope.dart';
import '../ui/summary.dart';

String cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

/// What each table is called on screen (roles pages list resources by these words).
const _words = {
  'users': 'People\'s contacts',
  'memberships': 'Members and invites',
  'staff': 'Staff',
  'teachers': 'Teachers',
  'departments': 'Departments',
  'assignments': 'Department members',
  'roles': 'Roles',
  'permissions': 'What roles allow',
  'relations': 'Who holds roles',
  'students': 'Students',
  'identifiers': 'Official numbers',
  'guardians': 'Guardians',
  'placements': 'Class places',
  'records': 'Records from other schools',
  'transfers': 'Transfers',
  'curriculums': 'Curriculums',
  'grades': 'Grades',
  'subjects': 'Subjects',
  'topics': 'Topics',
  'lessons': 'Lesson notes',
  'formats': 'Paper formats',
  'bands': 'Grade bands',
  'terms': 'Terms',
  'streams': 'Classes',
  'allocations': 'Who teaches what',
  'schedules': 'Bell schedules',
  'periods': 'Periods',
  'timetables': 'Timetables',
  'slots': 'Timetable lessons',
  'progress': 'Syllabus progress',
  'registers': 'Registers',
  'attendance': 'Attendance',
  'assessments': 'Assessments',
  'homeworks': 'Homework',
  'coverage': 'Topic coverage',
  'exams': 'Exams',
  'papers': 'Exam papers',
  'results': 'Results',
  'answers': 'Scanned answers',
  'attempts': 'Attempts',
  'reports': 'Report cards',
  'lines': 'Report lines',
  'structures': 'Fee structures',
  'fees': 'Fee lines',
  'choices': 'Optional fees chosen',
  'invoices': 'Invoices',
  'items': 'Invoice lines',
  'waivers': 'Waivers',
  'payments': 'Payments',
  'settlements': 'Payments applied',
  'requests': 'M-Pesa requests',
  'incidents': 'Incidents',
  'conditions': 'Health conditions',
  'visits': 'Sick-bay visits',
  'notices': 'Notices',
  'targets': 'Notice audiences',
  'reads': 'Notice reads',
  'audit': 'History of changes',
};

String resourceLabel(String table) => _words[table] ?? cap(table);

/// School actions the shared icon map has no entry for, drawn with the icon of a close match
/// (the tooltip still says the real name).
const _actionLike = {
  'admit': 'register',
  'allocate': 'assign',
  'archive': 'retire',
  'bank': 'record payment',
  'cash': 'record payment',
  'charge': 'add',
  'clear': 'void',
  'comment': 'request changes',
  'contact': 'change own phone',
  'content': 'submit for review',
  'copy': 'clone',
  'critical': 'view all',
  'decide': 'review',
  'disown': 'fire',
  'drafts': 'draft',
  'email': 'reply',
  'end': 'expire',
  'excuse': 'approve',
  'feedback': 'dispute',
  'flags': 'change status',
  'generate': 'generate with AI',
  'head': 'set head',
  'history': 'list own',
  'home': 'leave school',
  'import': 'adopt curriculum',
  'in': 'accept',
  'out': 'decline',
  'license': 'verify',
  'link': 'add member',
  'load': 'reschedule',
  'log': 'make',
  'mark': 'grade',
  'move': 'reorder',
  'notify': 'open',
  'override': 'support edit',
  'own': 'hire',
  'photo': 'edit own profile',
  'pin': 'set primary',
  'place': 'set residency',
  'print': 'export',
  'receipt': 'issue',
  'promote': 'change grades',
  'publish_all': 'publish',
  'push': 'subscribe',
  'questions': 'assign',
  'ranking': 'hide or feature',
  'reason': 'edit own',
  'refresh': 'set replica',
  'remark': 'write',
  'remove': 'delete own',
  'rename': 'edit title',
  'report': 'dispute',
  'resend': 'retry',
  'reverse': 'refund',
  'revoke': 'revoke role',
  'scan': 'submit',
  'send': 'release',
  'statement': 'export own data',
  'take': 'list approved',
  'teacher': 'assign role',
  'transcript': 'download package',
  'unlink': 'remove member',
  'unpublish': 'withdraw',
  'set': 'make',
  'title': 'edit title',
  'status': 'change status',
};

/// The name ActionBadge draws an action's icon from: its label when the shared icon map knows
/// it ("assign role"), its key ("edit"), or a close match.
String actionKey(ActionDef a) {
  final l = a.label.toLowerCase();
  if (actionSymbols.containsKey(l)) return l;
  if (actionSymbols.containsKey(a.name)) return a.name;
  return _actionLike[a.name] ?? a.name;
}

/// Icons for the school's tables (the shared map covers the platform's own tables).
const _resourceIcons = <String, IconData>{
  'users': Icons.contact_phone_outlined,
  'memberships': Icons.how_to_reg_outlined,
  'staff': Icons.badge_outlined,
  'teachers': Icons.school_outlined,
  'departments': Icons.apartment_outlined,
  'assignments': Icons.group_work_outlined,
  'roles': Icons.key_outlined,
  'permissions': Icons.rule_outlined,
  'relations': Icons.vpn_key_outlined,
  'students': Icons.face_outlined,
  'identifiers': Icons.fingerprint,
  'guardians': Icons.family_restroom_outlined,
  'placements': Icons.event_seat_outlined,
  'records': Icons.folder_shared_outlined,
  'transfers': Icons.swap_horiz,
  'curriculums': Icons.account_tree_outlined,
  'grades': Icons.stairs_outlined,
  'subjects': Icons.menu_book_outlined,
  'topics': Icons.topic_outlined,
  'lessons': Icons.co_present_outlined,
  'formats': Icons.view_quilt_outlined,
  'bands': Icons.leaderboard_outlined,
  'terms': Icons.date_range_outlined,
  'streams': Icons.groups_outlined,
  'allocations': Icons.assignment_ind_outlined,
  'schedules': Icons.notifications_active_outlined,
  'periods': Icons.schedule,
  'timetables': Icons.calendar_view_week_outlined,
  'slots': Icons.view_module_outlined,
  'progress': Icons.trending_up,
  'registers': Icons.fact_check_outlined,
  'attendance': Icons.how_to_reg,
  'assessments': Icons.quiz_outlined,
  'homeworks': Icons.home_work_outlined,
  'coverage': Icons.donut_large_outlined,
  'exams': Icons.edit_document,
  'papers': Icons.article_outlined,
  'results': Icons.grading_outlined,
  'answers': Icons.document_scanner_outlined,
  'attempts': Icons.replay_outlined,
  'reports': Icons.description_outlined,
  'lines': Icons.format_list_bulleted,
  'structures': Icons.account_balance_wallet_outlined,
  'fees': Icons.price_change_outlined,
  'choices': Icons.checklist,
  'invoices': Icons.receipt_long_outlined,
  'items': Icons.list_alt,
  'waivers': Icons.volunteer_activism_outlined,
  'payments': Icons.payments_outlined,
  'settlements': Icons.call_merge,
  'requests': Icons.phone_android,
  'incidents': Icons.flag_outlined,
  'conditions': Icons.health_and_safety_outlined,
  'visits': Icons.medical_services_outlined,
  'notices': Icons.campaign_outlined,
  'targets': Icons.ads_click,
  'reads': Icons.mark_email_read_outlined,
  'audit': Icons.history,
};

IconData tableIcon(String table) => _resourceIcons[table] ?? resourceIcon(table);

/// "0712 ••• 440" from "+254712000440".
String phoneShort(String? p) {
  if (p == null || p.isEmpty) return 'no phone';
  var d = p.replaceAll(RegExp(r'[^0-9]'), '');
  if (d.startsWith('254') && d.length == 12) d = '0${d.substring(3)}';
  if (d.length < 8) return p;
  return '${d.substring(0, 4)} ••• ${d.substring(d.length - 3)}';
}

const scopeWords = {Scope.school: 'Whole school', Scope.grade: 'Grade', Scope.stream: 'Class', Scope.subject: 'Subject', Scope.student: 'Student', Scope.department: 'Department'};

/// Where a role is held, in words: "Whole school", "7 Blue", "Grade 7", "Mathematics · Grade 7".
String placeName(Db db, int scope, Object? object) {
  final o = object is String ? bytesOf(object) : object;
  String? q(String sql) => db.value(sql, [o]) as String?;
  return switch (scope) {
    Scope.school => 'Whole school',
    Scope.stream => streamName(db, hexOf(o)),
    Scope.grade => q('SELECT name FROM grades WHERE id = ?') ?? 'A grade',
    Scope.subject => q("SELECT s.name || ' · ' || coalesce(g.name, '') FROM subjects s LEFT JOIN grades g ON g.id = s.grade WHERE s.id = ?") ?? 'A subject',
    Scope.student => q('SELECT name FROM students WHERE id = ?') ?? 'A student',
    Scope.department => q('SELECT name FROM departments WHERE id = ?') ?? 'A department',
    _ => 'Somewhere',
  };
}

/// The places a role can be given at, per scope: (id hex, name).
List<(String, String)> placesFor(Db db, int scope, String schoolId) => switch (scope) {
  Scope.school => [(schoolId, 'Whole school')],
  Scope.grade => [for (final r in db.select('SELECT id, name FROM grades ORDER BY position')) (hexOf(r['id']), r['name'] as String)],
  Scope.stream => [
    for (final r in db.select('SELECT s.id FROM streams s LEFT JOIN grades g ON g.id = s.grade WHERE s.closed IS NULL ORDER BY g.position, s.name'))
      (hexOf(r['id']), streamName(db, hexOf(r['id']))),
  ],
  Scope.subject => [
    for (final r in db.select("SELECT s.id, s.name || ' · ' || coalesce(g.name, '') AS n FROM subjects s LEFT JOIN grades g ON g.id = s.grade ORDER BY g.position, s.position"))
      (hexOf(r['id']), r['n'] as String),
  ],
  Scope.student => [for (final r in db.select('SELECT id, name FROM students WHERE status = 0 ORDER BY name')) (hexOf(r['id']), r['name'] as String)],
  Scope.department => [for (final r in db.select('SELECT id, name FROM departments ORDER BY name')) (hexOf(r['id']), r['name'] as String)],
  _ => const [],
};

/// Ids (hex of the first key column) of rows in `table` changed on this device and not yet
/// confirmed by the school, so they can carry the "Waiting to sync" tag.
Set<String> waitingIds(Db db, String table) {
  final out = <String>{};
  for (final c in db.select('SELECT "values" FROM changes WHERE status IN (0, 1)')) {
    try {
      final v = jsonDecode((c['values'] as String?) ?? '{}') as Map;
      for (final u in (v['undo'] as List? ?? const [])) {
        if (u is! Map || u['t'] != table) continue;
        final pk = u['pk'] as Map;
        final first = pk.values.first;
        out.add(first is Map ? hexOf(base64.decode(first['b'] as String)) : '$first');
      }
    } catch (_) {}
  }
  return out;
}

/// Date for a time stamp, or a fallback.
String day(int? ms, [String none = 'no end date']) => ms == null || ms == 0 ? none : date(ms);

/// Minutes after midnight as 08:40.
String hm(int? m) => m == null ? '—' : '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';

/// A desktop table: column headings, then rows; each row may open something.
class ATable extends StatelessWidget {
  const ATable({super.key, required this.columns, required this.rows, this.empty = 'Nothing here yet.'});
  final List<(String, int)> columns;
  final List<ARow> rows;
  final String empty;

  @override
  Widget build(BuildContext context) {
    Widget line(List<Widget> cells, {bool head = false}) => Row(
      children: [
        for (var i = 0; i < cells.length && i < columns.length; i++) ...[if (i > 0) const SizedBox(width: 14), Expanded(flex: columns[i].$2, child: cells[i])],
      ],
    );
    return CardList([
      Container(
        color: const Color(0xFFFAF9F5),
        padding: EdgeInsets.fromLTRB(16 + (SelectableBox.room(context, photos: rows.any((r) => r.leading != null)) ? SelectableBox.slot : 0), 10, 16, 10),
        child: line([
          for (final c in columns)
            Text(
              c.$1.toUpperCase(),
              style: Ex.text(size: 11.5, weight: FontWeight.w700, color: kMuted).copyWith(letterSpacing: 0.8),
            ),
        ], head: true),
      ),
      if (rows.isEmpty)
        Padding(
          padding: const EdgeInsets.all(16),
          child: Text(empty, style: Ex.text(size: 14, color: kMuted)),
        ),
      for (final r in rows)
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 50),
          child: SelectableBox(
            id: r.id,
            onTap: r.onTap,
            leading: r.leading,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
            child: Row(
              children: [
                Expanded(child: line(r.cells)),
                if (r.trailing != null) ...[const SizedBox(width: 10), r.trailing!],
              ],
            ),
          ),
        ),
    ]);
  }
}

class ARow {
  const ARow(this.cells, {this.onTap, this.trailing, this.id, this.leading});
  final List<Widget> cells;
  final VoidCallback? onTap;
  final Widget? trailing;

  /// What a selection calls this row (null: the row cannot be selected).
  final Object? id;

  /// A person's photo before the first cell.
  final Widget? leading;
}

/// A table cell: text, optionally strong or muted.
Widget cell(String text, {bool strong = false, bool muted = false, Tint? tint}) => Text(
  text,
  maxLines: 2,
  overflow: TextOverflow.ellipsis,
  style: Ex.text(size: 14, weight: strong ? FontWeight.w600 : FontWeight.w400, color: tint?.fg ?? (muted ? kMuted : Ex.ink)),
);

/// The first cell with a name and the "Waiting to sync" tag.
Widget nameCell(String name, {bool waiting = false, String? tag}) => Wrap(
  spacing: 6,
  runSpacing: 4,
  crossAxisAlignment: WrapCrossAlignment.center,
  children: [
    Text(name, style: Ex.text(size: 14, weight: FontWeight.w600)),
    if (tag != null) Pill(tag),
    if (waiting) const Pill('Waiting to sync', tint: Tint.amber),
  ],
);

/// An Office area's heading. Desktop: the main action (and others) top right. Phone: the main
/// action goes to the page's fixed bottom button instead (see SectionPage.bottom).
class AreaHead extends StatelessWidget {
  const AreaHead(this.title, {super.key, this.subtitle, this.action, this.onAction, this.more = const [], this.quiet = false});
  final String title;
  final bool quiet;
  final String? subtitle;
  final String? action;
  final VoidCallback? onAction;
  final List<Widget> more;
  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    final hasTrailing = more.isNotEmpty || (wide && action != null);
    return Heading(
      title,
      quiet: quiet,
      subtitle: subtitle,
      trailing: !hasTrailing
          ? null
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ...more,
                if (wide && action != null) ...[const SizedBox(width: 8), FilledButton(onPressed: onAction, child: Text(action!))],
              ],
            ),
    );
  }
}

/// The phone's round + button (bottom right) for an area's add action.
Widget? areaFab(BuildContext context, String? action, VoidCallback? onAction, {Make? make}) => isWide(context) || action == null ? null : AddFab(tooltip: action, onPressed: onAction, make: make);

/// A white card holding form fields, with a title above (like a Group).
class FormCard extends StatelessWidget {
  const FormCard({super.key, this.title = '', required this.children, this.top = 18});
  final String title;
  final List<Widget> children;
  final double top;
  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(top: top),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (title.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 8), child: GroupTitle(title)),
        Container(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
          decoration: BoxDecoration(
            color: Ex.white,
            border: Border.all(color: kCardBorder),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [for (final c in children) Padding(padding: const EdgeInsets.only(top: 12), child: c)],
          ),
        ),
      ],
    ),
  );
}

/// Wraps a form page: validates on submit and asks before leaving with unsaved changes.
class FormGuard extends StatelessWidget {
  const FormGuard({super.key, required this.form, required this.dirty, required this.child});
  final GlobalKey<FormState> form;
  final bool dirty;
  final Widget child;
  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !dirty,
    onPopInvokedWithResult: (did, _) async {
      if (did) return;
      final leave = await confirm(context, title: 'Leave without saving?', body: 'What you typed here will be lost.', yes: 'Leave', no: 'Keep', danger: true);
      if (leave && context.mounted) Navigator.of(context).pop();
    },
    child: Form(key: form, child: child),
  );
}

/// Picks a role's place: a scope, then the place itself. `allowed` limits the choice to places
/// the giver holds (null: anywhere).
class PlacePicker extends StatelessWidget {
  const PlacePicker({super.key, required this.scope, required this.object, required this.onChanged, this.allowed});
  final int scope;
  final String? object;
  final void Function(int scope, String? object) onChanged;
  final List<Place>? allowed;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final scopes = allowed == null ? scopeWords.keys.toList() : {for (final p in allowed!) p.scope}.toList();
    var places = placesFor(s.db, scope, s.id);
    if (allowed != null && !allowed!.any((p) => p.scope == Scope.school)) {
      places = [
        for (final p in places)
          if (allowed!.any((a) => a.scope == scope && a.object == p.$1)) p,
      ];
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FieldInput(
          spec: FieldSpec(
            'where',
            'Where',
            type: FieldType.select,
            required: true,
            options: [for (final k in scopes) ('$k', scopeWords[k]!)],
            hint: 'Whole school, or one grade, class, subject, department or student',
          ),
          value: '$scope',
          onChanged: (v) {
            final sc = int.tryParse('$v') ?? Scope.school;
            onChanged(sc, sc == Scope.school ? s.id : null);
          },
        ),
        if (scope != Scope.school) ...[
          const SizedBox(height: 12),
          FieldInput(
            key: ValueKey('place$scope'),
            spec: FieldSpec('place', scopeWords[scope]!, type: FieldType.select, required: true, options: places),
            value: object,
            onChanged: (v) => onChanged(scope, v as String?),
          ),
        ],
      ],
    );
  }
}

/// A small round icon button with a tooltip (the + on roles and resources).
///
/// With a [make], in a Test school the owner's + is a small menu of Manual and Generate.
class PlusButton extends StatelessWidget {
  const PlusButton({super.key, required this.tooltip, required this.onPressed, this.icon = Icons.add, this.make});
  final String tooltip;
  final VoidCallback? onPressed;
  final IconData icon;
  final Make? make;

  Widget _button(VoidCallback? press) => IconButton.outlined(
    tooltip: tooltip,
    onPressed: press,
    icon: Icon(icon, size: 18),
    style: IconButton.styleFrom(
      minimumSize: const Size(36, 36),
      padding: EdgeInsets.zero,
      side: const BorderSide(color: kCardBorder),
    ),
  );

  @override
  Widget build(BuildContext context) => make == null ? _button(onPressed) : MakeAnchor(make: make, onManual: onPressed, manualTip: tooltip, builder: (c, press) => _button(press));
}

/// Opens a page from a START key. The phone shell calls dev keys with a context above the
/// School scope, so the page gets the school explicitly.
void devGo(BuildContext c, SchoolCtx s, Widget page) => go(c, School(ctx: s, child: page));

/// The desktop rail is 360 px wide: its rows use the stacked (phone) layout.
List<Widget> narrow(List<Widget> rail) => [
  for (final w in rail)
    Builder(
      builder: (c) {
        final mq = MediaQuery.of(c);
        return MediaQuery(
          data: mq.copyWith(size: Size(400, mq.size.height)),
          child: w,
        );
      },
    ),
];
