// One list for the finance pages: a search box, filters, selection for bulk actions, rows as items, and "show more". Built on ManagedList, so it
// behaves like every other list of the app. Rows are maps from the school's rows (hex ids are made by `hexOf` where a key is needed).

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/ids.dart';
import '../ui/filters.dart';
import '../ui/kit.dart';
import '../ui/managed_list.dart';
import '../ui/selection.dart';
import 'office_b_common.dart' show box;

typedef Row_ = Map<String, Object?>;

class FinList extends StatefulWidget {
  const FinList({
    super.key,
    required this.id,
    required this.what,
    required this.rows,
    required this.text,
    required this.item,
    this.match,
    this.specs = const [],
    this.actions = const [],
    this.empty,
    this.title,
    this.leading,
    this.keyOf,
    this.page = 100,
    this.hint,
  });

  /// Names the list for what is remembered of its filters.
  final String id;

  /// What the rows are called ("payments").
  final String what;
  final List<Row_> rows;

  /// The words a search looks in, for a row.
  final String Function(Row_ r) text;
  final Item Function(BuildContext context, Row_ r) item;

  /// Does the row pass the filters?
  final bool Function(Row_ r, FilterState f)? match;
  final List<FilterSpec> specs;
  final List<BulkAction<Row_>> actions;
  final Widget? empty;
  final String? title;
  final Widget? leading;
  final Object Function(Row_ r)? keyOf;
  final int page;
  final String? hint;

  @override
  State<FinList> createState() => _FinListState();
}

class _FinListState extends State<FinList> {
  String _q = '';
  int _shown = 0;

  @override
  Widget build(BuildContext context) {
    final limit = _shown == 0 ? widget.page : _shown;
    return ManagedList<Row_>(
      id: widget.id,
      what: widget.what,
      specs: widget.specs,
      actions: widget.actions,
      empty: widget.empty,
      leading: widget.leading,
      search: TextField(
        decoration: box(hint: widget.hint ?? 'Search').copyWith(prefixIcon: const Icon(Icons.search)),
        onChanged: (v) => setState(() => (_q = v, _shown = 0)),
      ),
      rowsFor: (f) {
        final q = _q.trim().toLowerCase();
        return [for (final r in widget.rows) if ((q.isEmpty || widget.text(r).toLowerCase().contains(q)) && (widget.match?.call(r, f) ?? true)) r];
      },
      keyOf: widget.keyOf ?? (r) => hexOf(r['id']),
      builder: (context, rows, sel) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Group(
          title: widget.title ?? plural(rows.length, widget.what.endsWith('s') ? widget.what.substring(0, widget.what.length - 1) : widget.what),
          top: 14,
          empty: 'Nothing matches.',
          children: [for (final r in rows.take(limit)) SelectableItem(id: (widget.keyOf ?? (r) => hexOf(r['id']))(r), item: widget.item(context, r))],
        ),
        if (rows.length > limit)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: OutlinedButton(onPressed: () => setState(() => _shown = limit + widget.page), style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(46)), child: Text('Show more (${rows.length - limit} more)')),
          ),
      ]),
    );
  }
}

/// A month of a day in ms (yyyymm), for filters.
int monthOfMs(int? ms) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms ?? 0, isUtc: true);
  return d.year * 100 + d.month;
}
