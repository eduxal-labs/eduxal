// Pieces of the Curriculum page: breadcrumbs, "Where you work", a curriculum's countries and who holds a role on a node.

import 'package:eduxal_core/eduxal_core.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import '../api.dart';
import '../names.dart';
import '../session.dart';
import 'content_doc.dart';
import 'countries.dart' show Flag;
import 'hire_dialog.dart';
import 'roles_grant.dart' show relName, relationshipsOf;
import 'staff_shared.dart';
import 'curriculum.dart' show curriculumLevels, levelSingular;

/// Breadcrumbs as the web's (the phone's top bar already has the back button).
/// items: (label, href) with href null for the current page.
class Crumbs extends StatelessWidget {
  const Crumbs({super.key, required this.items});
  final List<(String, String?)> items;
  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Breadcrumb',
      child: Row(
        children: [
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
          Group(
            children: [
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
                ),
            ],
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
  late final _identifier = TextEditingController(text: widget.row?.s('identifier') ?? '');
  late bool _needs = (widget.row?.s('identifier') ?? '').isNotEmpty;
  late bool _numeric = widget.row == null || (widget.row!.s('identifier') ?? '').isEmpty || widget.row!.i('numeric') == 1;
  final _form = GlobalKey<FormState>();

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _identifier.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    final row = widget.row;
    final name = _name.text.trim(), description = _description.text.trim();
    final had = (row?.s('identifier') ?? '').isNotEmpty;
    if (had && !_needs) {
      final ok = await confirmAction(
        context,
        title: 'Stop asking for ${row!.s('identifier')}?',
        body: 'Numbers already saved on students are kept.',
        action: 'Stop asking',
        run: () async {},
      );
      if (!ok || !mounted) return;
    }
    await run(() async {
      final body = <String, dynamic>{'name': name};
      if (description.isNotEmpty) {
        body['description'] = description;
      } else if (row != null) {
        body['description'] = null;
      }
      if (_needs) {
        body['identifier'] = _identifier.text.trim();
        body['numeric'] = _numeric ? 1 : 0;
      } else if (had) {
        body['identifier'] = null;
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
          // As the web: the label above the field, no counters.
          _Above(
            'Name',
            field: TextFormField(
              controller: _name,
              autofocus: isWide(context),
              maxLength: 80,
              buildCounter: _noCounter,
              decoration: const InputDecoration(hintText: 'CBC'),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Enter name.' : null,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submit(),
            ),
          ),
          _Above(
            'Description',
            optional: true,
            field: TextFormField(
              controller: _description,
              maxLength: 2000,
              buildCounter: _noCounter,
              minLines: 4,
              maxLines: 8,
              keyboardType: TextInputType.multiline,
            ),
          ),
          // A number the curriculum gives each student (CBC: assessment number), beside the school's admission number.
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              MergeSemantics(
                child: Row(
                  children: [
                    Expanded(
                      child: Text('Students need a curriculum number', style: Ex.text(size: 14, weight: FontWeight.w600)),
                    ),
                    Switch(value: _needs, onChanged: busy ? null : (v) => setState(() => _needs = v)),
                  ],
                ),
              ),
              Text(
                'For a number this curriculum gives each student, such as an assessment number. Schools ask for it when they admit a student, and it can be added later.',
                style: Ex.mutedSmall,
              ),
            ],
          ),
          if (_needs) ...[
            _Above(
              "What it's called",
              field: TextFormField(
                controller: _identifier,
                maxLength: 60,
                buildCounter: _noCounter,
                decoration: const InputDecoration(hintText: 'Assessment number'),
                validator: (v) => _needs && (v ?? '').trim().isEmpty ? "Enter what it's called." : null,
                textInputAction: TextInputAction.done,
              ),
            ),
            _Above(
              'Kind',
              field: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _Pill(label: 'Whole number', on: _numeric, radio: true, onTap: busy ? null : () => setState(() => _numeric = true)),
                  _Pill(label: 'Text', on: !_numeric, radio: true, onTap: busy ? null : () => setState(() => _numeric = false)),
                ],
              ),
            ),
          ],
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

Widget? _noCounter(BuildContext _, {required int currentLength, required bool isFocused, required int? maxLength}) => null;

/// A field's label above it, as the web's .field label.
class _Above extends StatelessWidget {
  const _Above(this.text, {required this.field, this.optional = false, this.gap = 8});
  final String text;
  final Widget field;
  final bool optional;
  final double gap;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text.rich(
        TextSpan(
          text: text,
          children: [
            if (optional)
              TextSpan(
                text: ' (optional)',
                style: Ex.text(size: 14, color: Ex.muted),
              ),
          ],
        ),
        style: Ex.text(size: 14, weight: FontWeight.w600),
      ),
      SizedBox(height: gap),
      field,
    ],
  );
}

/// A toggle pill with a flag, as the web's multi field.
class _Pill extends StatelessWidget {
  const _Pill({this.code, required this.label, required this.on, this.onTap, this.radio = false});
  final String? code;

  /// One of a choice: a round mark instead of the checkbox.
  final bool radio;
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
              // As the web's checkbox inside the pill.
              Container(
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                  color: on ? Ex.tealInk : Ex.white,
                  borderRadius: BorderRadius.circular(radio ? 8 : 3),
                  border: Border.all(color: on ? Ex.tealInk : Ex.muted, width: 1.2),
                ),
                child: on ? const Icon(LucideIcons.check, size: 12, color: Colors.white) : null,
              ),
              if (code != null) ...[const SizedBox(width: 7), Flag(code!, width: 19, height: 14, radius: 2)],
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

/// The members route level of a curriculum relation scope.
const _memberLevel = {0: 'curriculums', 1: 'grades', 2: 'subjects', 6: 'topics'};

/// People on this curriculum node and their relationship to it (head, deputy, author, reviewer, member), as the
/// web's PeopleHere. Roles follow from rules on the role ("every head of a curriculum holds Curriculum head"), so
/// here you only say who is what. path: the node's ids from the curriculum down.
class PeopleHere extends StatefulWidget {
  const PeopleHere({super.key, required this.scope, required this.object, required this.path, required this.name, this.onCount});
  final int scope;

  /// Called with the number of people once loaded (the page's Staff tab shows it).
  final ValueChanged<int>? onCount;
  final String object;
  final List<String> path;
  final String name;
  @override
  State<PeopleHere> createState() => PeopleHereState();
}

class PeopleHereState extends State<PeopleHere> {
  /// null while loading.
  List<Json>? _rows;
  bool _failed = false;
  final List<Json> _rels = relationshipsOf();

  String get _level => _memberLevel[widget.scope] ?? 'curriculums';
  List<Place> get _chain => [for (final (i, id) in widget.path.indexed) (scope: levelScopes[i], object: id)];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant PeopleHere oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.object != widget.object || oldWidget.scope != widget.scope) {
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
      final rows = await api.nodeMembers(_level, object);
      if (mounted && object == widget.object) {
        setState(() => _rows = rows);
        widget.onCount?.call(rows.length);
      }
    } catch (_) {
      if (mounted && object == widget.object) setState(() => _failed = true);
    }
  }

  void _changed() {
    _load();
    session.refreshMe();
  }

  Future<void> _change(Json m, int relationship) async {
    try {
      await api.setNodeMember(_level, widget.object, m.str('user'), relationship: relationship);
      toast('${m.str('name')} is now ${relName(_rels.where((r) => r.i('id') == relationship).firstOrNull).toLowerCase()}');
    } catch (e) {
      toastError(e);
    }
    _changed();
  }

  Future<void> _remove(Json m) async {
    final ok = await confirmAction(
      context,
      title: 'Remove ${m.str('name')}?',
      body: 'They stop being ${relName(m.s('relationship')).toLowerCase()} here, and lose any role a rule gave them for it.',
      action: 'Remove',
      run: () => api.removeNodeMember(_level, widget.object, m.str('user')),
    );
    if (!ok) return;
    toast('${m.str('name')} removed');
    _changed();
  }

  /// Opens the add-a-person flow (the page's + calls it).
  Future<void> add() async {
    final rows = _rows ?? const <Json>[];
    final ok = await showSheet<bool>(
      context,
      (c) => _AddMember(
        level: _level,
        scope: widget.scope,
        object: widget.object,
        name: widget.name,
        rels: _rels,
        canHire: session.can('employments', 'hire', _chain),
        taken: [for (final m in rows) m.str('user')],
        hasHead: rows.any((m) => m.i('relation') == 1),
      ),
      maxWidth: 520,
    );
    if (ok == true && mounted) _changed();
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) return const SizedBox.shrink();
    final rows = _rows;
    final canAdd = session.can('members', 'add', _chain);
    final canChange = session.can('members', 'change relation', _chain);
    final canRemove = session.can('members', 'remove', _chain);
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (rows == null)
            const Skeleton(rows: 2)
          else if (rows.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(canAdd ? 'Nobody here yet. Add a head with the + button.' : 'Nobody here yet.', style: Ex.mutedSmall),
            )
          else
            for (final (i, m) in rows.indexed)
              Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  border: i == rows.length - 1 ? null : const Border(bottom: BorderSide(color: Ex.line2)),
                ),
                child: Row(
                  children: [
                    PersonAvatar(name: m.str('name'), id: m.s('user'), photo: m.n('photo'), size: 32),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(m.str('name'), style: Ex.text(size: 15)),
                          Text('${m.s('title') ?? 'Staff'}${m.i('expires') > 0 ? ' · until ${date(m.n('expires'))}' : ''}', style: Ex.mutedSmall),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (canChange)
                      SizedBox(
                        width: 100,
                        // As the web's small pill select.
                        child: Container(
                          height: 32,
                          padding: const EdgeInsets.fromLTRB(12, 0, 8, 0),
                          decoration: BoxDecoration(
                            color: Ex.white,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: Ex.line3),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<int>(
                              value: m.i('relation'),
                              isExpanded: true,
                              isDense: true,
                              icon: const Icon(LucideIcons.chevronDown, size: 14, color: Ex.ink),
                              style: Ex.text(size: 13.5),
                              borderRadius: BorderRadius.circular(12),
                              dropdownColor: Ex.white,
                              items: [
                                for (final r in _rels)
                                  DropdownMenuItem(
                                    value: r.i('id'),
                                    child: Text(relName(r), overflow: TextOverflow.ellipsis),
                                  ),
                              ],
                              onChanged: (v) {
                                if (v != null && v != m.i('relation')) _change(m, v);
                              },
                            ),
                          ),
                        ),
                      )
                    else
                      ToneChip(relName(m.s('relationship')), tone: m.i('relation') == 1 ? Tone.info : Tone.off),
                    if (canRemove) ...[
                      const SizedBox(width: 6),
                      Tip(icon: LucideIcons.x, label: 'Remove ${m.str('name')}', size: 16, onPressed: () => _remove(m)),
                    ],
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

/// Add a staff member to a node with a relationship; someone not on staff yet is added by phone (hire onto the node).
class _AddMember extends StatefulWidget {
  const _AddMember({
    required this.level,
    required this.scope,
    required this.object,
    required this.name,
    required this.rels,
    required this.canHire,
    required this.taken,
    required this.hasHead,
  });
  final String level;
  final int scope;
  final String object;
  final String name;
  final List<Json> rels;
  final bool canHire;
  final List<String> taken;
  final bool hasHead;
  @override
  State<_AddMember> createState() => _AddMemberState();
}

class _AddMemberState extends State<_AddMember> with SheetForm {
  String _user = '';
  late int _rel = widget.hasHead ? 0 : 1;
  int? _expires;

  List<Json> get _people => session.staffList.value.where((s) => s.i('status') < 3 && !widget.taken.contains(s.str('id'))).toList();
  String get _relName => relName(widget.rels.where((r) => r.i('id') == _rel).firstOrNull);

  Future<void> _submit() async {
    if (_user.isEmpty) return;
    await run(() async {
      try {
        final m = await api.setNodeMember(widget.level, widget.object, _user, relationship: _rel, expires: _expires == null ? null : _expires! + day - 1000);
        toast('${m.str('name')} added as ${relName(m.s('relationship')).toLowerCase()}');
        if (mounted) Navigator.of(context).pop(true);
      } on ApiError catch (e) {
        if (e.code == 'not_staff') throw ApiError(e.status, e.code, 'Only Eduxal staff can be added.');
        if (e.code == 'not_held') throw ApiError(e.status, e.code, 'You can only add someone if you hold what their roles here would give them.');
        rethrow;
      }
    });
  }

  Future<void> _byPhone() async {
    final nav = Navigator.of(context);
    final id = await showHire(context, node: (scope: widget.scope, object: widget.object, name: widget.name), relationship: _rel, relationshipName: _relName);
    if (id != null) nav.pop(true);
  }

  @override
  Widget build(BuildContext context) => FormFrame(
    title: 'Add someone',
    intro:
        'What they can do here comes from roles whose permissions apply "only where" someone has this relationship, e.g. Curriculum head for heads of a curriculum.',
    error: error,
    busy: busy,
    submit: 'Add',
    busyText: 'Adding…',
    onSubmit: _user.isEmpty ? null : _submit,
    // As the web: the link to add someone by phone sits under the buttons, centred.
    footer: widget.canHire
        ? Center(
            child: InkWell(
              onTap: busy ? null : _byPhone,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(LucideIcons.userPlus, size: 16, color: Ex.tealInk),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      'Someone not on staff yet? Add them by phone',
                      style: Ex.text(
                        size: 15,
                        weight: FontWeight.w600,
                        color: Ex.tealInk,
                      ).copyWith(decoration: TextDecoration.underline, decorationColor: Ex.tealInk),
                    ),
                  ),
                ],
              ),
            ),
          )
        : null,
    children: [
      _Above(
        'Staff member',
        field: DropdownButtonFormField<String>(
          initialValue: _user,
          isExpanded: true,
          icon: const Icon(LucideIcons.chevronDown, size: 16, color: Ex.muted),
          style: Ex.text(size: 15),
          decoration: const InputDecoration(contentPadding: EdgeInsets.fromLTRB(12, 11, 10, 11)),
          items: [
            const DropdownMenuItem(value: '', child: Text('Pick a staff member…')),
            for (final s in _people)
              DropdownMenuItem(
                value: s.str('id'),
                child: Text('${s.str('name')} · ${s.str('title')}', overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: (v) => setState(() => _user = v ?? ''),
        ),
      ),
      _Above(
        'As',
        gap: 4,
        field: Wrap(
          spacing: 18,
          runSpacing: 4,
          children: [for (final r in widget.rels) _Radio(label: relName(r), on: _rel == r.i('id'), onTap: () => setState(() => _rel = r.i('id')))],
        ),
      ),
      FieldInput(
        spec: const FieldSpec('expires', 'Until', type: FieldType.date),
        value: _expires,
        onChanged: (v) => setState(() => _expires = v as int?),
      ),
    ],
  );
}

/// A radio choice as the web's (a ring, filled when chosen, then the label).
class _Radio extends StatelessWidget {
  const _Radio({required this.label, required this.on, required this.onTap});
  final String label;
  final bool on;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
    inMutuallyExclusiveGroup: true,
    checked: on,
    label: label,
    child: InkWell(
      borderRadius: BorderRadius.circular(6),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 18,
              height: 18,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Ex.white,
                border: Border.all(color: on ? Ex.ink : Ex.muted, width: on ? 1.6 : 1.2),
              ),
              child: on
                  ? Container(
                      width: 9,
                      height: 9,
                      decoration: const BoxDecoration(shape: BoxShape.circle, color: Ex.ink),
                    )
                  : null,
            ),
            const SizedBox(width: 8),
            Text(label, style: Ex.text(size: 15)),
          ],
        ),
      ),
    ),
  );
}
