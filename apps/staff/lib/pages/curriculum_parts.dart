// Pieces of the Curriculum page: breadcrumbs, "Where you work", a curriculum's countries and who holds a role on a node.

import 'package:eduxal_core/eduxal_core.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import '../api.dart';
import '../names.dart';
import '../session.dart';
import 'content_doc.dart';
import 'countries.dart' show Flag;
import 'staff_shared.dart' show SheetForm, FormFrame;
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
          // As the web: left aligned, wrapping; parents are links, the current page is muted.
          Expanded(
            child: Wrap(
              spacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                for (final (i, c) in items.indexed) ...[
                  if (i > 0) Text('/', style: Ex.text(size: 13.5, color: Ex.faint)),
                  if (c.$2 == null)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
                      child: Text(c.$1, style: Ex.text(size: 13.5, color: Ex.muted)),
                    )
                  else
                    InkWell(
                      onTap: () => context.go(c.$2!),
                      borderRadius: BorderRadius.circular(6),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
                        child: Text(
                          c.$1,
                          style: Ex.text(size: 13.5, color: Ex.tealInk, weight: FontWeight.w600),
                        ),
                      ),
                    ),
                ],
              ],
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

/// Where a curriculum is used, with flags. Countries are changed in the curriculum's create and edit form.
/// codes is null while loading.
class Offerings extends StatelessWidget {
  const Offerings({super.key, required this.codes});
  final List<String>? codes;

  @override
  Widget build(BuildContext context) {
    final codes = this.codes;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Ex.line)),
      ),
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text('Used in', style: Ex.mutedSmall),
          if (codes == null)
            Text('…', style: Ex.mutedSmall)
          else if (codes.isEmpty)
            Text('no country yet. Edit the curriculum to add some.', style: Ex.mutedSmall)
          else
            for (final code in codes) CountryChip(code),
        ],
      ),
    );
  }
}

/// A teal chip with a small flag and the country's name.
class CountryChip extends StatelessWidget {
  const CountryChip(this.code, {super.key});
  final String code;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
    decoration: BoxDecoration(color: Ex.tealSoft, borderRadius: BorderRadius.circular(999)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flag(code, width: 16, height: 12, radius: 2),
        const SizedBox(width: 6),
        Text(
          session.countryName(code),
          style: Ex.text(size: 12.5, weight: FontWeight.w600, color: Ex.tealInk),
        ),
      ],
    ),
  );
}

/// Adds or edits a curriculum: name, description and, for those who may add offerings, the countries it is used in.
/// Countries are saved through offerings (PUT and DELETE per country), not on the node. Pops the saved name.
class CurriculumForm extends StatefulWidget {
  const CurriculumForm({super.key, this.row, this.before = const []});
  final Json? row;

  /// The countries it is used in now, read fresh from the list.
  final List<String> before;
  @override
  State<CurriculumForm> createState() => _CurriculumFormState();
}

class _CurriculumFormState extends State<CurriculumForm> with SheetForm {
  late final _name = TextEditingController(text: widget.row?.str('name') ?? '');
  late final _description = TextEditingController(text: widget.row?.str('description') ?? '');
  late final Set<String> _picked = {...widget.before};
  final _form = GlobalKey<FormState>();

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    final row = widget.row;
    final name = _name.text.trim(), description = _description.text.trim();
    await run(() async {
      final body = <String, dynamic>{'name': name};
      if (description.isNotEmpty) {
        body['description'] = description;
      } else if (row != null) {
        body['description'] = null;
      }
      final String id;
      if (row != null) {
        id = row.str('id');
        await api.updateNode('curriculums', id, body);
      } else {
        id = (await api.createNode('curriculums', null, body)).str('id');
      }
      final before = widget.before;
      for (final code in _picked.where((c) => !before.contains(c))) {
        await api.offer(id, code);
      }
      for (final code in before.where((c) => !_picked.contains(c))) {
        await api.withdraw(id, code);
      }
      if (mounted) Navigator.of(context).pop((id: id, name: name));
    });
  }

  @override
  Widget build(BuildContext context) {
    final edit = widget.row != null;
    final countries = session.countries.value;
    return Form(
      key: _form,
      child: FormFrame(
        title: edit ? 'Edit curriculum' : 'Add a curriculum',
        submit: edit ? 'Update' : 'Add curriculum',
        busy: busy,
        error: error,
        onSubmit: _submit,
        children: [
          TextFormField(
            controller: _name,
            autofocus: isWide(context),
            maxLength: 80,
            decoration: const InputDecoration(labelText: 'Name', hintText: 'CBC'),
            validator: (v) => (v ?? '').trim().isEmpty ? 'Enter name.' : null,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _submit(),
          ),
          TextFormField(
            controller: _description,
            maxLength: 2000,
            minLines: 3,
            maxLines: 8,
            keyboardType: TextInputType.multiline,
            decoration: const InputDecoration(labelText: 'Description (optional)'),
          ),
          if (session.canAny('offerings', 'add') && countries.isNotEmpty)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  TextSpan(
                    text: 'Used in',
                    children: [
                      TextSpan(
                        text: ' (optional)',
                        style: Ex.text(size: 14, color: Ex.muted),
                      ),
                    ],
                  ),
                  style: Ex.text(size: 14, weight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final c in countries)
                      _Pill(
                        code: c.str('code'),
                        label: c.str('name'),
                        on: _picked.contains(c.str('code')),
                        onTap: busy ? null : () => setState(() => _picked.contains(c.str('code')) ? _picked.remove(c.str('code')) : _picked.add(c.str('code'))),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text('Schools in these countries can adopt it. Schools that already adopted it keep it.', style: Ex.mutedSmall),
              ],
            ),
        ],
      ),
    );
  }
}

/// A toggle pill with a flag, as the web's multi field.
class _Pill extends StatelessWidget {
  const _Pill({required this.code, required this.label, required this.on, this.onTap});
  final String code;
  final String label;
  final bool on;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Semantics(
    checked: on,
    button: true,
    child: Material(
      color: on ? Ex.tealSoft : Colors.white,
      shape: StadiumBorder(side: BorderSide(color: on ? Ex.teal : Ex.line)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 6, 12, 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flag(code, width: 19, height: 14, radius: 2),
              const SizedBox(width: 7),
              Text(
                label,
                style: Ex.text(size: 13.5, weight: on ? FontWeight.w600 : FontWeight.w400, color: on ? Ex.tealInk : Ex.ink),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Who holds a role on this curriculum node (e.g. its Curriculum head), with a + that opens Grant a role with this place set.
/// path: the node's ids from the curriculum down; head: on a curriculum, where the role is preset to Curriculum head.
class PeopleHere extends StatefulWidget {
  const PeopleHere({super.key, required this.scope, required this.object, required this.path, required this.head});
  final int scope;
  final String object;
  final List<String> path;
  final bool head;
  @override
  State<PeopleHere> createState() => _PeopleHereState();
}

class _PeopleHereState extends State<PeopleHere> {
  /// null while loading; failed: the caller may not list relations here.
  List<Json>? _rows;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant PeopleHere old) {
    super.didUpdateWidget(old);
    if (old.object != widget.object || old.scope != widget.scope) {
      setState(() {
        _rows = null;
        _failed = false;
      });
      _load();
    }
  }

  Future<void> _load() async {
    final object = widget.object;
    try {
      final rows = await api.relations(scope: widget.scope, object: object);
      if (mounted && object == widget.object) setState(() => _rows = rows);
    } catch (_) {
      if (mounted && object == widget.object) setState(() => _failed = true);
    }
  }

  void _grant() =>
      context.go(Uri(path: '/roles', queryParameters: {'grant': '1', 'place': widget.path.join(','), if (widget.head) 'role': 'Curriculum head'}).toString());

  @override
  Widget build(BuildContext context) {
    final canGrant = session.canAny('relations', 'assign role');
    if (_failed && !canGrant) return const SizedBox.shrink();
    final rows = _rows;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Ex.line)),
      ),
      // The + stays on the right; the label and chips take the rest of the row.
      child: Row(
        children: [
          Expanded(
            child: Wrap(
              spacing: 10,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text('People here', style: Ex.mutedSmall),
                if (rows == null && !_failed)
                  Text('…', style: Ex.mutedSmall)
                else if (rows != null && rows.isEmpty)
                  Text(widget.head ? 'No curriculum head yet.' : 'Nobody has a role here yet.', style: Ex.mutedSmall)
                else if (rows != null)
                  for (final r in rows) ToneChip('${r.s('holder_name') ?? 'Someone'} · ${r.str('role_name')}', tone: Tone.info),
              ],
            ),
          ),
          if (canGrant)
            Tip(
              icon: LucideIcons.userPlus,
              label: widget.head ? 'Make someone head or give a role here' : 'Give someone a role here',
              size: 18,
              onPressed: _grant,
            ),
        ],
      ),
    );
  }
}
