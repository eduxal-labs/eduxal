// One list that can be searched, filtered and acted on in bulk, put together from the shared pieces (filters.dart, selection.dart): a top row
// with the search box and the filter button (replaced by the selection bar while something is selected), the filter panel and chips, the rows,
// and an empty state that says when it is the filters that hide everything. Every list of the app uses it, so they all behave alike.
//
// Where a page has a tabs row (a PageChrome above), the filter button and the selection bar go THERE (far right, before the +; the bar takes
// the place of the tabs); anywhere else they sit in the list's own top row beside the search box.

import 'dart:async' show scheduleMicrotask;

import 'package:eduxal_core/eduxal_core.dart' show isWide;
import 'package:material_ui/material_ui.dart' hide Icons;

import 'filters.dart';
import 'kit.dart';
import 'selection.dart';
import 'tabs_row.dart';

/// What a page with a tabs row offers what is inside it: a place for the filter button, for the add button and small tools, and for the
/// selection bar in place of the tabs. Each slot belongs to the widget that filled it (a list, or a list page), so one leaving clears only its own.
class PageChrome extends ChangeNotifier {
  Widget? _filter;
  SelectionController? _selection;
  Widget Function(BuildContext)? _bar;
  Object? _listOwner;
  // What each owner gave: the newest owner (the page that came last) is the one shown, so a page that is fading out and still builds cannot
  // take the button from the one that replaced it.
  final _adds = <Object, ({int seq, AddAction? add, List<Widget> tools})>{};
  int _seq = 0;
  bool _dead = false;

  /// A slot given up while the tree is being taken down changes the row afterwards, not in the middle of it.
  void _later() => scheduleMicrotask(() {
    if (!_dead) notifyListeners();
  });

  @override
  void dispose() {
    _dead = true;
    super.dispose();
  }

  Widget? get filter => _filter;
  SelectionController? get selection => _selection;
  ({int seq, AddAction? add, List<Widget> tools})? get _newest => _adds.values.isEmpty ? null : _adds.values.reduce((a, b) => a.seq >= b.seq ? a : b);
  AddAction? get add => _newest?.add;
  List<Widget> get tools => _newest?.tools ?? const [];

  /// The selection bar (when something is selected), else null.
  Widget? bar(BuildContext context) => (_selection?.active ?? false) && _bar != null ? _bar!(context) : null;

  void register(Object owner, {Widget? filter, SelectionController? selection, Widget Function(BuildContext)? bar}) {
    _listOwner = owner;
    _filter = filter;
    _selection = selection;
    _bar = bar;
    notifyListeners();
  }

  void unregister(Object owner) {
    if (_listOwner != owner) return;
    _listOwner = null;
    _filter = null;
    _selection = null;
    _bar = null;
    _later();
  }

  void registerAdd(Object owner, {AddAction? add, List<Widget> tools = const []}) {
    _adds[owner] = (seq: _adds[owner]?.seq ?? ++_seq, add: add, tools: tools);
    notifyListeners();
  }

  void unregisterAdd(Object owner) {
    if (_adds.remove(owner) == null) return;
    _later();
  }
}

class ChromeScope extends InheritedWidget {
  const ChromeScope({super.key, required this.chrome, required super.child});

  /// Null: a page that holds several lists keeps each one's filter button and selection bar with its own list.
  final PageChrome? chrome;
  static PageChrome? maybeOf(BuildContext context) => context.getInheritedWidgetOfExactType<ChromeScope>()?.chrome;
  @override
  bool updateShouldNotify(ChromeScope old) => old.chrome != chrome;
}

/// Inside this the lists keep their filter button and selection bar to themselves (a page with more than one list).
class NoChrome extends StatelessWidget {
  const NoChrome({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => ChromeScope(chrome: null, child: child);
}

/// A page with a tabs row owns one [PageChrome] and gives it to what is inside; [row] builds the tabs row from what the list registered.
class ChromeHost extends StatefulWidget {
  const ChromeHost({super.key, required this.builder});
  final Widget Function(BuildContext context, PageChrome chrome) builder;
  @override
  State<ChromeHost> createState() => _ChromeHostState();
}

class _ChromeHostState extends State<ChromeHost> {
  final _chrome = PageChrome();
  @override
  void dispose() {
    _chrome.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ChromeScope(chrome: _chrome, child: Builder(builder: (c) => widget.builder(c, _chrome)));
}

/// The tabs row of a page, following what the list inside registered: the filter button in its slot, and while something is selected the
/// selection bar instead of [row]. [row] gets the chrome: its filter button, tools and add button go in the row.
class ChromeRow extends StatelessWidget {
  const ChromeRow({super.key, required this.chrome, required this.row, this.barPadding = EdgeInsets.zero});
  final PageChrome chrome;

  /// Room around the selection bar (the row has its own, as the tabs row does).
  final EdgeInsetsGeometry barPadding;
  final Widget Function(BuildContext context, PageChrome chrome) row;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: chrome,
    builder: (context, _) {
      final sel = chrome.selection;
      return ListenableBuilder(
        listenable: sel ?? chrome,
        builder: (context, _) => AnimatedSwitcher(
          duration: const Duration(milliseconds: 160),
          child: switch (chrome.bar(context)) {
            final bar? => Padding(key: const ValueKey('bar'), padding: barPadding, child: bar),
            _ => KeyedSubtree(key: const ValueKey('row'), child: row(context, chrome)),
          },
        ),
      );
    },
  );
}

/// A searchable, filterable list with bulk actions. [rowsFor] gives the rows that match the search and the filters now (the page applies
/// them, in SQL or in memory); [builder] draws them, wrapping each row's [Item] in a [SelectableItem] with the key [keyOf] says.
final _noFilters = FilterState.of('(none)');

class ManagedList<T> extends StatefulWidget {
  const ManagedList({
    super.key,
    required this.id,
    required this.rowsFor,
    required this.keyOf,
    required this.builder,
    this.specs = const [],
    this.actions = const [],
    this.search,
    this.what = 'rows',
    this.empty,
    this.leading,
  });

  /// Names the list for what is remembered of its filters while the app is open.
  final String id;
  final List<T> Function(FilterState filters) rowsFor;
  final Object Function(T row) keyOf;
  final Widget Function(BuildContext context, List<T> rows, SelectionController selection) builder;
  final List<FilterSpec> specs;
  final List<BulkAction<T>> actions;

  /// The search box, on the left of the top row.
  final Widget? search;

  /// What the rows are called ("students"), for "No students match the filters".
  final String what;

  /// Shown when there are no rows and no filter is on (the page's own empty state).
  final Widget? empty;

  /// Something above the rows, in the same column (a short note).
  final Widget? leading;

  @override
  State<ManagedList<T>> createState() => _ManagedListState<T>();
}

class _ManagedListState<T> extends State<ManagedList<T>> {
  final _selection = SelectionController();
  late FilterState _filters = FilterState.of(widget.id);
  PageChrome? _chrome;
  List<T> _rows = const [];
  int _all = 0;

  @override
  void didUpdateWidget(covariant ManagedList<T> old) {
    super.didUpdateWidget(old);
    if (old.id != widget.id) _filters = FilterState.of(widget.id);
  }

  @override
  void dispose() {
    _chrome?.unregister(this);
    _selection.dispose();
    super.dispose();
  }

  List<T> _chosen() => [for (final r in _rows) if (_selection.contains(widget.keyOf(r))) r];

  Widget _bar(BuildContext context) => SelectionBar<T>(key: const ValueKey('selection'), controller: _selection, actions: widget.actions, rows: _chosen);

  /// A filter button only where there is something to filter: three rows or more, or a filter already on (to take it off).
  Widget? _filterButton() => widget.specs.isEmpty || (_all < 3 && !_filters.on) ? null : FilterButton(state: _filters, specs: widget.specs);

  @override
  Widget build(BuildContext context) {
    // a list with nothing to do to several rows has no selection (SelectableItem is then the plain row)
    if (widget.actions.isEmpty) return _content(context, _selection);
    return SelectionHost(controller: _selection, builder: _content);
  }

  Widget _content(BuildContext context, SelectionController sel) => ListenableBuilder(
      listenable: _filters,
      builder: (context, _) {
        _rows = widget.rowsFor(_filters);
        _all = _filters.on ? widget.rowsFor(_noFilters).length : _rows.length;
        sel.visible = [for (final r in _rows) widget.keyOf(r)];
        sel.keepOnly(sel.visible);
        final chrome = ChromeScope.maybeOf(context);
        if (chrome != _chrome) {
          _chrome?.unregister(this);
          _chrome = chrome;
        }
        if (chrome != null) {
          final filter = _filterButton();
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && _chrome == chrome) chrome.register(this, filter: filter, selection: _selection, bar: widget.actions.isEmpty ? null : _bar);
          });
        }
        final filtered = _filters.on;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (chrome == null) _inlineTop(context),
            if (chrome != null && widget.search != null) Padding(padding: const EdgeInsets.only(top: 8), child: widget.search!),
            if (widget.specs.isNotEmpty) FilterPanel(state: _filters, specs: widget.specs),
            if (widget.leading != null) widget.leading!,
            if (_rows.isEmpty && filtered)
              FilterEmpty(state: _filters, what: widget.what)
            else if (_rows.isEmpty && widget.empty != null)
              widget.empty!
            else
              widget.builder(context, _rows, sel),
          ],
        );
      },
    );

  /// The list's own top row: search, then the filter button; the selection bar takes its place while something is selected.
  Widget _inlineTop(BuildContext context) {
    final filter = _filterButton();
    if (widget.search == null && filter == null && widget.actions.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: ListenableBuilder(
        listenable: _selection,
        builder: (context, _) => AnimatedSwitcher(
          duration: const Duration(milliseconds: 160),
          child: _selection.active && widget.actions.isNotEmpty
              ? _bar(context)
              : Row(
                  key: const ValueKey('row'),
                  children: [
                    Expanded(child: widget.search ?? const SizedBox.shrink()),
                    if (filter != null) ...[const SizedBox(width: 8), filter],
                  ],
                ),
        ),
      ),
    );
  }
}

/// A list page's top: the tabs row (tabs, tools, the filter button the list inside registered, the add button) with the list under it. On
/// phones without tabs the filter button stays beside the search box inside the list, and the add button is the page's floating one.
/// A page without tabs of its own, inside a menu that has a tabs row (a [PageChrome] above), puts its tools and add button in THAT row.
class ListPage extends StatefulWidget {
  const ListPage({super.key, this.tabs, this.tools = const [], this.add, this.addIsTab = false, required this.child, this.gap = 14});
  final Widget? tabs;
  final List<Widget> tools;
  final AddAction? add;
  final bool addIsTab;
  final double gap;
  final Widget child;

  @override
  State<ListPage> createState() => _ListPageState();
}

class _ListPageState extends State<ListPage> {
  PageChrome? _parent;

  @override
  void dispose() {
    _parent?.unregisterAdd(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    // Inside a page that has a tabs row of its own (a menu's page), a list without tabs gives its add button and tools to THAT row. On a phone
    // any list there gives its add button to the page, which draws it as its floating + (unless a tabs row of the list's own has room: addIsTab).
    final outer = ChromeScope.maybeOf(context);
    final want = wide ? (widget.tabs == null ? outer : null) : (widget.add != null && !widget.addIsTab ? outer : null);
    if (want != _parent) {
      _parent?.unregisterAdd(this);
      _parent = want;
    }
    if (want != null) {
      final add = widget.add, tools = wide ? widget.tools : const <Widget>[];
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _parent == want) want.registerAdd(this, add: add, tools: tools);
      });
    }
    // where the add button is drawn: in the tabs row (own row, or the page's), or as the page's floating +
    final shown = widget.add == null ? null : (wide ? (widget.tabs != null || want != null) : (want != null || (widget.tabs != null && widget.addIsTab))) ? widget.add!.tooltip : null;
    if (widget.tabs == null && (!wide || want != null)) return AddShown(tooltip: shown, child: widget.child);
    return ChromeHost(
      builder: (context, chrome) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ChromeRow(chrome: chrome, row: (c, ch) => TabsRow(tabs: widget.tabs, tools: widget.tools, filter: ch.filter, add: widget.add, addIsTab: widget.addIsTab)),
          SizedBox(height: widget.gap),
          AddShown(tooltip: shown, child: widget.child),
        ],
      ),
    );
  }
}
