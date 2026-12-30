// Long lists load in pages: the first page, then "Show more" (big schools stay fast).

import 'package:material_ui/material_ui.dart' hide Icons;

import 'package:eduxal_core/eduxal_core.dart' show Ex;

import 'kit.dart';

/// How many rows a list loads at first and each time "Show more" is pressed.
const pageSize = 100;

/// The "Show more" button under a list that has more rows than it shows.
class ShowMore extends StatelessWidget {
  const ShowMore({super.key, required this.onPressed, this.shown, this.label = 'Show more'});
  final VoidCallback onPressed;

  /// How many are shown now, for the small line above the button.
  final int? shown;
  final String label;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Column(
      children: [
        if (shown != null) Padding(padding: const EdgeInsets.only(bottom: 6), child: Text('$shown shown', style: Ex.text(size: 12.5, color: kMuted))),
        OutlinedButton(onPressed: onPressed, child: Text(label)),
      ],
    ),
  );
}

/// A long list drawn a page at a time: [build] gets the first rows of [rows] (a page, then another each time "Show more" is pressed), so a big
/// school does not build thousands of rows at once. Searching, the filters and "All" in a selection work on [rows] (every row), not on the
/// page: the page only limits what is drawn. It starts again at the first page when the number of rows changes (a new search or filter).
class Paged<T> extends StatefulWidget {
  const Paged({super.key, required this.rows, required this.build, this.size = pageSize});
  final List<T> rows;
  final Widget Function(List<T> shown) build;
  final int size;
  @override
  State<Paged<T>> createState() => _PagedState<T>();
}

class _PagedState<T> extends State<Paged<T>> {
  late int _shown = widget.size;

  @override
  void didUpdateWidget(covariant Paged<T> old) {
    super.didUpdateWidget(old);
    if (old.rows.length != widget.rows.length && widget.rows.length <= widget.size) _shown = widget.size;
  }

  @override
  Widget build(BuildContext context) {
    final rows = widget.rows;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        widget.build(rows.length > _shown ? rows.take(_shown).toList() : rows),
        if (rows.length > _shown) ShowMore(shown: _shown, label: 'Show more · ${rows.length - _shown} left', onPressed: () => setState(() => _shown += widget.size)),
      ],
    );
  }
}
