// People > Students or Staff: the directory, for those allowed to list them. Searches on the
// device. Students are grouped by class; staff show their job title.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/ids.dart';
import '../data/people.dart';
import '../ui/kit.dart';
import '../ui/person_row.dart';
import '../ui/scope.dart';
import 'office.dart' show openStudent, openPerson;
import '../ui/lists.dart';
import 'office_b_common.dart';

class DirectoryPage extends StatefulWidget {
  const DirectoryPage({super.key, required this.staff, this.inside = false});
  final bool staff;

  /// A tab of People: the list on its own, with no back button or title bar.
  final bool inside;
  @override
  State<DirectoryPage> createState() => _DirectoryPageState();
}

String _classOf(SchoolCtx s, Map<String, Object?> r) {
  final c = streamLabel(s.db, r['stream']);
  return c.isEmpty ? 'No class' : c;
}

class _DirectoryPageState extends State<DirectoryPage> {
  String q = '';

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final like = '%${q.trim()}%';
    return SchoolWatch<List<Map<String, Object?>>>(
      tables: widget.staff ? const {'staff', 'users', 'teachers', 'memberships'} : const {'students', 'placements', 'streams'},
      query: (db, s) => widget.staff
          ? db.select(
              '''SELECT u.id, u.name, u.phone, coalesce(st.title, 'Owner') AS title, coalesce(st.status, 0) AS status, EXISTS (SELECT 1 FROM teachers t WHERE t.user = u.id) AS teaches
                 FROM users u LEFT JOIN staff st ON st.user = u.id
                 WHERE ((st.user IS NOT NULL AND st.status != 2) OR u.id IN ($ownersWithoutStaff)) AND (u.name LIKE ? OR coalesce(st.title, 'Owner') LIKE ?) ORDER BY u.name''',
              [like, like],
            )
          : db.select(
              '''SELECT st.id, st.name, st.number, pl.stream FROM students st
                 LEFT JOIN placements pl ON pl.student = st.id AND pl."left" IS NULL
                 LEFT JOIN streams sr ON sr.id = pl.stream LEFT JOIN grades g ON g.id = sr.grade
                 WHERE st.status = 0 AND (st.name LIKE ? OR CAST(st.number AS TEXT) LIKE ?)
                 GROUP BY st.id ORDER BY g.position, sr.name, st.name''',
              [like, like],
            ),
      builder: (context, rows) {
        final search = TextField(
          decoration: box(hint: widget.staff ? 'Name or job title' : 'Name or admission number').copyWith(prefixIcon: const Icon(Icons.search)),
          onChanged: (v) => setState(() => q = v),
        );
        final canView = s.access.anywhere(widget.staff ? 'staff' : 'students', 'view');
        final contact = s.access.anywhere('users', 'contact');
        final subtitle = widget.staff ? 'Everyone the school employs' : '${plural(rows.length, 'student')}${q.isEmpty ? '' : ' found'}';
        final title = widget.staff ? 'Staff' : 'Students';
        final body = <Widget>[
          const SizedBox(height: 14),
          ManagedList<Map<String, Object?>>(
            id: widget.staff ? 'directory-staff' : 'directory-students',
            what: widget.staff ? 'staff' : 'students',
            search: Align(
              alignment: Alignment.centerLeft,
              child: SizedBox(width: isWide(context) ? 420 : double.infinity, child: search),
            ),
            specs: widget.staff
                ? [
                    FilterSpec('title', 'Job title', [for (final t in {for (final r in rows) '${r['title']}'}.where((t) => t.isNotEmpty).toList()..sort()) (t, t)]),
                    const FilterSpec('who', 'Who', [('teacher', 'Teachers'), ('leave', 'On leave')]),
                  ]
                : [
                    FilterSpec('class', 'Class', [for (final c in {for (final r in rows) _classOf(s, r)}.toList()..sort()) (c, c)]),
                  ],
            rowsFor: (f) => [
              for (final r in rows)
                if (widget.staff
                    ? ((f['title'] == null || '${r['title']}' == f['title']) && (f['who'] == null || (f['who'] == 'teacher' ? r['teaches'] == 1 : r['status'] == 1)))
                    : (f['class'] == null || _classOf(s, r) == f['class']))
                  r,
            ],
            keyOf: (r) => hexOf(r['id']),
            empty: const Padding(
              padding: EdgeInsets.only(top: 22),
              child: Note('Nobody matches.', tint: Tint.muted),
            ),
            builder: (context, shown, sel) {
              final groups = <String, List<Map<String, Object?>>>{};
              if (widget.staff) {
                groups['${shown.length} staff'] = shown;
              } else {
                for (final r in shown) {
                  groups.putIfAbsent(_classOf(s, r), () => []).add(r);
                }
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final g in groups.entries)
                    Group(
                      title: widget.staff ? g.key : '${g.key} · ${g.value.length}',
                      children: [
                        for (final r in g.value)
                          Item(
                            icon: Icons.person_outline,
                            leading: PersonPhoto(kind: widget.staff ? PersonKind.user : PersonKind.student, id: hexOf(r['id']), name: (r['name'] as String?) ?? '', size: 36),
                            title: (r['name'] as String?) ?? '',
                            tag: !widget.staff && s.access.children.contains(hexOf(r['id'])) ? 'Your child' : null,
                            tagTint: Tint.teal,
                            meta: widget.staff
                                ? [
                                    (r['title'] as String?)?.isNotEmpty == true ? r['title'] : (r['teaches'] == 1 ? 'Teacher' : 'Staff'),
                                    if (r['status'] == 1) 'on leave',
                                    if (contact && (r['phone'] as String?)?.isNotEmpty == true) r['phone'],
                                  ].join(' · ')
                                : 'Adm ${r['number']}',
                            onTap: canView ? () => widget.staff ? openPerson(context, hexOf(r['id'])) : openStudent(context, hexOf(r['id'])) : null,
                          ),
                      ],
                    ),
                ],
              );
            },
          ),
        ];
        return widget.inside ? SectionPage(children: body) : DrillPage(title: title, subtitle: subtitle, children: body);
      },
    );
  }
}
