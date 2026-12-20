// Small pieces shared by the Schools, Users, Tickets, Testimonials and Countries pages:
// query-string helpers, a debounced search box, compact select filters, "Show more" paging,
// and a detail panel kept in step with the route's :id.

import 'dart:async';

import 'package:eduxal_core/eduxal_core.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import '../nav.dart';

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

/// The row of filters under the tabs: full-width search on phones, a wrapping row on desktop.
class FilterBar extends StatelessWidget {
  const FilterBar({super.key, required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 12, bottom: 8),
    child: isWide(context)
        ? Wrap(spacing: 10, runSpacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: children)
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (children.isNotEmpty) children.first,
              if (children.length > 1) ...[
                const SizedBox(height: 10),
                Wrap(spacing: 10, runSpacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: children.skip(1).toList()),
              ],
            ],
          ),
  );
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
  const DetailBlock({super.key, required this.title, this.trailing, required this.children});
  final String title;
  final Widget? trailing;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      // A drawer's section heading is the web's h3 (16px, bold), smaller than a page's h2.
      Padding(
        padding: const EdgeInsets.only(top: 22, bottom: 8),
        child: Row(
          children: [
            Expanded(
              child: Text(title, style: Ex.heading(size: 16, weight: FontWeight.w700)),
            ),
            ?trailing,
          ],
        ),
      ),
      ...children,
    ],
  );
}

/// Muted small text, as for "None yet." lines.
class Muted extends StatelessWidget {
  const Muted(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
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
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 10),
    decoration: const BoxDecoration(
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
              DefaultTextStyle.merge(style: Ex.text(size: 14.5), child: title),
              if (sub != null) ...[const SizedBox(height: 2), DefaultTextStyle.merge(style: Ex.mutedSmall, child: sub!)],
            ],
          ),
        ),
        for (final t in trailing) Padding(padding: const EdgeInsets.only(left: 8), child: t),
      ],
    ),
  );
}

/// The web's `.facts`: label over value in two columns, a line above and between rows.
class FactGrid extends StatelessWidget {
  const FactGrid(this.facts, {super.key});
  final List<(String, String)> facts;
  @override
  Widget build(BuildContext context) {
    Widget cell((String, String) f) => Container(
      padding: const EdgeInsets.fromLTRB(0, 12, 8, 12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Ex.line2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(f.$1, style: Ex.text(size: 12.5, color: Ex.muted)),
          SelectableText(f.$2, style: Ex.text(size: 15, weight: FontWeight.w600)),
        ],
      ),
    );
    return Container(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Ex.line)),
      ),
      child: Column(
        children: [
          for (var i = 0; i < facts.length; i += 2)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: cell(facts[i])),
                  Expanded(child: i + 1 < facts.length ? cell(facts[i + 1]) : const SizedBox.shrink()),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
