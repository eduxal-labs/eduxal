// Requests in Finance: every department's requests to buy, in one place. First the departments that have requests still going (not finished), the ones
// with most waiting for approval first, each with how many are waiting and how many are approved, and what they come to. Opening one shows that
// department's requests by step; each opens the same request page as ever, to approve, pay out and receive. Finished ones are under a filter.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/ids.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'area_requests.dart' show requestArea;
import 'finance_data.dart';
import 'office_b_common.dart';
import 'purchases.dart';

/// Finished: closed, or turned down. Everything else is still going.
const _doneStates = '(3, 7)';

/// One department's requests that are still going, as the school's rows say (a department of null is the requests with no department).
class DepartmentRequests {
  const DepartmentRequests({required this.id, required this.name, required this.pending, required this.pendingAmount, required this.approved, required this.approvedAmount, required this.active});
  final List<int>? id;
  final String name;
  final int pending;
  final int pendingAmount;
  final int approved;
  final int approvedAmount;
  final int active;
}

List<DepartmentRequests> departmentRequests(dynamic db) {
  final rows = db.select('''SELECT p.department AS dep, d.name AS dname, count(*) AS active,
        sum(CASE WHEN p.status = 1 THEN 1 ELSE 0 END) AS pending, sum(CASE WHEN p.status = 1 THEN p.total ELSE 0 END) AS pending_amount,
        sum(CASE WHEN p.status = 2 THEN 1 ELSE 0 END) AS approved, sum(CASE WHEN p.status = 2 THEN p.total ELSE 0 END) AS approved_amount
      FROM purchases p LEFT JOIN departments d ON d.id = p.department WHERE p.status NOT IN $_doneStates GROUP BY p.department''') as List<Map<String, Object?>>;
  final out = [
    for (final r in rows)
      DepartmentRequests(
        id: r['dep'] as List<int>?,
        name: r['dep'] == null ? 'No department' : ((r['dname'] as String?) ?? 'A department that was removed'),
        pending: r['pending'] as int,
        pendingAmount: r['pending_amount'] as int,
        approved: r['approved'] as int,
        approvedAmount: r['approved_amount'] as int,
        active: r['active'] as int,
      ),
  ];
  // Most waiting for approval first, then the most still going, then by name; the requests with no department come last.
  out.sort((a, b) {
    if ((a.id == null) != (b.id == null)) return a.id == null ? 1 : -1;
    final p = b.pending.compareTo(a.pending);
    if (p != 0) return p;
    final n = b.active.compareTo(a.active);
    return n != 0 ? n : a.name.compareTo(b.name);
  });
  return out;
}

class RequestsTab extends StatelessWidget {
  const RequestsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<({List<DepartmentRequests> deps, int finished})>(
      tables: const {'purchases', 'departments'},
      query: (db, s) => (deps: departmentRequests(db), finished: (db.value('SELECT count(*) FROM purchases WHERE status IN $_doneStates') as int?) ?? 0),
      builder: (context, d) {
        if (d.deps.isEmpty && d.finished == 0) {
          final can = s.access.anywhere('purchases', 'create');
          return EmptyPage(
            icon: Icons.assignment_outlined,
            title: 'No requests yet',
            body: 'Departments ask for what the school should buy. You see each department that is waiting, then approve, pay out and receive each request.',
            addIcon: can ? Icons.add : null,
            addLabel: can ? 'New request' : null,
            onAdd: can ? () => newPurchase(context) : null,
            make: const Make('purchases'),
          );
        }
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (d.deps.isEmpty) const Padding(padding: EdgeInsets.only(top: 18), child: Note('No department has a request going. Finished ones are below.', tint: Tint.muted)),
          if (d.deps.isNotEmpty)
            Group(title: 'Departments with requests', top: 18, children: [
              for (final dep in d.deps)
                Item(
                  key: ValueKey('dep-${dep.id == null ? 'none' : hexOf(dep.id)}'),
                  icon: dep.id == null ? Icons.help_outline : Icons.apartment_outlined,
                  tint: dep.pending > 0 ? Tint.amber : Tint.ink,
                  title: dep.name,
                  meta: '${dep.pending} pending${dep.pending > 0 ? ' · ${s.cash(dep.pendingAmount)}' : ''}  ·  ${dep.approved} approved${dep.approved > 0 ? ' · ${s.cash(dep.approvedAmount)}' : ''}',
                  right: '${dep.active} going',
                  chevron: true,
                  onTap: () => go(context, DepartmentRequestsPage(department: dep.id, name: dep.name)),
                ),
            ]),
          if (d.finished > 0)
            Group(title: 'Finished', top: 18, children: [
              Item(key: const Key('show-finished'), icon: Icons.inventory_2_outlined, tint: Tint.muted, title: 'Finished requests', meta: '${d.finished} closed or turned down', chevron: true, onTap: () => go(context, const DepartmentRequestsPage(department: null, name: 'Finished requests', all: true, finished: true))),
            ]),
        ]);
      },
    );
  }
}

/// One department's requests grouped by step. [all] shows every department (the finished list); [finished] switches to the finished ones.
class DepartmentRequestsPage extends StatefulWidget {
  const DepartmentRequestsPage({super.key, required this.department, required this.name, this.all = false, this.finished = false});
  final List<int>? department;
  final String name;
  final bool all;
  final bool finished;
  @override
  State<DepartmentRequestsPage> createState() => _DepartmentRequestsPageState();
}

class _DepartmentRequestsPageState extends State<DepartmentRequestsPage> {
  late bool _finished = widget.finished;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final where = widget.all ? '1 = 1' : (widget.department == null ? 'p.department IS NULL' : 'p.department = ?');
    final args = widget.all || widget.department == null ? const <Object?>[] : [widget.department];
    return SchoolWatch<List<Map<String, Object?>>>(
      tables: const {'purchases', 'needs', 'users', 'departments'},
      query: (db, s) => db.select('SELECT p.*, u.name AS rname, d.name AS dname FROM purchases p LEFT JOIN users u ON u.id = p.requester LEFT JOIN departments d ON d.id = p.department WHERE $where AND p.status ${_finished ? '' : 'NOT '}IN $_doneStates ORDER BY p.number DESC', args),
      builder: (context, rows) {
        // The steps in the order work moves: waiting to be approved first, then waiting to be paid, then on their way.
        const order = [1, 2, 4, 5, 6, 0, 3, 7];
        final by = {for (final st in order) st: [for (final r in rows) if (r['status'] == st) r]};
        return AreaPage(
          title: widget.name,
          subtitle: _finished ? 'Finished requests' : 'Requests still going',
          tools: [
            Tip(icon: _finished ? Icons.pending_actions_outlined : Icons.inventory_2_outlined, label: _finished ? 'Show requests still going' : 'Show finished requests', onPressed: () => setState(() => _finished = !_finished)),
          ],
          action: !_finished && s.access.anywhere('purchases', 'create') ? 'New request' : null,
          onAction: () => newPurchase(context, department: widget.department),
          children: [
            if (rows.isEmpty) EmptyPage(icon: Icons.assignment_outlined, title: _finished ? 'Nothing finished here' : 'Nothing going here', body: _finished ? 'Closed and turned-down requests show here.' : 'Every request of this department is finished.'),
            for (final st in order)
              if (by[st]!.isNotEmpty)
                Group(title: '${purchaseStep(st)} · ${by[st]!.length}', top: 18, children: [
                  for (final p in by[st]!)
                    Item(
                      key: ValueKey('req-${hexOf(p['id'])}'),
                      icon: Icons.assignment_outlined,
                      tint: p['status'] == 3 ? Tint.red : p['status'] == 1 ? Tint.amber : Tint.ink,
                      title: '${p['number'] == 0 ? 'New' : p['number']} · ${p['title']}',
                      meta: '${p['rname'] ?? ''}${requestArea(p['area']) == null ? '' : ' · ${requestArea(p['area'])}'}${widget.all ? ' · ${p['dname'] ?? 'No department'}' : ''}${p['status'] == 3 ? ' · ${p['reason'] ?? ''}' : ''}',
                      right: s.cash(p['total'] as int?),
                      onTap: () => go(context, PurchasePage(id: hexOf(p['id']))),
                    ),
                ]),
          ],
        );
      },
    );
  }
}
