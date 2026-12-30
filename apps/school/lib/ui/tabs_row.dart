// The row under a page's title that every page with tabs shares (RecordsFrame, PlaceFrame, grade pages, section pages): the tabs first
// (Segments), then the filter button, then the add button. On wide screens all three sit in one row, the add button (a round icon
// button) at the far right. On phones the add button is NEVER in this row: the page gives a floating [AddFab] instead (the one
// exception is an add that makes a TAB itself, such as a stream of a grade: [addIsTab]).

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import 'kit.dart';

/// What + does on a page: its tooltip (one word or two), what it runs, and the maker for Generate in a Test school.
class AddAction {
  const AddAction(this.tooltip, this.onPressed, {this.make, this.icon = Icons.add});
  final String tooltip;
  final VoidCallback? onPressed;
  final Make? make;
  final IconData icon;

  /// The wide screens' button: an icon button with a tooltip, with Manual and Generate in a Test school.
  Widget tip() {
    if (make == null) return Tip(icon: icon, label: tooltip, primary: true, onPressed: onPressed);
    return MakeAnchor(make: make, onManual: onPressed, manualTip: tooltip, builder: (c, press) => Tip(icon: icon, label: tooltip, primary: true, onPressed: press));
  }

  /// The phone's button: the floating one at the bottom right.
  Widget fab() => AddFab(tooltip: tooltip, onPressed: onPressed, icon: icon, make: make);
}

class TabsRow extends StatelessWidget {
  const TabsRow({super.key, this.tabs, this.tools = const [], this.filter, this.add, this.addIsTab = false, this.padding = EdgeInsets.zero});

  /// The tabs: usually a [Segments]. Nothing when the page has fewer than two.
  final Widget? tabs;

  /// Small buttons that belong to the page (invites waiting ...), between the tabs and the filter.
  final List<Widget> tools;

  /// The filter icon button (see filters.dart).
  final Widget? filter;

  /// The add button. Shown in the row on wide screens only.
  final AddAction? add;

  /// The add button adds a tab (a stream to a grade): it stays in the row on phones too.
  final bool addIsTab;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    final showAdd = add != null && (wide || addIsTab);
    if (tabs == null && filter == null && tools.isEmpty && !showAdd) return const SizedBox.shrink();
    return Padding(
      padding: padding,
      child: Row(
        children: [
          Expanded(child: Align(alignment: Alignment.centerLeft, child: tabs ?? const SizedBox.shrink())),
          for (final t in tools) ...[const SizedBox(width: 8), t],
          if (filter != null) ...[const SizedBox(width: 8), filter!],
          if (showAdd) ...[const SizedBox(width: 8), add!.tip()],
        ],
      ),
    );
  }
}

/// The floating add button of a phone page, or nothing on wide screens (where the [TabsRow] has it).
Widget? phoneAdd(BuildContext context, AddAction? add) => add == null || isWide(context) ? null : add.fab();
