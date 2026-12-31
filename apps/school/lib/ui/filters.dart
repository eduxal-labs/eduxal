// Filters for lists that can grow. Hidden until the filter icon (at the far right of the tabs row, before the +) is pressed. Open they are
// a compact row of selects on wide screens and a sheet on phones. A dot or a count on the icon says filters are on; chosen filters show
// as small removable chips; "Clear" removes them all; they last while the app is open. A filter's choices are real values only (never an
// empty string): "any" is the absence of a choice. Search stays where it is and combines with the filters; lists apply [FilterState] in SQL.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;

import 'kit.dart';
import 'select_field.dart';

/// One filter of a list: what it is called and the values it can take (value, words). Values are never empty strings.
class FilterSpec {
  const FilterSpec(this.key, this.label, this.options)
    : assert(key != '');
  final String key;
  final String label;
  final List<(String, String)> options;

  /// The words of a value, or the value itself when it is no longer among the options.
  String words(String value) {
    for (final (v, w) in options) {
      if (v == value) return w;
    }
    return value;
  }
}

final _kept = <String, FilterState>{};

/// What is chosen in one list's filters, kept while the app is open (by the list's [id]).
class FilterState extends ChangeNotifier {
  FilterState._(this.id);
  final String id;

  /// The filters of the list [id]: the same object every time, so a list opened again finds them as they were.
  factory FilterState.of(String id) => _kept.putIfAbsent(id, () => FilterState._(id));

  /// Forgets everything chosen.
  static void forgetAll() {
    for (final s in _kept.values) {
      s._values.clear();
      s._open = false;
    }
    _kept.clear();
  }

  static String? _school;

  /// Another school is open now: what was chosen in the last one (its classes, its teachers ...) means nothing here and is forgotten.
  static void inSchool(String id) {
    if (_school == id) return;
    _school = id;
    forgetAll();
  }

  final _values = <String, String>{};
  bool _open = false;

  /// The panel (the row of selects) is open.
  bool get open => _open;
  set open(bool v) {
    if (v == _open) return;
    _open = v;
    notifyListeners();
  }

  String? operator [](String key) => _values[key];
  int get count => _values.length;
  bool get on => _values.isNotEmpty;
  Map<String, String> get values => Map.unmodifiable(_values);

  void set(String key, String? value) {
    if (value == null || value.isEmpty) {
      if (_values.remove(key) == null) return;
    } else {
      if (_values[key] == value) return;
      _values[key] = value;
    }
    notifyListeners();
  }

  void clear() {
    if (_values.isEmpty) return;
    _values.clear();
    notifyListeners();
  }
}

/// The filter icon button with a count on it while filters are on. On wide screens it opens and closes the row of selects; on phones it
/// opens the sheet.
class FilterButton extends StatelessWidget {
  const FilterButton({super.key, required this.state, required this.specs});
  final FilterState state;
  final List<FilterSpec> specs;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: state,
    builder: (context, _) => Stack(
      clipBehavior: Clip.none,
      children: [
        Tip(
          icon: LucideIcons.listFilter,
          label: state.on ? 'Filters (${state.count} on)' : 'Filter',
          hint: 'Filter',
          onPressed: () => isWide(context) ? state.open = !state.open : openFilterSheet(context, state, specs),
        ),
        if (state.on)
          Positioned(
            right: -2,
            top: -2,
            child: Container(
              constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
              padding: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(color: Ex.teal, borderRadius: BorderRadius.circular(Rad.badge), border: Border.all(color: Ex.white, width: 1.5)),
              child: Text('${state.count}', textAlign: TextAlign.center, style: Ex.text(size: 10.5, weight: FontWeight.w700, color: Ex.white)),
            ),
          ),
      ],
    ),
  );
}

/// What sits under the tabs row on wide screens: the row of selects while the panel is open, and the chips of what is chosen. On phones
/// only the chips (the selects are in the sheet).
class FilterPanel extends StatelessWidget {
  const FilterPanel({super.key, required this.state, required this.specs});
  final FilterState state;
  final List<FilterSpec> specs;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: state,
    builder: (context, _) {
      final wide = isWide(context);
      final chips = [
        for (final s in specs)
          if (state[s.key] != null) _Chip(text: '${s.label}: ${s.words(state[s.key]!)}', onRemove: () => state.set(s.key, null)),
      ];
      final showRow = wide && state.open;
      if (!showRow && chips.isEmpty) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (showRow)
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [for (final s in specs) SizedBox(width: 190, child: _Dropdown(spec: s, state: state))],
              ),
            if (chips.isNotEmpty) ...[
              if (showRow) const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [...chips, TextButton(onPressed: state.clear, child: const Text('Clear'))],
              ),
            ],
          ],
        ),
      );
    },
  );
}

class _Chip extends StatelessWidget {
  const _Chip({required this.text, required this.onRemove});
  final String text;
  final VoidCallback onRemove;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.only(left: 10, right: 2),
    decoration: BoxDecoration(color: Ex.tealSoft, borderRadius: BorderRadius.circular(Rad.chip)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: Ex.text(size: 12.5, weight: FontWeight.w600, color: Ex.tealInk))),
        IconButton(
          tooltip: 'Remove',
          visualDensity: VisualDensity.compact,
          constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
          padding: EdgeInsets.zero,
          icon: const Icon(LucideIcons.x, size: 14, color: Ex.tealInk),
          onPressed: onRemove,
        ),
      ],
    ),
  );
}

class _Dropdown extends StatelessWidget {
  const _Dropdown({required this.spec, required this.state});
  final FilterSpec spec;
  final FilterState state;
  @override
  Widget build(BuildContext context) => SelectField<String>(
    label: spec.label,
    value: state[spec.key],
    choices: [for (final (v, w) in spec.options) SelectChoice(v, w)],
    clearLabel: 'Any',
    onChanged: (v) => state.set(spec.key, v),
  );
}

/// The phone's filters: one select for each, and Clear.
Future<bool?> openFilterSheet(BuildContext context, FilterState state, List<FilterSpec> specs) => openSheet<bool>(
  context,
  title: 'Filter',
  action: 'Done',
  onAction: (_) async => true,
  builder: (c) => ListenableBuilder(
    listenable: state,
    builder: (c, _) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final s in specs) ...[Padding(padding: const EdgeInsets.only(top: 6, bottom: 6), child: _Dropdown(spec: s, state: state))],
        if (state.on) Align(alignment: Alignment.centerLeft, child: TextButton(onPressed: state.clear, child: const Text('Clear'))),
      ],
    ),
  ),
);

/// What an empty list says when filters are on: it is the filters that hide everything, and one press removes them.
class FilterEmpty extends StatelessWidget {
  const FilterEmpty({super.key, required this.state, this.what = 'rows'});
  final FilterState state;
  final String what;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
    child: Column(
      children: [
        Text('No $what match the filters.', textAlign: TextAlign.center, style: Ex.text(size: 15, color: kMuted)),
        const SizedBox(height: 8),
        TextButton(onPressed: state.clear, child: const Text('Clear filters')),
      ],
    ),
  );
}

/// SQL for a list's filters: `where` adds one condition for each filter that is on, from [conditions] (a filter key → the SQL and its
/// parameter for a chosen value). Filters with no condition here are ignored, so a list says only what it filters.
({String sql, List<Object?> args}) filterSql(FilterState state, Map<String, (String, List<Object?>) Function(String value)> conditions) {
  final parts = <String>[];
  final args = <Object?>[];
  for (final e in state.values.entries) {
    final c = conditions[e.key];
    if (c == null) continue;
    final (sql, a) = c(e.value);
    parts.add('($sql)');
    args.addAll(a);
  }
  return (sql: parts.join(' AND '), args: args);
}
