// Small pieces shared by the Schools, Users, Tickets, Testimonials and Countries pages:
// query-string helpers, a debounced search box, compact select filters, "Show more" paging,
// and a detail panel kept in step with the route's :id.

import 'dart:async';

import 'package:eduxal_core/eduxal_core.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import '../nav.dart';
import 'staff_shared.dart' show showSheet;

/// `path` with the current query, after applying `changes` (null or '' removes a key).
String withQuery(String path, Map<String, String> query, [Map<String, String?> changes = const {}]) {
  final q = {...query};
  changes.forEach((k, v) => v == null || v.isEmpty ? q.remove(k) : q[k] = v);
  return Uri(path: path, queryParameters: q.isEmpty ? null : q).toString();
}

/// A whole page that scrolls, with pull-to-refresh.
class PageScroll extends StatelessWidget {
  const PageScroll({super.key, required this.child, this.onRefresh});
  final Widget child;
  final Future<void> Function()? onRefresh;
  @override
  Widget build(BuildContext context) {
    final list = ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [PageBody(child: child)],
    );
    return onRefresh == null ? list : RefreshIndicator(onRefresh: onRefresh!, child: list);
  }
}

/// A search box that reports the trimmed text 300 ms after typing stops.
class SearchField extends StatefulWidget {
  const SearchField({super.key, required this.initial, required this.hint, required this.onSearch, this.width = 460});
  final String initial;
  final String hint;
  final ValueChanged<String> onSearch;
  final double width;
  @override
  State<SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<SearchField> {
  late final _c = TextEditingController(text: widget.initial);
  Timer? _t;

  @override
  void dispose() {
    _t?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final field = TextField(
      controller: _c,
      textInputAction: TextInputAction.search,
      decoration: searchDecoration(
        widget.hint,
        suffix: _c.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'Clear search',
                icon: const Icon(Icons.close, size: 18),
                onPressed: () {
                  _c.clear();
                  setState(() {});
                  widget.onSearch('');
                },
              ),
      ),
      onChanged: (v) {
        setState(() {});
        _t?.cancel();
        _t = Timer(const Duration(milliseconds: 300), () => widget.onSearch(v.trim()));
      },
      onSubmitted: (v) {
        _t?.cancel();
        widget.onSearch(v.trim());
      },
    );
    return isWide(context) ? SizedBox(width: widget.width, child: field) : field;
  }
}

/// A compact dropdown filter; '' is the "any" value.
class SelectFilter extends StatelessWidget {
  const SelectFilter({super.key, required this.label, required this.value, required this.options, required this.onChanged, this.expand = false});
  final String label;

  /// Fill the width given (only inside a bounded parent, e.g. Expanded).
  final bool expand;
  final String value;
  final List<(String, String)> options;
  final ValueChanged<String> onChanged;
  @override
  Widget build(BuildContext context) {
    final v = options.any((o) => o.$1 == value) ? value : (options.isEmpty ? null : options.first.$1);
    return Semantics(
      label: label,
      child: Container(
        height: 42,
        constraints: const BoxConstraints(minWidth: 150),
        padding: const EdgeInsets.only(left: 12, right: 8),
        decoration: BoxDecoration(
          color: Ex.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Ex.line3),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            value: v,
            isDense: true,
            isExpanded: expand,
            borderRadius: BorderRadius.circular(12),
            dropdownColor: Ex.white,
            style: Ex.text(size: 15),
            icon: const Icon(Icons.expand_more, size: 18, color: Ex.muted),
            items: [
              for (final o in options)
                DropdownMenuItem(
                  value: o.$1,
                  child: Text(o.$2, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (x) => onChanged(x ?? ''),
          ),
        ),
      ),
    );
  }
}

/// The row under the tabs (Geek, Dec 20): the search, and a filter icon at its right that opens the filters
/// ([SelectFilter]s are not shown as dropdowns any more). A dot on the icon tells that a filter is on.
class FilterBar extends StatelessWidget {
  const FilterBar({super.key, required this.children, this.tabs});
  final List<Widget> children;

  /// The page's tabs. With no search field, the filter icon sits on the tabs' line at the right (tabs squeeze,
  /// then scroll) instead of alone on a line of its own (Geek, Dec 25: never a line holding only an icon).
  final Widget? tabs;
  @override
  Widget build(BuildContext context) {
    final filters = children.whereType<SelectFilter>().toList();
    final search = children.whereType<SearchField>().firstOrNull;
    final rest = [
      for (final c in children)
        if (c is! SelectFilter && c != search) c,
    ];
    final button = filters.isEmpty ? null : FilterButton(filters: filters);
    final wide = isWide(context);
    if (tabs != null && search == null && rest.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          children: [
            if (wide) Flexible(child: tabs!) else Expanded(child: tabs!),
            if (button != null) ...[const SizedBox(width: 8), button],
          ],
        ),
      );
    }
    final lead = tabs == null ? const <Widget>[] : [tabs!];
    if (wide) {
      // Desktop: the search, the filter icon, then the filters that are on as chips that clear them (as the web).
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ...lead,
          Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 8),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (search != null) SizedBox(width: search.width, child: search),
                ?button,
                ...rest,
                for (final f in filters.where(FilterButton._on))
                  InputChip(
                    label: Text('${f.label}: ${f.options.firstWhere((o) => o.$1 == f.value).$2}'),
                    labelStyle: Ex.text(size: 13, weight: FontWeight.w600),
                    onDeleted: () => f.onChanged(f.options.first.$1),
                    deleteButtonTooltipMessage: 'Clear ${f.label.toLowerCase()}',
                    backgroundColor: Ex.white,
                    side: const BorderSide(color: Ex.line3),
                    shape: const StadiumBorder(),
                  ),
              ],
            ),
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ...lead,
        Padding(
          padding: const EdgeInsets.only(top: 12, bottom: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (search != null) Expanded(child: search) else const Spacer(),
                  if (button != null) ...[const SizedBox(width: 8), button],
                ],
              ),
              if (rest.isNotEmpty) ...[const SizedBox(height: 10), Wrap(spacing: 10, runSpacing: 10, children: rest)],
            ],
          ),
        ),
      ],
    );
  }
}

/// A filter icon button that opens the filters; marked when any filter is set.
class FilterButton extends StatelessWidget {
  const FilterButton({super.key, required this.filters});
  final List<SelectFilter> filters;

  static bool _on(SelectFilter f) => f.options.isNotEmpty && f.value != f.options.first.$1 && f.options.any((o) => o.$1 == f.value);

  @override
  Widget build(BuildContext context) {
    final count = filters.where(_on).length;
    return Tooltip(
      message: count == 0 ? 'Filter' : 'Filter ($count on)',
      child: Material(
        color: count == 0 ? Ex.white : Ex.ink,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: count == 0 ? Ex.line3 : Ex.ink),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => showSheet<void>(context, (c) => _FilterSheet(filters: filters), maxWidth: 440),
          child: SizedBox(
            width: 46,
            height: 46,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Icon(LucideIcons.listFilter, size: 20, color: count == 0 ? Ex.ink : Colors.white),
                if (count > 0)
                  Positioned(
                    right: 7,
                    top: 7,
                    child: Container(
                      width: 15,
                      height: 15,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(color: Ex.teal, shape: BoxShape.circle),
                      child: Text(
                        '$count',
                        style: Ex.text(size: 10, weight: FontWeight.w700, color: Ex.ink),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The filters, one row each with its current value; a tap lists that filter's values.
class _FilterSheet extends StatefulWidget {
  const _FilterSheet({required this.filters});
  final List<SelectFilter> filters;
  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late final Map<int, String> _values = {for (final (i, f) in widget.filters.indexed) i: f.value};
  int? _open;

  void _pick(int i, String v) {
    setState(() {
      _values[i] = v;
      _open = null;
    });
    widget.filters[i].onChanged(v);
  }

  String _label(int i) {
    final f = widget.filters[i];
    return f.options.where((o) => o.$1 == _values[i]).map((o) => o.$2).firstOrNull ?? (f.options.isEmpty ? '' : f.options.first.$2);
  }

  bool _set(int i) {
    final f = widget.filters[i];
    return f.options.isNotEmpty && _values[i] != f.options.first.$1 && f.options.any((o) => o.$1 == _values[i]);
  }

  @override
  Widget build(BuildContext context) {
    final open = _open;
    final any = [for (var i = 0; i < widget.filters.length; i++) _set(i)].any((x) => x);
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                if (open != null) ...[BackSquare(size: 36, onPressed: () => setState(() => _open = null)), const SizedBox(width: 10)],
                Expanded(child: Text(open == null ? 'Filters' : widget.filters[open].label, style: Ex.heading(size: 20))),
                if (open == null && any)
                  TextButton(
                    onPressed: () {
                      for (var i = 0; i < widget.filters.length; i++) {
                        if (_set(i)) _pick(i, widget.filters[i].options.first.$1);
                      }
                    },
                    child: const Text('Clear'),
                  ),
                IconButton(tooltip: 'Close', onPressed: () => Navigator.of(context).pop(), icon: const Icon(Icons.close, size: 18)),
              ],
            ),
            const SizedBox(height: 12),
            Flexible(
              child: SingleChildScrollView(
                child: open == null
                    ? Group(
                        children: [
                          for (var i = 0; i < widget.filters.length; i++)
                            Entry(
                              icon: _set(i) ? LucideIcons.circleCheck : LucideIcons.listFilter,
                              label: widget.filters[i].label,
                              title: _label(i),
                              onTap: () => setState(() => _open = i),
                            ),
                        ],
                      )
                    : Group(
                        children: [
                          for (final o in widget.filters[open].options)
                            Entry(
                              icon: o.$1 == _values[open] ? LucideIcons.check : LucideIcons.dot,
                              title: o.$2,
                              chevron: false,
                              onTap: () => _pick(open, o.$1),
                            ),
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ShowMore extends StatelessWidget {
  const ShowMore({super.key, required this.busy, required this.onPressed});
  final bool busy;
  final VoidCallback onPressed;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 14),
    child: Center(
      child: OutlinedButton(onPressed: busy ? null : onPressed, child: Text(busy ? 'Loading…' : 'Show more')),
    ),
  );
}

/// A block of a detail panel: heading, then rows.
class DetailBlock extends StatelessWidget {
  const DetailBlock({super.key, required this.title, this.trailing, required this.children, this.count});
  final String title;
  final Widget? trailing;
  final List<Widget> children;
  final int? count;
  @override
  // A section of a detail page (detail-pages-spec): uppercase label + count + actions, rows in a white group.
  Widget build(BuildContext context) => DetailSection(
    title: title,
    count: count,
    trailing: trailing,
    children: [
      for (final c in children)
        if (c is ItemLine || c is Muted || c is InkWell || c is Skeleton)
          c
        else
          Padding(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12), child: c),
    ],
  );
}

/// Muted small text, as for "None yet." lines.
class Muted extends StatelessWidget {
  const Muted(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => InGroup.of(context)
      ? Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Text(text, style: Ex.text(size: 14, color: Ex.muted)),
        )
      : _plain(context);
  Widget _plain(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Text(text, style: Ex.mutedSmall),
  );
}

/// Text that looks and acts like a link.
class LinkText extends StatelessWidget {
  const LinkText(this.text, {super.key, required this.onTap, this.style});
  final String text;
  final VoidCallback onTap;
  final TextStyle? style;
  @override
  Widget build(BuildContext context) => MouseRegion(
    cursor: SystemMouseCursors.click,
    child: GestureDetector(
      onTap: onTap,
      child: Text(
        text,
        style: (style ?? Ex.text(size: 14)).copyWith(
          color: Ex.tealInk,
          decoration: TextDecoration.underline,
          decorationColor: Ex.tealInk.withValues(alpha: 0.4),
        ),
      ),
    ),
  );
}

/// Pages of a `{ items, next }` list with "Show more".
class Paged extends ChangeNotifier {
  Paged(this.fetch);

  /// Fetches one page, older than `before` when given.
  final Future<Json> Function(String? before) fetch;
  List<Json> items = [];
  String? next;
  bool loading = true;
  bool more = false;
  Object? error;
  int _seq = 0;

  Future<void> load({bool quiet = false}) async {
    final seq = ++_seq;
    if (!quiet) {
      loading = true;
      error = null;
      notifyListeners();
    }
    try {
      final r = await fetch(null);
      if (seq != _seq) return;
      items = r.list('items');
      next = r.s('next');
      error = null;
    } catch (e) {
      if (seq != _seq) return;
      if (!quiet) error = e;
    }
    loading = false;
    notifyListeners();
  }

  Future<void> loadMore() async {
    final cursor = next, seq = _seq;
    if (cursor == null || more) return;
    more = true;
    notifyListeners();
    try {
      final r = await fetch(cursor);
      if (seq != _seq) return;
      final have = {for (final x in items) x['id']};
      items = [...items, ...r.list('items').where((x) => !have.contains(x['id']))];
      next = r.s('next');
    } catch (e) {
      toastError(e);
    } finally {
      more = false;
      notifyListeners();
    }
  }
}

/// A detail panel (side panel on desktop, full page on phones) that follows the route's :id.
/// Opening /schools/x shows it; closing it goes back to `closeTo()`; a link inside uses [leave].
class RoutedPanel {
  RoutedPanel(this.host, {required this.title, required this.builder, required this.closeTo, this.wide = false});
  final State host;
  final String Function(String id) title;
  final Widget Function(BuildContext context, String id) builder;
  final String Function() closeTo;
  final bool wide;

  String? _id;
  Route<dynamic>? _route;

  /// Call from build (or didUpdateWidget) with the id the route asks for (null for none).
  void sync(String? id) {
    if (id == _id) return;
    final old = _route;
    _id = id;
    _route = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (old != null && old.isActive) old.navigator?.removeRoute(old);
      if (id == null || _id != id || !host.mounted) return;
      _open(id);
    });
  }

  void _open(String id) {
    // The root navigator, so the panel covers the shell (phones get one app bar, not two).
    final root = Navigator.of(host.context, rootNavigator: true).context;
    openPanel<Object?>(
      root,
      title: title(id),
      wide: wide,
      builder: (c) {
        _route = ModalRoute.of(c);
        return builder(c, id);
      },
    ).then((_) {
      if (_id != id) return; // replaced, or left through a link
      _id = null;
      _route = null;
      // Back to where the person opened it from (e.g. Home), else the list.
      if (host.mounted) GoRouter.of(host.context).go(trailBack() ?? closeTo());
    });
  }

  /// Closes the panel and goes somewhere else (a link inside the panel).
  void leave(String path) {
    final r = _route;
    _id = null;
    _route = null;
    if (r != null && r.isActive) r.navigator?.removeRoute(r);
    if (host.mounted) GoRouter.of(host.context).go(path);
  }

  /// Just closes it (e.g. its subject was moved out of reach).
  void close() {
    final r = _route;
    if (r != null && r.isActive) r.navigator?.pop();
  }

  void dispose() {
    final r = _route;
    _id = null;
    _route = null;
    if (r != null && r.isActive) r.navigator?.removeRoute(r);
  }
}

/// A row of a detail block: text on the left, chips and buttons on the right. Lines between rows.
class ItemLine extends StatelessWidget {
  const ItemLine({super.key, this.leading, required this.title, this.sub, this.trailing = const [], this.top = false});
  final Widget? leading;
  final Widget title;
  final Widget? sub;
  final List<Widget> trailing;
  final bool top;
  @override
  Widget build(BuildContext context) {
    // Inside a section's white group the group draws the lines; rows get the group's inner padding.
    final grouped = InGroup.of(context);
    return Container(
      padding: grouped ? const EdgeInsets.symmetric(horizontal: 16, vertical: 12) : const EdgeInsets.symmetric(vertical: 10),
      decoration: grouped
          ? null
          : const BoxDecoration(
              border: Border(bottom: BorderSide(color: Ex.line2)),
            ),
      child: Row(
        crossAxisAlignment: top ? CrossAxisAlignment.start : CrossAxisAlignment.center,
        children: [
          if (leading != null) ...[leading!, const SizedBox(width: 10)],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DefaultTextStyle.merge(
                  style: Ex.text(size: 14.5, weight: FontWeight.w600),
                  child: title,
                ),
                if (sub != null) ...[const SizedBox(height: 2), DefaultTextStyle.merge(style: Ex.mutedSmall, child: sub!)],
              ],
            ),
          ),
          for (final t in trailing) Padding(padding: const EdgeInsets.only(left: 8), child: t),
        ],
      ),
    );
  }
}

/// The web's `.facts`: label over value in two columns, a line above and between rows.
class FactGrid extends StatelessWidget {
  const FactGrid(this.facts, {super.key});
  final List<(String, String)> facts;
  @override
  Widget build(BuildContext context) => FactCard([for (final (k, v) in facts) (k, SelectableText(v))]);
}
