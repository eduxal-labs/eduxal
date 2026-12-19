// "Your permissions": every resource in the System catalogue as a row; tapping one expands it to show
// all its actions. Actions the caller holds are shown clearly (with where, when not platform-wide);
// the rest are greyed. A dialog on desktop, a bottom sheet on phones.

import 'package:eduxal_core/eduxal_core.dart';
import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'labels.dart';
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

class _Permissions extends StatelessWidget {
  const _Permissions();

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
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Your permissions', style: Ex.heading(size: 19)),
                    const SizedBox(height: 2),
                    Text(session.roleLine, style: Ex.mutedSmall),
                  ],
                ),
              ),
              IconButton(tooltip: 'Close', onPressed: () => Navigator.of(context).pop(), icon: const Icon(Icons.close)),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 4, 22, 8),
          child: Text('Tap a resource to see its actions. Greyed actions are ones you do not hold.', style: Ex.mutedSmall),
        ),
        const Divider(),
        Expanded(
          child: Loads<Json>(
            load: () async => _catalogue ??= await api.catalogue(),
            builder: (context, cat, _) => _List(resources: cat.list('resources')),
          ),
        ),
      ],
    );
  }
}

class _List extends StatelessWidget {
  const _List({required this.resources});
  final List<Json> resources;

  @override
  Widget build(BuildContext context) {
    final can = session.me?.obj('can') ?? const {};
    // Resources where something is held come first; the rest keep catalogue order.
    final rows = [for (final r in resources) (r, r.list('actions').where((a) => (can[r.str('name')] as Map?)?.containsKey(a.str('name')) ?? false).length)]
      ..sort((a, b) => (b.$2 > 0 ? 1 : 0).compareTo(a.$2 > 0 ? 1 : 0));
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 24),
      itemCount: rows.length,
      itemBuilder: (c, i) => _Resource(resource: rows[i].$1, held: rows[i].$2, can: (can[rows[i].$1.str('name')] as Map?)?.cast<String, dynamic>() ?? const {}),
    );
  }
}

String _title(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

class _Resource extends StatelessWidget {
  const _Resource({required this.resource, required this.held, required this.can});
  final Json resource;
  final int held;
  final Map<String, dynamic> can;

  @override
  Widget build(BuildContext context) {
    final actions = resource.list('actions');
    final any = held > 0;
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: Container(
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: Ex.line2)),
        ),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 22),
          childrenPadding: const EdgeInsets.fromLTRB(22, 0, 22, 14),
          leading: Icon(any ? Icons.lock_open_outlined : Icons.lock_outline, size: 20, color: any ? Ex.tealInk : Ex.faint),
          title: Text(
            _title(resource.str('name')),
            style: Ex.text(size: 15, weight: FontWeight.w600, color: any ? Ex.ink : Ex.muted),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ToneChip('$held of ${actions.length}', tone: any ? Tone.ok : Tone.off),
              const SizedBox(width: 6),
              const Icon(Icons.expand_more, color: Ex.muted),
            ],
          ),
          expandedAlignment: Alignment.centerLeft,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [for (final a in actions) _Action(name: a.str('name'), places: listOf(can[a.str('name')]))],
            ),
          ],
        ),
      ),
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({required this.name, required this.places});
  final String name;
  final List<Json> places;

  @override
  Widget build(BuildContext context) {
    final held = places.isNotEmpty;
    final everywhere = places.any((p) => p.i('scope') == 5);
    final where = everywhere ? 'Everywhere' : {for (final p in places) scopeName[p.i('scope')] ?? 'Scope'}.map((s) => 'On a ${s.toLowerCase()}').join(', ');
    final chip = Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: held ? Ex.tealSoft : Ex.paper2,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: held ? Ex.teal.withValues(alpha: 0.5) : Ex.line2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(held ? Icons.check : Icons.remove, size: 14, color: held ? Ex.tealInk : Ex.faint),
          const SizedBox(width: 5),
          Text(
            name,
            style: Ex.text(size: 13, weight: held ? FontWeight.w600 : FontWeight.w400, color: held ? Ex.ink : Ex.faint),
          ),
          if (held && !everywhere) ...[const SizedBox(width: 6), Text('· scoped', style: Ex.text(size: 12, color: Ex.tealInk))],
        ],
      ),
    );
    return Semantics(
      label: '$name: ${held ? 'granted, $where' : 'not granted'}',
      child: Tooltip(message: held ? where : 'Not granted', child: chip),
    );
  }
}
