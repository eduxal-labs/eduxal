// Pieces of the Curriculum page: breadcrumbs, "Where you work" and a curriculum's countries.

import 'package:eduxal_core/eduxal_core.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import '../api.dart';
import '../names.dart';
import '../session.dart';
import 'content_doc.dart';
import 'curriculum.dart' show curriculumLevels, levelSingular;

/// Breadcrumbs that scroll sideways; on phones a back arrow to the parent leads them.
/// items: (label, href) with href null for the current page.
class Crumbs extends StatelessWidget {
  const Crumbs({super.key, required this.items});
  final List<(String, String?)> items;
  @override
  Widget build(BuildContext context) {
    final parent = items.length > 1 ? items[items.length - 2].$2 : null;
    return Semantics(
      label: 'Breadcrumb',
      child: Row(
        children: [
          if (!isWide(context) && parent != null)
            IconButton(tooltip: 'Back to ${items[items.length - 2].$1}', onPressed: () => context.go(parent), icon: const Icon(Icons.arrow_back, size: 20)),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              reverse: true, // the current page stays in view
              child: Row(
                children: [
                  for (final (i, c) in items.indexed) ...[
                    if (i > 0)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Text('/', style: Ex.text(size: 13.5, color: Ex.faint)),
                      ),
                    if (c.$2 == null)
                      Text(c.$1, style: Ex.text(size: 13.5, weight: FontWeight.w600))
                    else
                      InkWell(
                        onTap: () => context.go(c.$2!),
                        borderRadius: BorderRadius.circular(6),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
                          child: Text(
                            c.$1,
                            style: Ex.text(size: 13.5, color: Ex.tealInk, weight: FontWeight.w500),
                          ),
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Nodes the caller holds a role on, linked straight to them: a role on a subject does not let you list the grades above it.
class YourPlaces extends StatefulWidget {
  const YourPlaces({super.key});
  @override
  State<YourPlaces> createState() => _YourPlacesState();
}

typedef _Link = ({String href, String name, String trail, String role});

class _YourPlacesState extends State<YourPlaces> {
  late final Future<List<_Link>> _links = _load();

  Future<List<_Link>> _load() async {
    final seen = <String>{};
    final places = (session.me?.list('roles') ?? const <Json>[])
        .where((r) => levelScopes.contains(r.i('scope')) && seen.add('${r.i('scope')}:${r.str('object')}'))
        .toList();
    final out = await Future.wait(
      places.map((p) async {
        try {
          final scope = p.i('scope'), object = p.str('object');
          final node = await api.node(curriculumLevels[levelScopes.indexOf(scope)], object);
          // The path comes root first, each level named.
          final path = node.list('path').where((x) => levelScopes.contains(x.i('scope'))).toList();
          rememberPlace(scope, object, node.str('name'));
          for (final x in path) {
            if (x.s('name') != null) rememberPlace(x.i('scope'), x.str('object'), x.str('name'));
          }
          final trail = [for (final (k, x) in path.take(path.length - 1).indexed) x.s('name') ?? levelSingular[curriculumLevels[k]]!].join(' / ');
          return (
            href: '/curriculum/${path.map((x) => x.str('object')).join('/')}',
            name: node.str('name'),
            trail: trail.isEmpty ? 'Curriculum' : trail,
            role: defaultRoles[p.str('role')] ?? 'Role',
          );
        } catch (_) {
          return null;
        }
      }),
    );
    return out.whereType<_Link>().toList();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<_Link>>(
    future: _links,
    builder: (context, snap) {
      final links = snap.data ?? const [];
      if (links.isEmpty) return const SizedBox.shrink();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionTitle('Where you work', top: 0),
          for (final l in links)
            LineTile(
              onTap: () => context.go(l.href),
              leading: Container(
                width: 34,
                height: 34,
                decoration: const BoxDecoration(color: Ex.tealSoft, shape: BoxShape.circle),
                child: const Icon(Icons.menu_book_outlined, size: 18, color: Ex.tealInk),
              ),
              title: Text(l.name),
              subtitle: Text('${l.trail} · ${l.role}'),
              trailing: const Icon(Icons.chevron_right, color: Ex.faint),
            ),
          const SectionTitle('All curriculums'),
        ],
      );
    },
  );
}

/// The countries a curriculum is offered in, with add and remove for those allowed.
class Offerings extends StatefulWidget {
  const Offerings({super.key, required this.curriculum, required this.chain, required this.onChange});
  final Json curriculum;
  final List<Place> chain;
  final ValueChanged<List<String>> onChange;
  @override
  State<Offerings> createState() => _OfferingsState();
}

class _OfferingsState extends State<Offerings> {
  String? _adding;

  List<String> get _list => widget.curriculum.strings('countries');

  @override
  void initState() {
    super.initState();
    // GET /system/curriculums/{id} has no countries; load them from the list once.
    if (widget.curriculum['countries'] == null) {
      final id = widget.curriculum.str('id');
      api.curriculums().then((all) {
        final c = all.where((x) => x.str('id') == id).firstOrNull?.strings('countries') ?? const <String>[];
        if (mounted && widget.curriculum['countries'] == null) widget.onChange(c);
      }, onError: (_) {});
    }
  }

  Future<void> _add() async {
    final code = _adding;
    if (code == null) return;
    try {
      await api.offer(widget.curriculum.str('id'), code);
      widget.onChange([..._list, code]);
      setState(() => _adding = null);
      toast('Offered in ${session.countryName(code)}');
    } catch (e) {
      toastError(e);
    }
  }

  void _remove(String code) => confirmAction(
    context,
    title: 'Stop offering in ${session.countryName(code)}?',
    body: 'New schools there will not see it. Schools that adopted it keep it.',
    action: 'Stop offering',
    run: () async {
      await api.withdraw(widget.curriculum.str('id'), code);
      widget.onChange(_list.where((c) => c != code).toList());
      toast('Offering removed');
    },
  );

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: session.countries,
    builder: (context, countries, _) {
      final list = _list;
      final canEdit = session.can('offerings', 'edit', widget.chain);
      final options = countries.where((c) => !list.contains(c.str('code'))).toList();
      return Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: const BoxDecoration(
          border: Border.symmetric(horizontal: BorderSide(color: Ex.line2)),
        ),
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text('Offered in', style: Ex.mutedSmall),
            if (list.isEmpty) Text('no country yet', style: Ex.mutedSmall),
            for (final code in list)
              InputChip(
                label: Text(session.countryName(code)),
                backgroundColor: Ex.tealSoft,
                side: BorderSide.none,
                labelStyle: Ex.text(size: 13, weight: FontWeight.w600, color: Ex.tealInk),
                onDeleted: canEdit ? () => _remove(code) : null,
                deleteIcon: const Icon(Icons.close, size: 15, color: Ex.tealInk),
                deleteButtonTooltipMessage: 'Stop offering',
              ),
            if (session.can('offerings', 'add', widget.chain))
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 220),
                    child: DropdownButton<String>(
                      value: options.any((c) => c.str('code') == _adding) ? _adding : null,
                      hint: Text('Offer in…', style: Ex.text(size: 14, color: Ex.muted)),
                      isExpanded: true,
                      underline: const SizedBox.shrink(),
                      items: [
                        for (final c in options)
                          DropdownMenuItem(
                            value: c.str('code'),
                            child: Text(c.str('name'), overflow: TextOverflow.ellipsis),
                          ),
                      ],
                      onChanged: (v) => setState(() => _adding = v),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Tip(icon: Icons.add, label: 'Offer in this country', size: 18, onPressed: _adding == null ? null : _add),
                ],
              ),
          ],
        ),
      );
    },
  );
}
