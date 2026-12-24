// A child who transferred out of a school the guardian no longer belongs to: their records as the
// new school received them (read-only, kept on this device for good).

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/past.dart';
import '../session.dart' show session;
import 'kit.dart';

/// Home's "Past" group: one row per child who left.
class PastGroup extends StatelessWidget {
  const PastGroup({super.key, required this.kids});
  final List<PastKid> kids;

  @override
  Widget build(BuildContext context) => Group(
    title: 'Past',
    children: [
      for (final k in kids)
        Item(
          icon: Icons.history,
          tint: Tint.muted,
          title: k.name.isEmpty ? 'A child who moved school' : k.name,
          meta: [if (k.schoolName.isNotEmpty) 'Left ${k.schoolName}', if (k.to.isNotEmpty) 'now at ${k.to}'].join(' · '),
          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => PastPage(kid: k))),
        ),
    ],
  );
}

class PastPage extends StatefulWidget {
  const PastPage({super.key, required this.kid});
  final PastKid kid;

  @override
  State<PastPage> createState() => _PastPageState();
}

class _PastPageState extends State<PastPage> {
  late Future<Json?> _pkg = pastPackage(session.dir, session.user, widget.kid.transfer);

  String _day(Object? ms) => ms is int && ms > 0 ? DateFormat('d MMM y').format(DateTime.fromMillisecondsSinceEpoch(ms)) : '';
  String _num(Object? v) => v is num ? (v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1)) : '';

  @override
  Widget build(BuildContext context) {
    final k = widget.kid;
    return Scaffold(
      appBar: AppBar(
        shape: const Border(),
        leadingWidth: 72,
        leading: const Padding(padding: EdgeInsets.only(left: 16), child: Center(child: BackSquare())),
        title: Text(k.name, style: Ex.heading(size: 18, weight: FontWeight.w700)),
      ),
      body: FutureBuilder<Json?>(
        future: _pkg,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
          final j = snap.data;
          final children = <Widget>[];
          if (j == null) {
            children.add(
              Note(
                session.offline
                    ? 'The records are not on this device yet. Connect to the internet and open this again.'
                    : 'The records could not be fetched. The school that ${k.name} moved to keeps them too; ask them if this keeps happening.',
                tint: Tint.amber,
              ),
            );
            children.add(Padding(padding: const EdgeInsets.only(top: 12), child: OutlinedButton(onPressed: () => setState(() => _pkg = pastPackage(session.dir, session.user, k.transfer)), child: const Text('Try again'))));
          } else {
            final st = (j['student'] as Map?)?.cast<String, dynamic>() ?? const {};
            final school = (j['school'] as Map?)?.cast<String, dynamic>() ?? const {};
            children.add(Note('Read-only: these are ${k.name}\'s records from ${school['name'] ?? k.schoolName}, as the new school received them. They stay on this device.', tint: Tint.muted, icon: Icons.lock_outline));
            children.add(Group(title: 'Child', children: [
              ValueRow(icon: Icons.person_outline, label: 'Name', value: (st['name'] as String?) ?? k.name),
              ValueRow(icon: Icons.badge_outlined, label: 'Admission number', value: '${st['number'] ?? ''}'.replaceAll(RegExp(r'^0$'), ''), empty: 'None'),
              ValueRow(icon: Icons.school_outlined, label: 'Left', value: (school['name'] as String?) ?? k.schoolName),
              if (k.to.isNotEmpty) ValueRow(icon: Icons.arrow_forward, label: 'Moved to', value: k.to),
            ]));
            final classes = [for (final c in (j['classes'] as List? ?? const [])) (c as Map).cast<String, dynamic>()];
            children.add(Group(title: 'Classes', children: [
              for (final c in classes)
                Item(icon: Icons.groups_outlined, title: [c['grade'], c['stream']].whereType<String>().join(' '), meta: [if (c['year'] != null) '${c['year']}', '${_day(c['joined'])} to ${_day(c['left'])}'].join(' · ')),
            ]));
            final reports = [for (final r in (j['reports'] as List? ?? const [])) (r as Map).cast<String, dynamic>()];
            children.add(Group(title: 'Report cards', children: [
              for (final r in reports)
                Item(
                  icon: Icons.description_outlined,
                  title: [r['term'], r['exam']].whereType<String>().join(' · ').ifEmpty('Report'),
                  meta: [
                    if (r['mean'] != null) 'Mean ${_num(r['mean'])}',
                    if (r['band'] != null) '${r['band']}',
                    if (r['rank'] != null && r['cohort'] != null) 'Position ${r['rank']} of ${r['cohort']}',
                  ].join(' · '),
                  onTap: () => _report(context, r),
                ),
            ]));
            final attempts = [for (final a in (j['attempts'] as List? ?? const [])) (a as Map).cast<String, dynamic>()]..sort((a, b) => ((b['date'] as int?) ?? 0).compareTo((a['date'] as int?) ?? 0));
            children.add(Group(title: 'Marked work', children: [
              for (final a in attempts.take(50))
                Item(icon: Icons.assignment_outlined, title: (a['title'] as String?) ?? 'Work', meta: _day(a['date']), right: a['score'] == null ? null : '${_num(a['score'])}/${_num(a['marks'])}'),
            ]));
          }
          return ListView(
            padding: EdgeInsets.fromLTRB(16, 8, 16, 32 + MediaQuery.paddingOf(context).bottom),
            children: [Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 640), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children)))],
          );
        },
      ),
    );
  }

  void _report(BuildContext context, Json r) {
    final lines = [for (final l in (r['lines'] as List? ?? const [])) (l as Map).cast<String, dynamic>()];
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(c).height * 0.85),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            children: [
              Text([r['term'], r['exam']].whereType<String>().join(' · ').ifEmpty('Report'), style: Ex.heading(size: 20, weight: FontWeight.w700)),
              if (r['stream'] != null) Text('${r['stream']}', style: Ex.text(size: 14, color: kMuted)),
              Group(title: 'Subjects', children: [
                for (final l in lines) Item(icon: Icons.menu_book_outlined, title: (l['subject'] as String?) ?? 'Subject', meta: (l['comment'] as String?) ?? '', right: [_num(l['score']), if (l['band'] != null) '${l['band']}'].join(' · ')),
              ]),
              if ((r['comment'] as String?)?.isNotEmpty ?? false) Group(title: 'Class teacher', children: [Padding(padding: const EdgeInsets.all(16), child: Text(r['comment'] as String))]),
              if ((r['remark'] as String?)?.isNotEmpty ?? false) Group(title: 'Principal', children: [Padding(padding: const EdgeInsets.all(16), child: Text(r['remark'] as String))]),
            ],
          ),
        ),
      ),
    );
  }
}

extension on String {
  String ifEmpty(String other) => isEmpty ? other : this;
}
