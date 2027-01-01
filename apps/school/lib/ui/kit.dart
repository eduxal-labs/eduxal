// Building blocks every screen in the app uses, matching the agreed mockups:
// grouped rows in a white card (icon in a tinted square, title, tag, meta, right text, action),
// summary tiles, the "Now" card, the Office area grid, sheets (bottom sheet on phones, side panel
// on desktop) and small confirm dialogs. Phones and desktops get different layouts, not a
// wrapped desktop: check `isWide(context)` and build each.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/db.dart' show storageFull;

import '../testing/make.dart' show Make;
import 'make_kit.dart';
import 'scope.dart';

// The app's own controls (they live in the shared core so Console has them too); a page that imports the kit has them all.
export 'package:eduxal_core/eduxal_core.dart'
    show
        ExBar,
        ExCalendar,
        ExChip,
        ExChoice,
        ExDateField,
        ExDateRangeField,
        ExDateTimeField,
        ExDialog,
        ExField,
        ExHint,
        ExMenu,
        ExMenuItem,
        ExOption,
        ExSearchField,
        ExSelect,
        ExSelectMany,
        ExSlider,
        ExSpinner,
        ExSwitch,
        ExSwitchTile,
        ExTextField,
        ExTimeField,
        Rad,
        dayTimeWords,
        dayWords,
        clockWords,
        kControl,
        panelDecoration,
        pickDate,
        pickDateRange,
        pickDateTime,
        pickTime,
        showExChooser,
        showExDialog,
        showExMenu,
        showExPopover,
        showExSheet;

// pages say which maker they belong to (Make) and the kit does the rest
export '../testing/make.dart' show Make;
export 'make_kit.dart' show MakeAnchor, MakeTool, MakeGate;

/// Tints from the mockups: background, foreground.
enum Tint {
  red(Color(0xFFFDECEA), Color(0xFFB42318)),
  amber(Color(0xFFFFF4E0), Color(0xFF8A5300)),
  teal(Color(0xFFE0F5F1), Color(0xFF00695C)),
  ink(Color(0xFFEEF0F6), Color(0xFF141A4A)),
  muted(Color(0xFFF2F1EC), Color(0xFF5B6075));

  const Tint(this.bg, this.fg);
  final Color bg;
  final Color fg;
}

// The app's look (Geek, Dec 20 reference): a cool light background, white cards with large
// rounded corners and soft borders, plain line icons, uppercase group labels, roomy rows.
const kBg = Color(0xFFF5F6F8);
const kLine = Color(0xFFF0F1F4);
const kCardBorder = Color(0xFFEAECF0);
const kMuted = Color(0xFF5B6075);
const kBody = Color(0xFF3D4366);

/// One row in a group.
class Item extends StatelessWidget {
  const Item({
    super.key,
    required this.icon,
    required this.title,
    this.tint = Tint.ink,
    this.meta,
    this.tag,
    this.tagTint = Tint.ink,
    this.waiting = false,
    this.right,
    this.rightTint = Tint.muted,
    this.action,
    this.primary = false,
    this.onAction,
    this.onTap,
    this.leading,
    this.trailing,
    this.danger = false,
    this.chevron = false,
    this.onLongPress,
    this.selected = false,
    this.footer,
  });

  final IconData icon;
  final String title;
  final Tint tint;
  final String? meta;

  /// Context chip: the child, stream or area this row belongs to.
  final String? tag;
  final Tint tagTint;

  /// Made on this device, not yet confirmed by the school.
  final bool waiting;
  final String? right;
  final Tint rightTint;

  /// Button label (e.g. Pay, Take, Review). `onAction` runs it; without it `onTap` does.
  final String? action;
  final bool primary;
  final VoidCallback? onAction;
  final VoidCallback? onTap;

  /// Replaces the icon (e.g. an avatar).
  final Widget? leading;

  /// An icon button (or other small control) at the end of the row.
  final Widget? trailing;

  /// A destructive row (delete, leave): the title is red too.
  final bool danger;

  /// Shows a chevron (only on settings-style rows such as the profile page; lists have none).
  final bool chevron;

  /// A long press (phones start a selection with it; see selection.dart).
  final VoidCallback? onLongPress;

  /// The row is selected: a calm tint behind it.
  final bool selected;

  /// Small things under the words (coloured counts, a bar).
  final Widget? footer;

  /// The same row with other taps, lead or selection state (what [SelectableItem] does).
  Item copyWith({VoidCallback? onTap, VoidCallback? onLongPress, Widget? leading, bool? selected}) => Item(
    key: key,
    icon: icon,
    title: title,
    tint: tint,
    meta: meta,
    tag: tag,
    tagTint: tagTint,
    waiting: waiting,
    right: right,
    rightTint: rightTint,
    action: action,
    primary: primary,
    onAction: onAction,
    onTap: onTap ?? this.onTap,
    leading: leading ?? this.leading,
    trailing: trailing,
    danger: danger,
    chevron: chevron,
    onLongPress: onLongPress ?? this.onLongPress,
    selected: selected ?? this.selected,
    footer: footer,
  );

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    final lead = leading ?? SizedBox(width: 28, child: Icon(icon, size: 20, color: tint == Tint.ink ? kBody : tint.fg));
    final titleLine = Wrap(
      spacing: 8,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          title,
          style: Ex.text(size: wide ? 14.5 : 15, weight: FontWeight.w400, height: 1.3, color: danger ? Ex.redInk : Ex.ink),
        ),
        if (tag != null) Pill(tag!, tint: tagTint),
        if (waiting) const Pill('Waiting to sync', tint: Tint.amber),
      ],
    );
    final metaText = meta == null || meta!.isEmpty
        ? null
        : Text(
            meta!,
            style: Ex.text(size: wide ? 13.5 : 13, color: kMuted, height: 1.4),
          );
    final button = action == null
        ? null
        : SizedBox(
            height: wide ? 34 : 40,
            child: primary
                ? FilledButton(
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    onPressed: onAction ?? onTap,
                    child: Text(action!),
                  )
                : OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    onPressed: onAction ?? onTap,
                    child: Text(action!),
                  ),
          );
    final stackButton = !wide && action != null && (right != null || MediaQuery.textScalerOf(context).scale(10) > 12);
    final rightText = right == null
        ? null
        : Text(
            right!,
            textAlign: TextAlign.right,
            style: rightTint == Tint.muted ? Ex.text(size: 14, color: kMuted) : Ex.text(size: 13, weight: FontWeight.w600, color: rightTint.fg),
          );

    final Widget body = wide
        ? ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 58),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  lead,
                  const SizedBox(width: 14),
                  Expanded(flex: 4, child: titleLine),
                  const SizedBox(width: 14),
                  Expanded(
                    flex: 6,
                    child: footer == null
                        ? (metaText ?? const SizedBox())
                        : Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [?metaText, if (metaText != null) const SizedBox(height: 4), footer!]),
                  ),
                  if (rightText != null) ...[const SizedBox(width: 12), rightText],
                  if (button != null) ...[const SizedBox(width: 12), button],
                  if (trailing != null) ...[const SizedBox(width: 8), trailing!],
                ],
              ),
            ),
          )
        : Padding(
            padding: EdgeInsets.fromLTRB(16, 12, trailing == null ? 14 : 4, 12),
            child: Row(
              children: [
                lead,
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      titleLine,
                      if (metaText != null) ...[const SizedBox(height: 2), metaText],
                      if (footer != null) ...[const SizedBox(height: 6), footer!],
                      // with large text or a long amount the button goes under the words instead of squeezing them
                      if (button != null && stackButton) ...[const SizedBox(height: 8), Align(alignment: Alignment.centerLeft, child: button)],
                    ],
                  ),
                ),
                if (rightText != null) ...[
                  const SizedBox(width: 10),
                  ConstrainedBox(constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.38), child: rightText),
                ],
                if (button != null && !stackButton) ...[const SizedBox(width: 10), button],
                if (trailing != null) ...[const SizedBox(width: 4), trailing!],
                if (chevron && button == null && trailing == null && onTap != null && !danger) ...[
                  const SizedBox(width: 6),
                  const Icon(Icons.chevron_right, size: 20, color: Ex.faint),
                ],
              ],
            ),
          );
    return Material(
      color: selected ? Ex.tealSoft : Colors.transparent,
      child: InkWell(onTap: onTap, onLongPress: onLongPress, child: body),
    );
  }
}

/// A small label (a rectangle with a small radius, never a pill).
class Pill extends StatelessWidget {
  const Pill(this.text, {super.key, this.tint = Tint.ink});
  final String text;
  final Tint tint;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(color: tint == Tint.ink ? const Color(0xFFEEF0F6) : tint.bg, borderRadius: BorderRadius.circular(Rad.badge)),
    child: Text(
      text,
      style: Ex.text(size: 12, weight: FontWeight.w600, color: tint == Tint.ink ? kBody : tint.fg),
    ),
  );
}

/// A titled card of rows separated by hairlines. Empty groups are not drawn.
class Group extends StatelessWidget {
  const Group({super.key, required this.title, required this.children, this.trailing, this.empty, this.top = 22, this.count});
  final String title;

  /// Shown muted after the title (detail pages: how many rows the section holds).
  final int? count;
  final List<Widget> children;
  final Widget? trailing;

  /// Shown inside the card when there are no rows; without it the whole group hides.
  final String? empty;
  final double top;

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty && empty == null) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.only(top: top),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title.isNotEmpty || trailing != null)
            Padding(
              padding: const EdgeInsets.only(left: 6, bottom: 10),
              child: Row(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Flexible(child: GroupTitle(title)),
                        if (count != null) ...[
                          const SizedBox(width: 6),
                          Text(
                            '$count',
                            style: Ex.text(size: 12, weight: FontWeight.w600, color: Ex.faint),
                          ),
                        ],
                      ],
                    ),
                  ),
                  ?trailing,
                ],
              ),
            ),
          CardList(
            children.isEmpty
                ? [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(empty!, style: Ex.text(size: 14, color: kMuted)),
                    ),
                  ]
                : children,
          ),
        ],
      ),
    );
  }
}

class GroupTitle extends StatelessWidget {
  const GroupTitle(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Text(
    text.toUpperCase(),
    style: Ex.text(size: 12, weight: FontWeight.w600, color: const Color(0xFF6B7186)).copyWith(letterSpacing: 0.8),
  );
}

/// White card with hairlines between children.
class CardList extends StatelessWidget {
  const CardList(this.children, {super.key});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Container(
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: Ex.white,
      border: Border.all(color: kCardBorder),
      borderRadius: BorderRadius.circular(18),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < children.length; i++) ...[if (i > 0) const Divider(height: 1, thickness: 1, color: kLine), children[i]],
      ],
    ),
  );
}

/// A summary number.
class TileData {
  const TileData(this.label, this.value, {this.note, this.tint = Tint.muted, this.onTap});
  final String label;
  final String value;
  final String? note;
  final Tint tint;
  final VoidCallback? onTap;
}

/// Summary tiles: 2 by 2 on phones, one row of up to 4 on desktop.
class Tiles extends StatelessWidget {
  const Tiles(this.tiles, {super.key});
  final List<TileData> tiles;
  @override
  Widget build(BuildContext context) {
    if (tiles.isEmpty) return const SizedBox.shrink();
    final wide = isWide(context);
    return LayoutBuilder(
      builder: (context, box) {
        // One row on desktop when each tile still gets room for an amount (KSh 120,000) and its
        // label; otherwise two per row, as on phones.
        var per = wide ? tiles.length.clamp(1, 4) : 2;
        if (per > 2 && (box.maxWidth - (per - 1) * 10) / per < 160) per = 2;
        final w = (box.maxWidth - (per - 1) * 10) / per;
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final t in tiles)
              SizedBox(
                width: w,
                child: Material(
                  color: Ex.white,
                  shape: RoundedRectangleBorder(
                    side: const BorderSide(color: kCardBorder),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: t.onTap,
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t.label,
                            style: Ex.text(size: 12.5, weight: FontWeight.w600, color: kMuted),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              t.value,
                              maxLines: 1,
                              style: Ex.heading(size: 22, weight: FontWeight.w800, color: t.tint == Tint.muted ? Ex.ink : t.tint.fg),
                            ),
                          ),
                          if (t.note != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              t.note!,
                              style: Ex.text(size: 12.5, color: kMuted),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// A page's name for screen readers only, for an app bar that draws no title.
Widget pageName(String label) => Semantics(header: true, label: label, child: const SizedBox.shrink());

/// The top line of a page: a short fact (a date, a class) and the page's tools. It never draws a title: the open tab or the menu
/// entry already names the page (Geek, Jan 1). [title] is the page's name for screen readers only, and is drawn only when it is [named]:
/// the name of the one thing that is open (a child whose timetable it is).
class Heading extends StatelessWidget {
  const Heading(this.title, {super.key, this.named = false, this.subtitle, this.trailing});
  final String title;
  final bool named;
  final String? subtitle;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) {
    final sub = subtitle ?? '';
    final silent = Semantics(header: true, label: title, child: const SizedBox.shrink());
    if (!named && sub.isEmpty && trailing == null) return silent;
    // on phones, only icon buttons and no words go up into the app bar, never a line of their own
    final bar = isWide(context) ? null : BarTools.maybeOf(context);
    if (!named && sub.isEmpty && bar != null) return _ToBar(bar: bar, child: trailing!);
    return Semantics(
      header: true,
      label: title,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: named
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: Ex.heading(size: isWide(context) ? 24 : 22, weight: FontWeight.w700)),
                        if (sub.isNotEmpty) Text(sub, maxLines: 2, overflow: TextOverflow.ellipsis, style: Ex.text(size: 14.5, color: kMuted)),
                      ],
                    )
                  : Text(sub, maxLines: 2, overflow: TextOverflow.ellipsis, style: Ex.text(size: 14.5, color: kMuted)),
            ),
            ?trailing,
          ],
        ),
      ),
    );
  }
}

/// Scrolling page body with the app's padding; on desktop an optional right rail (360 px).
class SectionPage extends StatelessWidget {
  const SectionPage({super.key, required this.children, this.rail = const [], this.bottom, this.fab, this.fabSlot = false});

  /// The page may get a floating button later (from a list inside it): keep the same layout with or without it, so what is inside is not rebuilt.
  final bool fabSlot;
  final List<Widget> children;
  final List<Widget> rail;

  /// Phone only: the page's add/create action as a round button at the bottom right (see [AddFab]).
  final Widget? fab;

  /// Phone only: a main action fixed at the bottom (e.g. Save register).
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    if (!wide) {
      final list0 = ListView(padding: EdgeInsets.fromLTRB(16, 16, 16, fab == null ? 28 : 96), children: [...children, ...rail]);
      final list = fab == null && !fabSlot
          ? list0
          : Stack(
              children: [
                Positioned.fill(child: list0),
                if (fab != null) Positioned(right: 16, bottom: 16, child: fab!),
              ],
            );
      if (bottom == null) return list;
      return Column(
        children: [
          Expanded(child: list),
          Container(
            decoration: const BoxDecoration(
              color: kBg,
              border: Border(top: BorderSide(color: kLine)),
            ),
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
            child: SafeArea(
              top: false,
              child: SizedBox(width: double.infinity, child: bottom),
            ),
          ),
        ],
      );
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(32, 28, 32, 40),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1240),
          child: rail.isEmpty
              ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children)
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
                    ),
                    const SizedBox(width: 28),
                    SizedBox(
                      width: 360,
                      // rail rows lay out like phone rows: the desktop row has no room at 360 px
                      child: MediaQuery(
                        data: MediaQuery.of(context).copyWith(size: Size(Ex.wide - 1, MediaQuery.sizeOf(context).height)),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: rail),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

/// A drill-down screen: phone = full screen with back arrow, title, and the main action as a
/// full-width button fixed at the bottom; desktop = same page inside the shell with a back link
/// and the action at the top right.
class DrillPage extends StatelessWidget {
  const DrillPage({
    super.key,
    required this.title,
    this.named = false,
    this.subtitle,
    required this.children,
    this.rail = const [],
    this.action,
    this.onAction,
    this.actions = const [],
    this.fab,
    this.nav,
    this.make,
    this.root = false,
  });
  /// What the page is, for screen readers. It is drawn only when [named]: a page names nothing but the one thing that is open (a student,
  /// an exam, a class), once; the rest are named by the tab or the menu entry they were opened from.
  final String title;
  final bool named;
  final String? subtitle;

  /// A place of the menu itself, not a page on top of another: no back button of its own on a wide screen.
  final bool root;

  /// The maker the page belongs to: in a Test school its owner gets Generate next to the main action.
  final Make? make;

  /// Phone only, as [SectionPage.fab].
  final Widget? fab;
  final List<Widget> children;
  final List<Widget> rail;
  final String? action;
  final VoidCallback? onAction;
  final List<Widget> actions;

  /// Step-by-step pages: the [StepNav] at the thumb on phones and under the content on desktop.
  /// Takes the place of [action].
  final Widget? nav;

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    if (!wide) {
      return Scaffold(
        appBar: AppBar(
          leadingWidth: 68,
          leading: Navigator.of(context).canPop()
              ? const Padding(
                  padding: EdgeInsets.only(left: 14),
                  child: Center(child: BackSquare()),
                )
              : null,
          title: Semantics(
            header: true,
            label: title,
            child: named || (subtitle ?? '').isNotEmpty
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (named) Text(title, style: Ex.heading(size: 17), overflow: TextOverflow.ellipsis),
                      if ((subtitle ?? '').isNotEmpty) Text(subtitle!, style: Ex.text(size: named ? 12.5 : 14, color: kMuted), overflow: TextOverflow.ellipsis),
                    ],
                  )
                : const SizedBox.shrink(),
          ),
          actions: [...actions, if (make != null) MakeTool(make: make!), if (!wide && actions.isNotEmpty && actions.last is Tip && make == null) const SizedBox(width: 14)],
        ),
        body: SectionPage(
          bottom:
              nav ??
              (action == null
                  ? null
                  : FilledButton(
                      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                      onPressed: onAction,
                      child: Text(action!),
                    )),
          fab: fab,
          children: children,
          rail: rail,
        ),
      );
    }
    return Scaffold(
      body: SectionPage(
        rail: rail,
        children: [
          _DrillHead(
            title: title,
            named: named,
            subtitle: subtitle,
            back: !root,
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ...actions,
                if (action != null) ...[
                  const SizedBox(width: 8),
                  make == null
                      ? FilledButton(onPressed: onAction, child: Text(action!))
                      : MakeAnchor(make: make, onManual: onAction, manualTip: action, builder: (c, press) => FilledButton(onPressed: press, child: Text(action!))),
                ] else if (make != null) ...[const SizedBox(width: 8), MakeTool(make: make!)],
              ],
            ),
          ),
          ...children,
          if (nav != null) ...[const SizedBox(height: 20), nav!],
        ],
      ),
    );
  }
}

/// The top line of a wide drill-down: the back button, the name of the open thing when there is one, and the tools at the right.
class _DrillHead extends StatelessWidget {
  const _DrillHead({required this.title, required this.named, required this.subtitle, required this.back, required this.trailing});
  final String title;
  final bool named;
  final String? subtitle;
  final bool back;
  final Widget trailing;
  @override
  Widget build(BuildContext context) {
    final sub = subtitle ?? '';
    return Semantics(
      header: true,
      label: title,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (back) ...[const BackSquare(), const SizedBox(width: 12)],
            Expanded(
              child: named || sub.isNotEmpty
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (named) Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: Ex.heading(size: 24, weight: FontWeight.w700)),
                        if (sub.isNotEmpty) Text(sub, maxLines: 2, overflow: TextOverflow.ellipsis, style: Ex.text(size: named ? 14.5 : 15, color: kMuted)),
                      ],
                    )
                  : const SizedBox.shrink(),
            ),
            trailing,
          ],
        ),
      ),
    );
  }
}

/// Opens a choice or detail: bottom sheet on phones (main button at the thumb), side panel on desktop.
/// `builder` gets a `close` callback. Returns what the sheet popped.
Future<T?> openSheet<T>(
  BuildContext context, {
  required String title,
  required WidgetBuilder builder,
  String? action,
  Future<T?> Function(BuildContext)? onAction,
  bool danger = false,
  bool scrolls = true,
}) => openOnce('sheet:$title', () => _openSheet<T>(context, title: title, builder: builder, action: action, onAction: onAction, danger: danger, scrolls: scrolls));

/// Keys of the dialogs and sheets that are opening or open now.
final _opening = <Object>{};

/// For tests: forget dialogs a finished test left open.
@visibleForTesting
void forgetOpenDialogs() => _opening.clear();

/// Opens a dialog or sheet unless the same one ([key]) is already opening or open: a second tap
/// while it opens, or while slow checks before it run, does nothing instead of stacking a copy.
Future<T?> openOnce<T>(Object key, Future<T?> Function() open) async {
  if (!_opening.add(key)) return null;
  try {
    return await open();
  } finally {
    _opening.remove(key);
  }
}

Future<T?> _openSheet<T>(
  BuildContext context, {
  required String title,
  required WidgetBuilder builder,
  String? action,
  Future<T?> Function(BuildContext)? onAction,
  bool danger = false,
  bool scrolls = true,
}) {
  // [scrolls] false: the builder lays out its own scrolling part and anything that stays in view (a button at the bottom)
  Widget body(BuildContext c) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Flexible(
        child: scrolls ? SingleChildScrollView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 16), child: builder(c)) : Padding(padding: const EdgeInsets.fromLTRB(20, 4, 20, 16), child: builder(c)),
      ),
      if (action != null)
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
          child: FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52), backgroundColor: danger ? Ex.redInk : null),
            onPressed: () async {
              final r = await onAction?.call(c);
              if (c.mounted) Navigator.of(c).pop(r);
            },
            child: Text(action),
          ),
        ),
    ],
  );
  // Sheets open on the root navigator, above the school: hand the school down to them.
  final school = School.maybeOf(context);
  final inner = body;
  Widget body2(BuildContext c) => school == null
      ? inner(c)
      : School(
          ctx: school,
          child: Builder(builder: inner),
        );
  // The desktop panel has no title bar of its own (only a close button at the top right), so the
  // sheet's title is drawn here, clear of that button.
  if (isWide(context)) {
    return openPanel<T>(
      context,
      title: title,
      builder: (c) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 28, 72, 8),
            child: Text(title, style: Ex.heading(size: 19)),
          ),
          Expanded(child: body2(c)),
        ],
      ),
    );
  }
  return showExSheet<T>(context, title: title, builder: body2);
}

/// Label / value lines used inside sheets.
class Line extends StatelessWidget {
  const Line(this.k, this.v, {super.key});
  final String k;
  final String v;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (k.isNotEmpty)
          Text(
            k,
            style: Ex.text(size: 12.5, weight: FontWeight.w600, color: kMuted),
          ),
        Text(v, style: Ex.text(size: 15, height: 1.45)),
      ],
    ),
  );
}

/// A coloured note box (tip, warning).
class Note extends StatelessWidget {
  const Note(this.text, {super.key, this.tint = Tint.teal, this.icon = Icons.info_outline});
  final String text;
  final Tint tint;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    decoration: BoxDecoration(color: tint.bg, borderRadius: BorderRadius.circular(12)),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 19, color: tint.fg),
        const SizedBox(width: 10),
        Expanded(
          child: Text(text, style: Ex.text(size: 13.5, color: tint.fg, height: 1.45)),
        ),
      ],
    ),
  );
}

/// Small centred confirmation (anything that tells guardians, cannot be undone by the same
/// person, or removes data from the device). Destructive buttons are red.
Future<bool> confirm(BuildContext context, {required String title, required String body, required String yes, bool danger = false, String no = 'Cancel'}) async {
  final r = await openOnce(
    'confirm:$title',
    () => showExDialog<bool>(
      context: context,
      builder: (c) => ExDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(no)),
          FilledButton(
            style: danger ? FilledButton.styleFrom(backgroundColor: Ex.redInk) : null,
            onPressed: () => Navigator.pop(c, true),
            child: Text(yes),
          ),
        ],
      ),
    ),
  );
  return r ?? false;
}

/// Short message at the bottom after an action; says when the work waits for the internet.
void done(String text, {bool offline = false}) => toast(offline ? '$text Saved on this device, sends when online.' : text);

/// Round initials (or photo later) for people.
class Face extends StatelessWidget {
  const Face(this.name, {super.key, this.size = 36, this.color});
  final String name;
  final double size;
  final Color? color;
  @override
  Widget build(BuildContext context) => Initials(name: name, size: size);
}

/// Keeps a form a readable width on wide screens (no effect on phones).
List<Widget> formWidth(List<Widget> children, {double max = 640}) => [
  for (final c in children)
    Align(
      alignment: Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: max),
        child: c,
      ),
    ),
];

/// A labelled value row (label small above the value), tapped to edit it.
class ValueRow extends StatelessWidget {
  const ValueRow({super.key, required this.icon, required this.label, required this.value, this.empty, this.onTap});
  final IconData icon;
  final String label;
  final String value;

  /// Shown, muted, when there is no value.
  final String? empty;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 14, 10),
        child: Row(
          children: [
            SizedBox(width: 28, child: Icon(icon, size: 20, color: kBody)),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: Ex.text(size: 12.5, color: kMuted)),
                  const SizedBox(height: 1),
                  Text(value.isEmpty ? (empty ?? '') : value, style: Ex.text(size: 15, color: value.isEmpty ? kMuted : Ex.ink)),
                ],
              ),
            ),
            if (onTap != null) const Icon(Icons.chevron_right, size: 20, color: Ex.faint),
          ],
        ),
      ),
    ),
  );
}

/// The back button of full pages: a white rounded square, as in the reference.
class BackSquare extends StatelessWidget {
  const BackSquare({super.key, this.onPressed, this.tooltip = 'Back', this.size = 40});
  final VoidCallback? onPressed;
  final String tooltip;
  final double size;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: Material(
      color: Ex.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(size * 0.3),
        side: const BorderSide(color: kCardBorder),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(size * 0.3),
        onTap: onPressed ?? () => Navigator.of(context).maybePop(),
        child: ExHint(
          message: tooltip,
          child: Icon(Icons.chevron_left, size: size * 0.55, color: Ex.ink),
        ),
      ),
    ),
  );
}

/// A square arrow button in [BackSquare]'s style, for moving between steps.
class ArrowSquare extends StatelessWidget {
  const ArrowSquare({super.key, required this.next, required this.onPressed, this.size = 48, this.tip});
  final bool next;

  /// What the button says to screen readers and as its tooltip (Next, Previous).
  final String? tip;
  final VoidCallback? onPressed;
  final double size;
  @override
  Widget build(BuildContext context) {
    final on = onPressed != null;
    return SizedBox(
      width: size,
      height: size,
      child: Material(
        color: Ex.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(size * 0.3),
          side: const BorderSide(color: kCardBorder),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(size * 0.3),
          onTap: onPressed,
          child: ExHint(
            message: tip ?? (next ? 'Next' : 'Previous'),
            child: Icon(next ? LucideIcons.chevronRight : LucideIcons.chevronLeft, size: size * 0.5, color: on ? Ex.ink : kMuted.withValues(alpha: 0.5)),
          ),
        ),
      ),
    );
  }
}

/// Moves through a step-by-step flow (Geek, Dec 26: small arrow buttons like the back button, one
/// on each side; the last step one full-width button that says only "Save"). Previous is hidden on
/// the first step; on the last it sits at the left of Save.
class StepNav extends StatelessWidget {
  const StepNav({super.key, required this.first, required this.last, this.onPrevious, this.onNext, this.onSave, this.saving = false, this.save = 'Save', this.nextTip});
  final bool first;
  final bool last;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;
  final VoidCallback? onSave;
  final bool saving;
  final String save;

  /// The next button's tooltip, when it is not "Next".
  final String? nextTip;
  @override
  Widget build(BuildContext context) {
    final back = first ? null : ArrowSquare(next: false, onPressed: onPrevious);
    if (last) {
      return Row(
        children: [
          if (back != null) ...[back, const SizedBox(width: 10)],
          Expanded(
            child: FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
              onPressed: saving ? null : onSave,
              child: saving ? const SizedBox(width: 20, height: 20, child: ExSpinner(strokeWidth: 2.2, color: Ex.white)) : Text(save),
            ),
          ),
        ],
      );
    }
    return Row(
      children: [
        ?back,
        const Spacer(),
        ArrowSquare(next: true, onPressed: onNext, tip: nextTip),
      ],
    );
  }
}

/// The customer app's theme: the shared Eduxal theme on the cool light background, cards and
/// sheets with large rounded corners.
ThemeData schoolTheme() {
  final t = eduxalTheme();
  return t.copyWith(
    scaffoldBackgroundColor: kBg,
    colorScheme: t.colorScheme.copyWith(surface: kBg, surfaceContainerLow: const Color(0xFFF0F2F5), surfaceContainer: const Color(0xFFF0F2F5), outlineVariant: kCardBorder),
    dividerColor: kLine,
    dividerTheme: const DividerThemeData(color: kLine, space: 1, thickness: 1),
    appBarTheme: t.appBarTheme.copyWith(backgroundColor: kBg, shape: const Border()),
    bottomSheetTheme: t.bottomSheetTheme.copyWith(
      backgroundColor: kBg,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(Rad.sheet))),
    ),
    cardTheme: t.cardTheme.copyWith(
      color: Ex.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: kCardBorder),
      ),
    ),
  );
}

/// The round add button at the bottom right of a phone page. With a [make] (the maker the page belongs to), in a Test school
/// the owner's + opens into two small round buttons, Manual (what + does) and Generate; everywhere else it is just the +.
class AddFab extends StatelessWidget {
  const AddFab({super.key, required this.tooltip, required this.onPressed, this.icon = Icons.add, this.make});
  final String tooltip;
  final VoidCallback? onPressed;
  final IconData icon;
  final Make? make;
  @override
  Widget build(BuildContext context) {
    final plain = ExFab(tooltip: tooltip, onPressed: onPressed, child: Icon(icon, size: 24));
    if (make == null) return plain;
    return MakeGate(make: make, builder: (c, can) => can ? MakeFab(make: make!, tooltip: tooltip, onManual: onPressed, icon: icon) : plain);
  }
}

/// Tabs as a button group (a light track with the chosen option as a raised white button), in
/// place of underlined tabs and Material segmented buttons. One white thumb glides from the old
/// option to the new one (no per-option flashing, no label weight change, so nothing jumps).
/// Scrolls sideways when the options don't fit.
class Segments<T> extends StatelessWidget {
  const Segments({super.key, required this.items, required this.value, required this.onChanged, this.expand = true, this.height = 36});
  final List<(T, String)> items;
  final T value;
  final ValueChanged<T> onChanged;

  /// Share the width equally (when they fit); otherwise size to the labels and scroll.
  final bool expand;

  /// How tall a choice is: 44 where a finger taps it (a phone).
  final double height;

  static const _glide = Duration(milliseconds: 280);
  static const _curve = Curves.easeOutCubic;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final room = box.maxWidth.isFinite ? box.maxWidth - 8 : double.infinity;
        // a row that does not fit first tightens its padding, then its type; it scrolls only as a
        // last resort (same steps as core FilterTabs in the Console)
        final scaler = MediaQuery.textScalerOf(context);
        var label = Ex.text(size: 14, weight: FontWeight.w600);
        List<double> measure(TextStyle st, double pad) => [
          for (final it in items)
            (TextPainter(
                  text: TextSpan(text: it.$2, style: st),
                  textDirection: TextDirection.ltr,
                  textScaler: scaler,
                  maxLines: 1,
                )..layout()).width +
                pad,
        ];
        var natural = measure(label, 28);
        for (final (size, pad) in const [(14.0, 22.0), (14.0, 16.0), (13.0, 16.0), (12.5, 16.0)]) {
          if (natural.fold<double>(0, (a, b) => a + b) <= room) break;
          label = Ex.text(size: size, weight: FontWeight.w600);
          natural = measure(label, pad);
        }
        final total = natural.fold<double>(0, (a, b) => a + b);
        List<double> widths;
        var scroll = false;
        if (expand && natural.every((w) => w <= room / items.length)) {
          widths = List.filled(items.length, room / items.length); // equal shares
        } else if (expand && total <= room) {
          widths = [for (final w in natural) w * room / total]; // each its label's share of the row
        } else {
          widths = natural;
          scroll = true;
        }
        final at = items.indexWhere((it) => it.$1 == value);
        final left = at <= 0 ? 0.0 : widths.take(at).fold<double>(0, (a, b) => a + b);
        final track = Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(color: const Color(0xFFEBEDF1), borderRadius: BorderRadius.circular(Rad.button)),
          child: SizedBox(
            height: height,
            width: widths.fold<double>(0, (a, b) => a + b),
            child: Stack(
              children: [
                if (at >= 0)
                  AnimatedPositioned(
                    duration: _glide,
                    curve: _curve,
                    left: left,
                    top: 0,
                    bottom: 0,
                    width: widths[at],
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Ex.white,
                        borderRadius: BorderRadius.circular(Rad.button - 3),
                        border: Border.all(color: Ex.line3),
                      ),
                    ),
                  ),
                Row(
                  children: [
                    for (final (i, it) in items.indexed)
                      Semantics(
                        selected: i == at,
                        button: true,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => onChanged(it.$1),
                          child: SizedBox(
                            width: widths[i],
                            height: height,
                            child: Center(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 8),
                                child: AnimatedDefaultTextStyle(
                                  duration: _glide,
                                  curve: _curve,
                                  style: label.copyWith(color: i == at ? Ex.ink : kMuted),
                                  child: Text(it.$2, maxLines: 1, overflow: TextOverflow.ellipsis),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
        if (!scroll) return track;
        return Align(
          alignment: Alignment.centerLeft,
          child: _ScrollToChosen(left: left, width: at < 0 ? 0 : widths[at], child: track),
        );
      },
    );
  }
}

/// A row of tabs that scrolls: it keeps the chosen tab in view (a tab picked by a link, or the last of many, is never left out of sight).
class _ScrollToChosen extends StatefulWidget {
  const _ScrollToChosen({required this.left, required this.width, required this.child});
  final double left;
  final double width;
  final Widget child;
  @override
  State<_ScrollToChosen> createState() => _ScrollToChosenState();
}

class _ScrollToChosenState extends State<_ScrollToChosen> {
  final _ctl = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _show(jump: true));
  }

  @override
  void didUpdateWidget(covariant _ScrollToChosen old) {
    super.didUpdateWidget(old);
    if (old.left != widget.left || old.width != widget.width) WidgetsBinding.instance.addPostFrameCallback((_) => _show());
  }

  void _show({bool jump = false}) {
    if (!mounted || !_ctl.hasClients) return;
    final view = _ctl.position.viewportDimension;
    // the track has 4 px of padding on its left
    final want = (widget.left + 4 + widget.width / 2 - view / 2).clamp(0.0, _ctl.position.maxScrollExtent);
    if (jump) {
      _ctl.jumpTo(want);
    } else {
      _ctl.animateTo(want, duration: const Duration(milliseconds: 280), curve: Curves.easeOutCubic);
    }
  }

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(controller: _ctl, scrollDirection: Axis.horizontal, child: widget.child);
}

/// Switches a tab's body with a short, calm cross-fade and a small rise, so changing tabs
/// never snaps. Give each body a different [id].
class TabBody extends StatelessWidget {
  const TabBody({super.key, required this.id, required this.child});
  final Object id;
  final Widget child;
  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: const Duration(milliseconds: 260),
    switchInCurve: Curves.easeOutCubic,
    switchOutCurve: Curves.easeInCubic,
    layoutBuilder: (current, previous) => Stack(alignment: Alignment.topCenter, children: [...previous, ?current]),
    transitionBuilder: (child, a) => FadeTransition(
      opacity: a,
      child: SlideTransition(
        position: Tween(begin: const Offset(0, 0.015), end: Offset.zero).animate(a),
        child: child,
      ),
    ),
    child: KeyedSubtree(key: ValueKey(id), child: child),
  );
}

/// A warning strip when the device ran out of room for the school's data (see db.dart).
class StorageBar extends StatelessWidget {
  const StorageBar({super.key});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
    valueListenable: storageFull,
    builder: (context, full, _) => !full
        ? const SizedBox.shrink()
        : Container(
            width: double.infinity,
            color: Tint.red.bg,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                Icon(LucideIcons.hardDrive, size: 18, color: Tint.red.fg),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'This device is full. Free some space so new work can be saved and your schools can keep syncing.',
                    style: Ex.text(size: 13, color: Tint.red.fg, height: 1.35),
                  ),
                ),
                IconButton(
                  tooltip: 'Hide',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => storageFull.value = false,
                  icon: Icon(Icons.close, size: 18, color: Tint.red.fg),
                ),
              ],
            ),
          ),
  );
}

/// A page about one thing (a student, a staff member, a class...), laid out the same way everywhere so
/// people can skim (Geek, Dec 25; /mnt/project-files/design/detail-pages-spec.md): hero (who or what),
/// what needs attention, labelled actions, key facts, sections by importance, and Details last.
/// The phone app bar shows no title: the hero says who or what it is; the kind ("Student") is only the page's name for screen readers.
class DetailPage extends StatelessWidget {
  const DetailPage({
    super.key,
    required this.kind,
    required this.hero,
    this.attention = const [],
    this.actions = const [],
    this.facts = const [],
    this.children = const [],
    this.details = const [],
    this.detailRows = const [],
    this.fab,
    this.keepActions = 4,
  });

  /// How many actions show before the rest go under More (a page with many gives wide screens more room).
  final int keepActions;

  /// What the page is about, in a word: the phone app bar's title.
  final String kind;
  final DetailHero hero;
  final List<Attention> attention;
  final List<Tip> actions;
  final List<KeyFact> facts;

  /// The sections (DetailSection), most needed first.
  final List<Widget> children;

  /// Reference facts as label and value ("Details", last; on desktop at the right).
  final List<(String, String)> details;

  /// Extra rows inside Details that are more than a label and a value (an Add button, a fix).
  final List<Widget> detailRows;
  final Widget? fab;

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    final detail = details.isEmpty && detailRows.isEmpty
        ? null
        : detailRows.isEmpty
        ? Group(title: 'Details', top: 20, children: [for (final (k, v) in details) InfoRow(k, v)])
        : Group(title: 'Details', top: 20, children: [for (final (k, v) in details) InfoRow(k, v), ...detailRows]);
    final body = <Widget>[hero, NeedsAttention(attention), DetailActions(actions, keep: keepActions), KeyFacts(facts), ...children, if (!wide) ?detail];
    if (!wide) {
      return Scaffold(
        appBar: AppBar(
          leadingWidth: 68,
          leading: Navigator.of(context).canPop()
              ? const Padding(
                  padding: EdgeInsets.only(left: 14),
                  child: Center(child: BackSquare()),
                )
              : null,
          title: Semantics(header: true, label: kind, child: const SizedBox.shrink()),
        ),
        body: SectionPage(fab: fab, children: body),
      );
    }
    return Scaffold(
      body: SectionPage(
        rail: [if (detail != null) Padding(padding: const EdgeInsets.only(top: 40), child: detail)],
        children: [
          const Align(alignment: Alignment.centerLeft, child: BackSquare()),
          const SizedBox(height: 14),
          ...body,
        ],
      ),
    );
  }
}

/// One label-and-value row of Details, like core InfoRows, for Details that also hold other rows.
class InfoRow extends StatelessWidget {
  const InfoRow(this.label, this.value, {super.key});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 2,
          child: Text(label, style: Ex.text(size: 14, color: Ex.muted)),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 3,
          child: SelectableText(
            value,
            textAlign: TextAlign.end,
            style: Ex.text(size: 14, weight: FontWeight.w500),
          ),
        ),
      ],
    ),
  );
}

/// The round picture of a detail page's hero when the thing has no photo (a report, a class, a visit).
class HeroIcon extends StatelessWidget {
  const HeroIcon(this.icon, {super.key, this.tone = Tone.ok});
  final IconData icon;
  final Tone tone;
  @override
  Widget build(BuildContext context) {
    final d = isWide(context) ? 56.0 : 72.0;
    return Container(
      width: d,
      height: d,
      decoration: BoxDecoration(color: tone.bg, shape: BoxShape.circle),
      child: Icon(icon, size: d * 0.42, color: tone.fg),
    );
  }
}

/// Phones: where a page's icon buttons go when it has nothing else to put beside them (Geek, Dec 25:
/// a line holding only an icon button is wasted space). Screens with an app bar wrap themselves in
/// [BarToolsScope] and put its slot in the bar's actions; a phone [Heading] with no words hands its
/// trailing buttons to it.
class BarTools extends InheritedWidget {
  const BarTools({super.key, required this.tools, required super.child});
  final ValueNotifier<(Object, Widget)?> tools;
  static ValueNotifier<(Object, Widget)?>? maybeOf(BuildContext context) => context.getInheritedWidgetOfExactType<BarTools>()?.tools;
  @override
  bool updateShouldNotify(BarTools old) => false;
}

/// Gives a screen a [BarTools] slot: `builder` gets the slot widget to place in its app bar actions.
class BarToolsScope extends StatefulWidget {
  const BarToolsScope({super.key, required this.builder});
  final Widget Function(BuildContext context, Widget slot) builder;
  @override
  State<BarToolsScope> createState() => _BarToolsScopeState();
}

class _BarToolsScopeState extends State<BarToolsScope> {
  final _tools = ValueNotifier<(Object, Widget)?>(null);

  @override
  void dispose() {
    _tools.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final slot = ValueListenableBuilder<(Object, Widget)?>(
      valueListenable: _tools,
      builder: (context, v, _) => v == null ? const SizedBox.shrink() : Padding(padding: const EdgeInsets.only(right: 4), child: v.$2),
    );
    return BarTools(tools: _tools, child: widget.builder(context, slot));
  }
}

class _ToBar extends StatefulWidget {
  const _ToBar({required this.bar, required this.child});
  final ValueNotifier<(Object, Widget)?> bar;
  final Widget child;
  @override
  State<_ToBar> createState() => _ToBarState();
}

class _ToBarState extends State<_ToBar> {
  void _push() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted) widget.bar.value = (this, widget.child);
  });

  @override
  void initState() {
    super.initState();
    _push();
  }

  @override
  void didUpdateWidget(_ToBar old) {
    super.didUpdateWidget(old);
    _push();
  }

  @override
  void dispose() {
    final bar = widget.bar;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      try {
        if (bar.value?.$1 == this) bar.value = null;
      } catch (_) {} // the screen closed too
    });
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

/// What a page's add button is called when the page already shows it (in its tabs row, or as its floating +): an empty state under it then
/// does not offer a second, identical button.
class AddShown extends InheritedWidget {
  const AddShown({super.key, required this.tooltip, required super.child});
  final String? tooltip;
  static String? of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AddShown>()?.tooltip;
  @override
  bool updateShouldNotify(AddShown old) => old.tooltip != tooltip;
}

/// A page (or tab) with nothing in it yet: icon, what is missing, one line on what goes here and,
/// for people who may add, one icon button that joins + with the item's icon (Geek, Dec 25: like
/// Console's add-user button, e.g. LucideIcons.calendarPlus for a term). Never leave a page blank.
/// While this shows, the page leaves its FAB out: the button here is the way to add.
class EmptyPage extends StatelessWidget {
  const EmptyPage({super.key, required this.icon, required this.title, this.body, this.addIcon, this.addLabel, this.onAdd, this.make});

  /// The maker the page belongs to: in a Test school the owner's add button is a small menu of Manual and Generate.
  final Make? make;
  final IconData icon;
  final String title;
  final String? body;

  /// The combined icon (+ joined with the item's icon) and its tooltip.
  final IconData? addIcon;
  final String? addLabel;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) => EmptyState(
    icon: icon,
    title: title,
    body: body,
    action: make == null
        ? (onAdd == null || addIcon == null || AddShown.of(context) == (addLabel ?? title) ? null : Tip(icon: addIcon!, label: addLabel ?? title, primary: true, onPressed: onAdd))
        : MakeAnchor(
            make: make,
            onManual: onAdd == null || addIcon == null ? null : onAdd,
            manualTip: addLabel,
            builder: (c, press) {
              if (press != null && addIcon != null && AddShown.of(context) != (addLabel ?? title)) return Tip(icon: addIcon!, label: addLabel ?? title, primary: true, onPressed: press);
              // nothing to add by hand here, but a Test school's owner can still generate
              return MakeTool(make: make!);
            },
          ),
  );
}
