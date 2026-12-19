// "Your permissions": every resource in the System catalogue as a row; tapping one expands it to show
// all its actions. Actions the caller holds are shown clearly (with where, when not platform-wide);
// the rest are greyed. A dialog on desktop, a bottom sheet on phones.

import 'package:eduxal_core/eduxal_core.dart';
import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'labels.dart';
import 'names.dart';
import 'session.dart';

Future<void> openPermissions(BuildContext context) {
  if (isWide(context)) {
    return showDialog(
      context: context,
      useRootNavigator: true,
      builder: (c) => Dialog(
        insetPadding: const EdgeInsets.all(24),
        clipBehavior: Clip.antiAlias,
        child: const SizedBox(width: 620, height: 640, child: _Permissions()),
      ),
    );
  }
  return showModalBottomSheet(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (c) => SizedBox(height: MediaQuery.sizeOf(c).height * 0.88, child: const _Permissions()),
  );
}

Json? _catalogue;

class _Permissions extends StatefulWidget {
  const _Permissions();
  @override
  State<_Permissions> createState() => _PermissionsState();
}

class _PermissionsState extends State<_Permissions> {
  String _q = '';
  bool _mine = false;

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(22, wide ? 18 : 0, 10, 4),
          child: Row(
            children: [
              Expanded(child: Text('Your permissions', style: Ex.heading(size: 19))),
              IconButton(tooltip: 'Close', onPressed: () => Navigator.of(context).pop(), icon: const Icon(Icons.close)),
            ],
          ),
        ),
        Expanded(
          child: Loads<(Json, List<Json>)>(
            load: () async {
              final cat = _catalogue ??= await api.catalogue();
              final roles = session.canAny('roles', 'list') ? await api.roles().catchError((_) => <Json>[]) : <Json>[];
              return (cat, roles);
            },
            builder: (context, d, _) => ListView(
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                _Roles(roles: d.$2),
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 12, 22, 6),
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      SizedBox(
                        width: wide ? 300 : double.infinity,
                        child: TextField(
                          decoration: const InputDecoration(hintText: 'Search resources or actions', prefixIcon: Icon(Icons.search), isDense: true),
                          onChanged: (v) => setState(() => _q = v.trim().toLowerCase()),
                        ),
                      ),
                      FilterChip(label: const Text('Only what I have'), selected: _mine, onSelected: (v) => setState(() => _mine = v)),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 4, 22, 8),
                  child: Text('Tap a resource to see its actions. Hold or long-press an icon for its name. Greyed ones you do not hold.', style: Ex.mutedSmall),
                ),
                const Divider(),
                ..._rows(d.$1.list('resources'), {for (final g in d.$1.list('guards')) g.i('id'): g.str('name')}),
              ],
            ),
          ),
        ),
      ],
    );
  }

  List<Widget> _rows(List<Json> resources, Map<int, String> guards) {
    final can = session.me?.obj('can') ?? const {};
    bool has(Json r, Json a) => (can[r.str('name')] as Map?)?.containsKey(a.str('name')) ?? false;
    final out = <(Json, int)>[];
    for (final r in resources) {
      final held = r.list('actions').where((a) => has(r, a)).length;
      if (_mine && held == 0) continue;
      final hit = _q.isEmpty || r.str('name').toLowerCase().contains(_q) || r.list('actions').any((a) => a.str('name').toLowerCase().contains(_q));
      if (hit) out.add((r, held));
    }
    // Resources where something is held come first; the rest keep catalogue order.
    out.sort((a, b) => (b.$2 > 0 ? 1 : 0).compareTo(a.$2 > 0 ? 1 : 0));
    if (out.isEmpty) return [const EmptyState(icon: Icons.search_off, title: 'Nothing matches')];
    return [
      for (final (r, held) in out)
        _Resource(
          key: ValueKey('${r['name']}$_q$_mine'),
          resource: r,
          held: held,
          can: (can[r.str('name')] as Map?)?.cast<String, dynamic>() ?? const {},
          guards: guards,
          expanded: _q.isNotEmpty,
          mine: _mine,
        ),
    ];
  }
}

/// The roles the caller holds, and where.
class _Roles extends StatelessWidget {
  const _Roles({required this.roles});
  final List<Json> roles;
  @override
  Widget build(BuildContext context) {
    final mine = session.me?.list('roles') ?? [];
    String name(String id) => roles.where((r) => r['id'] == id).map((r) => r.str('name')).firstOrNull ?? defaultRoles[id] ?? 'Custom role';
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 4, 22, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Roles you hold',
            style: Ex.text(size: 13, weight: FontWeight.w700, color: Ex.muted),
          ),
          const SizedBox(height: 6),
          if (mine.isEmpty) Text('None yet. An Admin can grant you one under Roles and access.', style: Ex.mutedSmall),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final r in mine)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(color: Ex.infoSoft, borderRadius: BorderRadius.circular(12)),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.key_outlined, size: 16, color: Ex.ink2),
                      const SizedBox(width: 6),
                      Text(name(r.str('role')), style: Ex.text(size: 13.5, weight: FontWeight.w600)),
                      const SizedBox(width: 6),
                      Flexible(
                        child: PlaceName(
                          scope: r.i('scope'),
                          object: r.str('object'),
                          style: Ex.text(size: 12.5, color: Ex.muted),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

String _title(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

class _Resource extends StatelessWidget {
  const _Resource({super.key, required this.resource, required this.held, required this.can, this.guards = const {}, this.expanded = false, this.mine = false});
  final Map<int, String> guards;
  final bool expanded;
  final bool mine;
  final Json resource;
  final int held;
  final Map<String, dynamic> can;

  @override
  Widget build(BuildContext context) {
    final all = resource.list('actions');
    final actions = mine ? all.where((a) => can.containsKey(a.str('name'))).toList() : all;
    final any = held > 0;
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: Container(
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: Ex.line2)),
        ),
        child: ExpansionTile(
          initiallyExpanded: expanded,
          tilePadding: const EdgeInsets.symmetric(horizontal: 22),
          childrenPadding: const EdgeInsets.fromLTRB(22, 0, 22, 14),
          leading: Icon(resourceIcon(resource.str('name')), size: 20, color: any ? Ex.tealInk : Ex.faint),
          title: Text(
            _title(resource.str('name')),
            style: Ex.text(size: 15, weight: FontWeight.w600, color: any ? Ex.ink : Ex.muted),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ToneChip('$held of ${all.length}', tone: any ? Tone.ok : Tone.off),
              const SizedBox(width: 6),
              const Icon(Icons.expand_more, color: Ex.muted),
            ],
          ),
          expandedAlignment: Alignment.centerLeft,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final a in actions) _Action(name: a.str('name'), resource: resource.str('name'), guards: guards, places: listOf(can[a.str('name')])),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({required this.name, required this.resource, required this.guards, required this.places});
  final String name;
  final String resource;
  final Map<int, String> guards;
  final List<Json> places;

  @override
  Widget build(BuildContext context) {
    final held = places.isNotEmpty;
    // A relation guard narrows a grant to rows the person is related to (e.g. "only if author").
    String only(Json p) => p['guard'] is num ? ' (only if ${guards[(p['guard'] as num).toInt()] ?? 'related'})' : '';
    final guarded = held && places.every((p) => p['guard'] is num);
    final everywhere = places.where((p) => p.i('scope') == 5).toList();
    if (!held || everywhere.isNotEmpty) {
      return ActionBadge(
        action: name,
        resource: resource,
        on: held,
        guarded: guarded,
        tooltip: held ? '$name · everywhere${only(everywhere.first)}' : '$name · not granted',
      );
    }
    // Scoped: the tooltip names the places (looked up once, cached).
    return FutureBuilder<List<String>>(
      future: Future.wait([
        for (final p in places) placeName(p.i('scope'), p.str('object')).then((n) => '${scopeName[p.i('scope')] ?? 'Scope'} · $n${only(p)}'),
      ]),
      builder: (c, s) => ActionBadge(action: name, resource: resource, guarded: guarded, tooltip: '$name · ${s.data?.join(', ') ?? '…'}'),
    );
  }
}
