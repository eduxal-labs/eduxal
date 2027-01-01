// Requests to finance from a part of the school: the library, a laboratory, the kitchen, the sick bay and so on ask for what they
// need where they work. It is the same request as in Finance (purchases.dart); it only remembers where it came from.

import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../ui/kit.dart';
import '../ui/scope.dart';
import 'purchases.dart';

/// The parts of the school that ask, by key: the name, the usual kind of item (needs.kind) and the usual category.
const requestAreas = <String, ({String name, int kind, String category})>{
  'library': (name: 'Library', kind: 3, category: 'Library'),
  'labs': (name: 'Laboratories', kind: 0, category: 'Laboratory'),
  'boarding': (name: 'Boarding', kind: 0, category: 'Boarding'),
  'kitchen': (name: 'Kitchen', kind: 1, category: 'Food'),
  'stores': (name: 'Stores', kind: 0, category: 'Other'),
  'equipment': (name: 'Equipment', kind: 4, category: 'Other'),
  'health': (name: 'Health', kind: 2, category: 'Dispensary'),
  'discipline': (name: 'Discipline', kind: 0, category: 'Other'),
  'exams': (name: 'Exams', kind: 0, category: 'Other'),
  'classes': (name: 'Classes', kind: 0, category: 'Other'),
};

/// Where a request came from, in words; null when it was made in Finance.
String? requestArea(Object? key) => requestAreas[key]?.name;

bool canRequest(SchoolCtx s) => s.access.anywhere('purchases', 'create');

/// The requests of one part of the school this person may see, newest first, with the way to make one.
class AreaRequests extends StatelessWidget {
  const AreaRequests({super.key, required this.area, this.add = true});
  final String area;

  /// The page has a + of its own (the floating button), so the list and its empty state carry none.
  final bool add;

  @override
  Widget build(BuildContext context) {
    final can = canRequest(School.of(context)) && add;
    return SchoolWatch<List<Map<String, Object?>>>(
      tables: const {'purchases', 'needs', 'users'},
      query: (db, s) => db.select('SELECT p.*, u.name AS rname FROM purchases p LEFT JOIN users u ON u.id = p.requester WHERE p.area = ? ORDER BY p.created DESC LIMIT 100', [area]),
      builder: (context, rows) {
        if (rows.isEmpty) {
          return EmptyPage(
            icon: Icons.assignment_outlined,
            title: 'No requests yet',
            body: 'Ask finance for what ${requestAreas[area]!.name} needs. You see who approved it, who paid it out and when it arrived.${canRequest(School.of(context)) && !add ? ' Tap + to make a request.' : ''}',
            addIcon: can ? Icons.add : null,
            addLabel: can ? 'New request' : null,
            onAdd: can ? () => newPurchase(context, area: area) : null,
          );
        }
        return requestsList(
          context,
          id: 'requests-$area',
          rows: rows,
          title: 'Requests to finance',
          trailing: can ? IconButton.outlined(tooltip: 'New request', onPressed: () => newPurchase(context, area: area), icon: const Icon(Icons.add, size: 18)) : null,
        );
      },
    );
  }
}

class AreaRequestsPage extends StatelessWidget {
  const AreaRequestsPage({super.key, required this.area});
  final String area;
  @override
  Widget build(BuildContext context) => DrillPage(title: 'Requests', subtitle: requestAreas[area]!.name, children: [AreaRequests(area: area)]);
}

/// The row a section shows to reach its requests; nothing for who may not ask.
class RequestsRow extends StatelessWidget {
  const RequestsRow({super.key, required this.area});
  final String area;
  @override
  Widget build(BuildContext context) {
    if (!canRequest(School.of(context))) return const SizedBox.shrink();
    return SchoolWatch<int>(
      tables: const {'purchases'},
      query: (db, s) => db.count('SELECT count(*) FROM purchases WHERE area = ? AND status NOT IN (3, 7)', [area]),
      builder: (context, going) => Group(
        title: 'Finance',
        children: [
          Item(
            icon: Icons.assignment_outlined,
            title: 'Requests',
            meta: going == 0 ? 'Ask finance for what you need' : '$going going',
            chevron: true,
            onTap: () => go(context, AreaRequestsPage(area: area)),
          ),
        ],
      ),
    );
  }
}
