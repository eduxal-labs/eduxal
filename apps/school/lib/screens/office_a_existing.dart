// Adding a teacher or staff member starts with the people already in the school, so nobody retypes a phone number
// for an owner or colleague. "Someone new" leads to the phone number steps. What shows is what this device holds: the
// school only sends the people this person may see.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/db.dart';
import '../data/ids.dart';
import '../ui/find_person.dart';
import '../ui/scope.dart';
import '../ui/kit.dart';
import '../ui/person_row.dart';

/// One person already in the school.
class Here {
  const Here(this.id, this.name, this.phone, this.owner, this.title, this.staff);
  final String id;
  final String name;
  final String phone;
  final bool owner;

  /// Staff job title, or empty.
  final String title;
  final bool staff;

  /// What they are now, in plain words: "Owner", "Bursar", "Owner · Bursar", or "Member".
  String get role => [if (owner) 'Owner', if (title.isNotEmpty) title].join(' · ').isEmpty ? 'Member' : [if (owner) 'Owner', if (title.isNotEmpty) title].join(' · ');

  /// The same person as the phone steps would have found, so the rest of the page needs no second path.
  Found get found => Found(phone: phone, state: FindState.found, id: id, name: name, member: 1, staff: staff);
}

/// People in the school who could be added: for a teacher, staff and owners who are not teachers yet (owners with no staff row only
/// when the viewer may add staff, because registering them adds that row);
/// otherwise active members with no staff row (owners first), leaving out parents who are only guardians.
List<Here> peopleHere(Db db, {required bool teacher, bool canAddStaff = true, String query = ''}) {
  final like = '%${query.trim()}%';
  final rows = db.select(
    'SELECT u.id, u.name, u.phone, m.owner, st.title, (st.user IS NOT NULL) AS staff FROM memberships m JOIN users u ON u.id = m.user '
    'LEFT JOIN staff st ON st.user = u.id '
    "WHERE m.status = 1 AND (st.status IS NULL OR st.status != 2) AND (u.name LIKE ? OR coalesce(st.title, '') LIKE ?) "
    '${teacher ? 'AND u.id NOT IN (SELECT user FROM teachers) AND (st.user IS NOT NULL OR (m.owner = 1 AND ${canAddStaff ? 1 : 0}))' : 'AND st.user IS NULL AND (m.owner = 1 OR u.id NOT IN (SELECT user FROM guardians))'} '
    'ORDER BY m.owner DESC, u.name LIMIT 200',
    [like, like],
  );
  return [for (final r in rows) Here(hexOf(r['id']), r['name'] as String, (r['phone'] as String?) ?? '', r['owner'] == 1, (r['title'] as String?) ?? '', r['staff'] == 1)];
}

class ExistingPeople extends StatefulWidget {
  const ExistingPeople({super.key, required this.teacher, this.canAddStaff = true, required this.onPick, required this.onNew});
  final bool teacher;
  final bool canAddStaff;
  final ValueChanged<Here> onPick;
  final VoidCallback onNew;
  @override
  State<ExistingPeople> createState() => _ExistingPeopleState();
}

class _ExistingPeopleState extends State<ExistingPeople> {
  String _q = '';

  @override
  Widget build(BuildContext context) => SchoolWatch<List<Here>>(
    tables: const {'memberships', 'users', 'staff', 'teachers', 'guardians'},
    query: (db, s) => peopleHere(db, teacher: widget.teacher, canAddStaff: widget.canAddStaff, query: _q),
    builder: (context, people) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (people.isNotEmpty || _q.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: TextField(
              decoration: const InputDecoration(hintText: 'Search people here', prefixIcon: Icon(Icons.search, size: 18)),
              onChanged: (v) => setState(() => _q = v),
            ),
          ),
        if (people.isEmpty && _q.isNotEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Text('No one here matches.', style: Ex.mutedSmall)),
        for (final p in people.take(30))
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => widget.onPick(p),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  PersonPhoto(kind: PersonKind.user, id: p.id, name: p.name, size: 38),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p.name, style: Ex.text(size: 15, weight: FontWeight.w600), overflow: TextOverflow.ellipsis),
                        Text(p.role, style: Ex.mutedSmall),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right, size: 18, color: kMuted),
                ],
              ),
            ),
          ),
        const Divider(height: 20),
        InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: widget.onNew,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                const SizedBox(width: 38, height: 38, child: Icon(LucideIcons.userPlus, size: 20, color: Ex.teal)),
                const SizedBox(width: 12),
                Expanded(child: Text('Someone new', style: Ex.text(size: 15, weight: FontWeight.w600))),
                const Icon(Icons.chevron_right, size: 18, color: kMuted),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
      ],
    ),
  );
}
