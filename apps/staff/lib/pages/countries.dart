// Countries Eduxal serves: their currency, time zone and phone prefix (used to check phone numbers).
// Add picks from every country (assets/world.json, made by tool/world.py from the web's data/world.ts).
// Also the flag widget and a calling-code picker (from ui/CountryPicker.tsx) for any page that needs one.

import 'dart:convert';

import 'package:country_flags/country_flags.dart';
import 'package:eduxal_core/eduxal_core.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import '../api.dart';
import '../route_args.dart';
import '../session.dart';
import 'schools_kit.dart';
import 'staff_shared.dart' show showSheet;

List<FieldSpec> _fields(Json c) => [
  FieldSpec('name', 'Name', required: true, max: 80, value: c.str('name'), placeholder: 'Kenya'),
  FieldSpec('currency', 'Currency', required: true, max: 3, value: c.str('currency'), placeholder: 'KES', hint: 'ISO 4217 three letters.'),
  FieldSpec('timezone', 'Time zone', required: true, max: 60, value: c.str('timezone'), placeholder: 'Africa/Nairobi'),
  FieldSpec('prefix', 'Calling code', required: true, max: 5, value: c.str('prefix'), placeholder: '+254', hint: 'Phone numbers starting with it can sign in.'),
];

class CountriesPage extends StatefulWidget {
  const CountriesPage({super.key, this.args = const RouteArgs()});
  final RouteArgs args;
  @override
  State<CountriesPage> createState() => _CountriesPageState();
}

class _CountriesPageState extends State<CountriesPage> {
  List<Json>? _list;
  Object? _error;
  bool _newPending = false;

  /// GET /system/countries (with school and curriculum counts) for those who may view countries.
  bool get _counted => session.canAny('countries', 'view');

  @override
  void initState() {
    super.initState();
    _load();
    _maybeNew();
  }

  @override
  void didUpdateWidget(covariant CountriesPage old) {
    super.didUpdateWidget(old);
    _maybeNew();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final l = _counted ? await api.staffCountries() : await api.countries();
      if (mounted) setState(() => _list = l);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  void _reload() {
    _load();
    session.refreshCountries();
  }

  /// ?new=1 opens the add form.
  void _maybeNew() {
    if (_newPending || widget.args.q('new') == null || !session.canAny('countries', 'add')) return;
    _newPending = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _newPending = false;
      if (!mounted) return;
      context.go('/countries');
      _add();
    });
  }

  /// Pick from every country instead of typing codes; each tap adds one at once.
  Future<void> _add() =>
      showSheet<void>(context, (_) => _AddCountry(served: [for (final c in _list ?? const <Json>[]) c.str('code')], onAdded: _reload), maxWidth: 520);

  Future<void> _remove(Json c) async {
    final ok = await confirmAction(
      context,
      title: 'Remove ${c.str('name')}?',
      body: 'Eduxal stops serving it. Only a country no school or curriculum uses can be removed.',
      action: 'Remove country',
      run: () => api.removeCountry(c.str('code')),
    );
    if (!ok) return;
    toast('${c.str('name')} removed');
    _reload();
  }

  Future<void> _edit(Json c) => openForm(
    context,
    title: 'Edit ${c.str('name')}',
    submit: 'Update',
    fields: _fields(c),
    onSubmit: (v) async {
      await api.updateCountry(c.str('code'), {
        'name': v.text('name'),
        'currency': v.text('currency')?.toUpperCase(),
        'timezone': v.text('timezone'),
        'prefix': v.text('prefix'),
      });
      toast('Country updated');
      _reload();
    },
  );

  @override
  Widget build(BuildContext context) {
    final list = _list;
    final canEdit = session.canAny('countries', 'edit');
    return PageScroll(
      onRefresh: _load,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHead(
            title: 'Countries',
            sub: list == null ? 'Loading…' : '${n(list.length)} countries served',
            actions: [if (session.canAny('countries', 'add')) Tip(icon: LucideIcons.globePlus, label: 'Add a country', primary: true, onPressed: _add)],
          ),
          if (_error != null)
            ErrorState(error: _error, retry: _load)
          else if (list == null)
            const Skeleton(rows: 6, height: 44)
          else if (list.isEmpty)
            const EmptyState(icon: Icons.public, title: 'No countries')
          else
            Container(
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: Ex.line)),
              ),
              child: Column(
                children: [
                  for (final c in list)
                    _CountryRow(c: c, counted: _counted, onEdit: canEdit ? _edit : null, onRemove: session.canAny('countries', 'remove') ? _remove : null),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// One country, as the web's row: flag, name and code, "+254 · KES · Africa/Nairobi", counts, edit.
class _CountryRow extends StatelessWidget {
  const _CountryRow({required this.c, required this.counted, required this.onEdit, this.onRemove});
  final Json c;
  final bool counted;
  final void Function(Json c)? onEdit, onRemove;

  @override
  Widget build(BuildContext context) {
    // The web hides the counts under 760 px.
    final showCounts = counted && MediaQuery.sizeOf(context).width >= 760;
    return Container(
      constraints: const BoxConstraints(minHeight: 64),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Ex.line2)),
      ),
      child: Row(
        children: [
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: Ex.line),
            ),
            child: Flag(c.str('code'), width: 32, height: 24, radius: 4),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  style: const TextStyle(height: 1.3),
                  TextSpan(
                    children: [
                      TextSpan(
                        text: c.str('name'),
                        style: Ex.text(size: 15, weight: FontWeight.w600),
                      ),
                      TextSpan(
                        text: ' ${c.str('code')}',
                        style: Ex.text(size: 13, weight: FontWeight.w600, color: Ex.muted),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 1),
                Text('${c.str('prefix')} · ${c.str('currency')} · ${c.str('timezone')}', style: Ex.text(size: 13, color: Ex.muted, height: 1.3)),
              ],
            ),
          ),
          if (showCounts) ...[
            const SizedBox(width: 14),
            Text(
              '${n(c.i('schools'))} ${c.i('schools') == 1 ? 'school' : 'schools'} · ${n(c.i('curriculums'))} ${c.i('curriculums') == 1 ? 'curriculum' : 'curriculums'}',
              style: Ex.text(size: 13, color: Ex.muted),
            ),
          ],
          if (onEdit != null || onRemove != null) ...[
            const SizedBox(width: 14),
            TipGroup(
              keep: 1,
              spacing: 6,
              tips: [
                if (onEdit != null) Tip(icon: Icons.edit_outlined, size: 16, label: 'Edit ${c.str('name')}', onPressed: () => onEdit!(c)),
                if (onRemove != null) Tip(icon: LucideIcons.trash2, size: 16, danger: true, label: 'Remove ${c.str('name')}', onPressed: () => onRemove!(c)),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

// ---------- Add a country ----------

/// Every country and territory (ISO 3166-1, plus Kosovo) and partly recognised states: {code, name, currency, timezone, prefix, partial?}.
Future<List<Json>>? _world;
Future<List<Json>> _loadWorld() =>
    _world ??= rootBundle.loadString('assets/world.json').then((t) => [for (final c in jsonDecode(t) as List) (c as Map).cast<String, dynamic>()]);

/// Pick from every country (and partly recognised state) not served yet. One tap adds it with its
/// calling code, currency and capital's time zone; Edit changes any of them later.
class _AddCountry extends StatefulWidget {
  const _AddCountry({required this.served, required this.onAdded});
  final List<String> served;
  final VoidCallback onAdded;
  @override
  State<_AddCountry> createState() => _AddCountryState();
}

class _AddCountryState extends State<_AddCountry> {
  final _world = _loadWorld();
  String _q = '';
  String? _busy;
  final _added = <String>[];

  List<Json> _shown(List<Json> world) {
    final t = _q.trim().toLowerCase();
    final taken = {...widget.served, ..._added};
    final prefix = t.replaceFirst(RegExp(r'^\+?'), '+');
    return world
        .where((c) => !taken.contains(c.str('code')))
        .where((c) => t.isEmpty || c.str('name').toLowerCase().contains(t) || c.str('code').toLowerCase() == t || c.str('prefix').contains(prefix))
        .toList();
  }

  Future<void> _pick(Json c) async {
    if (_busy != null) return;
    setState(() => _busy = c.str('code'));
    try {
      await api.addCountry({
        'code': c.str('code'),
        'name': c.str('name'),
        'currency': c.str('currency'),
        'timezone': c.str('timezone'),
        'prefix': c.str('prefix'),
      });
      _added.add(c.str('code'));
      toast('${c.str('name')} added');
      widget.onAdded();
    } catch (e) {
      toastError(e);
    }
    if (mounted) setState(() => _busy = null);
  }

  @override
  Widget build(BuildContext context) {
    final height = (MediaQuery.sizeOf(context).height - 48).clamp(200.0, 640.0);
    return SizedBox(
      height: height,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 18, 22, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(child: Text('Add a country', style: Ex.heading(size: 19))),
                IconButton(tooltip: 'Close', onPressed: () => Navigator.of(context).pop(), icon: const Icon(Icons.close)),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'People with phone numbers from it can then sign in, and curriculums can be offered there.',
              style: Ex.text(size: 14, color: Ex.muted, height: 1.45),
            ),
            const SizedBox(height: 12),
            Semantics(
              label: 'Find a country',
              child: TextField(
                autofocus: isWide(context),
                decoration: searchDecoration('Find a country or calling code'),
                onChanged: (v) => setState(() => _q = v),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: FutureBuilder<List<Json>>(
                future: _world,
                builder: (c, s) {
                  if (s.hasError) return ErrorState(error: s.error);
                  final world = s.data;
                  if (world == null) return const Skeleton(rows: 6, height: 44);
                  final shown = _shown(world);
                  if (shown.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                      child: Text('No country matches.', style: Ex.mutedSmall),
                    );
                  }
                  return ListView.builder(
                    padding: const EdgeInsets.only(bottom: 12),
                    itemCount: shown.length,
                    itemBuilder: (c, i) => _PickRow(c: shown[i], busy: _busy, onTap: _pick),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A country to add: flag, name (and "partly recognised"), "+254 · KES · Africa/Nairobi", a plus.
class _PickRow extends StatelessWidget {
  const _PickRow({required this.c, required this.busy, required this.onTap});
  final Json c;
  final String? busy;
  final ValueChanged<Json> onTap;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Add ${c.str('name')}',
    excludeSemantics: true,
    child: Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        hoverColor: Ex.paper2,
        onTap: busy != null ? null : () => onTap(c),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(3),
                  border: Border.all(color: Ex.line),
                ),
                child: Flag(c.str('code'), width: 27, height: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(c.str('name'), style: Ex.text(size: 15, weight: FontWeight.w600)),
                        if (c.b('partial')) const ToneChip('partly recognised'),
                      ],
                    ),
                    Text('${c.str('prefix')} · ${c.str('currency')} · ${c.str('timezone')}', style: Ex.mutedSmall),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              if (busy == c.str('code')) Text('Adding…', style: Ex.mutedSmall) else const Icon(LucideIcons.plus, size: 18),
            ],
          ),
        ),
      ),
    ),
  );
}

// ---------- flags and the calling-code picker ----------

/// A country's flag (an image, so it looks the same on every platform); a grey box when unknown.
class Flag extends StatelessWidget {
  const Flag(this.code, {super.key, this.width = 26, this.height = 18, this.radius = 3});
  final String code;
  final double width;
  final double height;
  final double radius;
  @override
  Widget build(BuildContext context) => CountryFlag.fromCountryCode(
    code,
    theme: ImageTheme(width: width, height: height, shape: RoundedRectangle(radius)),
    fallback: Container(
      width: width,
      height: height,
      decoration: BoxDecoration(color: Ex.paper3, borderRadius: BorderRadius.circular(radius)),
    ),
  );
}

/// A flag + "+254" button that opens a searchable list of countries (by name, calling code or code).
class CountryPicker extends StatelessWidget {
  const CountryPicker({super.key, required this.countries, required this.value, required this.onChanged, this.busy = false});
  final List<Json> countries;
  final String value;
  final ValueChanged<String> onChanged;
  final bool busy;

  Json? get _current => countries.where((c) => c['code'] == value).firstOrNull ?? countries.firstOrNull;

  Future<void> _pick(BuildContext context) async {
    final body = _PickerList(countries: countries, value: value);
    final code = isWide(context)
        ? await showDialog<String>(
            context: context,
            builder: (_) => Dialog(
              child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 420, maxHeight: 520), child: body),
            ),
          )
        : await showModalBottomSheet<String>(
            context: context,
            useRootNavigator: true,
            isScrollControlled: true,
            useSafeArea: true,
            builder: (c) => KeyboardSheet(fraction: 0.75, child: body),
          );
    if (code != null) onChanged(code);
  }

  @override
  Widget build(BuildContext context) {
    final c = _current;
    return Semantics(
      button: true,
      label: c == null ? 'Country' : 'Country: ${c.str('name')} ${c.str('prefix')}',
      child: Tooltip(
        message: c?.str('name') ?? 'Country',
        child: OutlinedButton(
          onPressed: busy || countries.isEmpty ? null : () => _pick(context),
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (c != null) ...[Flag(c.str('code'), width: 22, height: 15), const SizedBox(width: 8), Text(c.str('prefix'))],
              const SizedBox(width: 4),
              const Icon(Icons.expand_more, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}

class _PickerList extends StatefulWidget {
  const _PickerList({required this.countries, required this.value});
  final List<Json> countries;
  final String value;
  @override
  State<_PickerList> createState() => _PickerListState();
}

class _PickerListState extends State<_PickerList> {
  String _q = '';

  List<Json> get _shown {
    final s = _q.trim().toLowerCase().replaceFirst(RegExp(r'^\+'), '');
    if (s.isEmpty) return widget.countries;
    return widget.countries
        .where((c) => c.str('name').toLowerCase().contains(s) || c.str('prefix').replaceAll('+', '').startsWith(s) || c.str('code').toLowerCase() == s)
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final shown = _shown;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.countries.length > 6)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: TextField(
              autofocus: isWide(context),
              decoration: searchDecoration('Search'),
              onChanged: (v) => setState(() => _q = v),
              onSubmitted: (_) {
                if (shown.isNotEmpty) Navigator.of(context).pop(shown.first.str('code'));
              },
            ),
          ),
        Flexible(
          child: shown.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text('No match', style: Ex.mutedSmall),
                )
              : ListView(
                  shrinkWrap: true,
                  children: [
                    for (final c in shown)
                      ListTile(
                        selected: c['code'] == widget.value,
                        selectedTileColor: Ex.tealSoft,
                        leading: Flag(c.str('code')),
                        title: Text(c.str('name')),
                        trailing: Text(c.str('prefix'), style: Ex.mutedSmall),
                        onTap: () => Navigator.of(context).pop(c.str('code')),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}
