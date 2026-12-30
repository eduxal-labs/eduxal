// Doing something to several rows of a list at once. ONE piece for every list whose rows have actions:
//   SelectionHost      wraps a list: holds what is selected, ends it with Escape (wide) or Back (phones);
//   SelectableItem     a row (an Item): a long press selects it, then a tap selects or unselects; on wide screens a mark shows on hover,
//                      ctrl or cmd + click and shift + click work;
//   SelectionBar       replaces the tabs row while something is selected: X, the count, All, and an icon button for each action
//                      (more than four: the rest in a menu);
//   BulkAction/runBulk an action on the chosen rows. It runs the SAME per-row function the row's own button runs (so permissions, checks,
//                      the offline queue and the audit are the same), shows only when at least one chosen row may have it, says
//                      "3 of 5 will be changed" with the reasons for the rest, asks before anything that deletes, removes, ends access,
//                      sends or touches money, and reports once at the end.

import 'dart:async' show scheduleMicrotask;

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'kit.dart';

/// What is selected in one list. Keys are the rows' own ids (a string, as the list knows them).
class SelectionController extends ChangeNotifier {
  final _keys = <Object>{};
  Object? _anchor;

  /// The keys of the rows that match the present search and filters, in the order shown: what All selects and what shift-click ranges over.
  /// The list sets it on every build.
  List<Object> visible = const [];

  bool get active => _keys.isNotEmpty;
  int get count => _keys.length;
  Set<Object> get keys => Set.unmodifiable(_keys);
  bool contains(Object key) => _keys.contains(key);

  /// Select or unselect one row.
  void toggle(Object key) {
    if (!_keys.remove(key)) _keys.add(key);
    _anchor = key;
    notifyListeners();
  }

  /// Shift-click: everything from the last row touched to this one.
  void rangeTo(Object key) {
    final from = _anchor == null ? -1 : visible.indexOf(_anchor!), to = visible.indexOf(key);
    if (from < 0 || to < 0) return toggle(key);
    final (a, b) = from < to ? (from, to) : (to, from);
    _keys.addAll(visible.getRange(a, b + 1));
    _anchor = key;
    notifyListeners();
  }

  /// All the rows that match the search and filters now (or none, when all of them are selected already).
  void all() {
    if (visible.isNotEmpty && visible.every(_keys.contains)) {
      _keys.removeAll(visible);
    } else {
      _keys.addAll(visible);
    }
    notifyListeners();
  }

  bool get allSelected => visible.isNotEmpty && visible.every(_keys.contains);

  void clear() {
    if (_keys.isEmpty) return;
    _keys.clear();
    _anchor = null;
    notifyListeners();
  }

  /// Rows that went away (deleted, or no longer match) stay out of the selection. Lists call this while they build, so the bar hears of it
  /// just after, never in the middle of a build.
  void keepOnly(Iterable<Object> present) {
    final p = present.toSet();
    if (_keys.every(p.contains)) return;
    _keys.retainAll(p);
    scheduleMicrotask(() {
      if (!_dead) notifyListeners();
    });
  }

  bool _dead = false;

  @override
  void dispose() {
    _dead = true;
    super.dispose();
  }
}

class SelectionScope extends InheritedNotifier<SelectionController> {
  const SelectionScope({super.key, required SelectionController controller, required super.child}) : super(notifier: controller);
  static SelectionController? maybeOf(BuildContext context) => context.dependOnInheritedWidgetOfExactType<SelectionScope>()?.notifier;
}

/// Wraps a list page. Escape ends the selection on wide screens, the system Back (or the X) on phones; neither leaves the page while
/// something is selected.
class SelectionHost extends StatefulWidget {
  const SelectionHost({super.key, required this.builder, this.controller});
  final Widget Function(BuildContext context, SelectionController selection) builder;
  final SelectionController? controller;
  @override
  State<SelectionHost> createState() => _SelectionHostState();
}

class _SelectionHostState extends State<SelectionHost> {
  late final SelectionController _own = SelectionController();
  SelectionController get _c => widget.controller ?? _own;

  @override
  void dispose() {
    _own.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SelectionScope(
    controller: _c,
    child: ListenableBuilder(
      listenable: _c,
      builder: (context, _) => PopScope(
        canPop: !_c.active,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _c.clear();
        },
        child: CallbackShortcuts(
          bindings: {const SingleActivator(LogicalKeyboardKey.escape): _c.clear},
          child: Focus(autofocus: true, skipTraversal: true, child: widget.builder(context, _c)),
        ),
      ),
    ),
  );
}

bool get _modifier => HardwareKeyboard.instance.isControlPressed || HardwareKeyboard.instance.isMetaPressed;
bool get _shift => HardwareKeyboard.instance.isShiftPressed;

/// An [Item] that can be selected. Without a [SelectionHost] above it, it is the Item as it is.
class SelectableItem extends StatefulWidget {
  const SelectableItem({super.key, required this.id, required this.item});
  final Object id;
  final Item item;
  @override
  State<SelectableItem> createState() => _SelectableItemState();
}

class _SelectableItemState extends State<SelectableItem> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final sc = SelectionScope.maybeOf(context);
    if (sc == null) return widget.item;
    final on = sc.contains(widget.id), wide = isWide(context);
    final marked = on || sc.active || (wide && _hover);
    final row = widget.item.copyWith(
      selected: on,
      leading: marked ? _Mark(on: on, onTap: () => sc.toggle(widget.id)) : null,
      onLongPress: () => sc.toggle(widget.id),
      onTap: () {
        if (sc.active || _modifier || _shift) {
          if (_shift && sc.active) {
            sc.rangeTo(widget.id);
          } else {
            sc.toggle(widget.id);
          }
        } else {
          widget.item.onTap?.call();
        }
      },
    );
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: row,
    );
  }
}

class _Mark extends StatelessWidget {
  const _Mark({required this.on, required this.onTap});
  final bool on;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
    checked: on,
    label: on ? 'Selected' : 'Select',
    child: GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 28,
        height: 28,
        child: Center(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            width: 22,
            height: 22,
            decoration: BoxDecoration(shape: BoxShape.circle, color: on ? Ex.ink : Ex.white, border: Border.all(color: on ? Ex.ink : Ex.line3, width: 1.5)),
            child: on ? const Icon(LucideIcons.check, size: 14, color: Ex.white) : null,
          ),
        ),
      ),
    ),
  );
}

/// One thing that can be done to the chosen rows. [T] is what the list holds (an id, a row ...). [reason] says why a row cannot have it
/// (null: it can); [run] does it to one row by the SAME function the row's own action uses and returns null when it worked or the reason
/// it did not.
String? _any(Object? _) => null;

/// What a [BulkAction.batch] answers when the person closed its question: nothing was done, nothing is said and the rows stay selected.
const bulkCancelled = 'cancelled';

/// What a [BulkAction.batch] answers when it did its work and said so itself.
const bulkTold = 'told';

class BulkAction<T> {
  const BulkAction({
    required this.icon,
    required this.label,
    this.run,
    this.batch,
    this.reason = _any,
    this.danger = false,
    this.ask,
    this.done = 'changed',
    this.total,
  });
  final IconData icon;

  /// A word or two: the tooltip, the menu entry, the verb of the report ("Move").
  final String label;
  final String? Function(T row) reason;

  /// Does it to one row (null: it worked, else why not). Used when there is no [batch].
  final Future<String?> Function(T row)? run;

  /// Does it to all the rows that may have it in ONE action (where the server has a batch: day or boarding, placing several in a cube ...).
  /// Returns null when it worked, the reason it did not (the same for every row), [bulkCancelled] or [bulkTold], or, when only some rows
  /// changed, how many did not for each reason (a `Map<String, int>`).
  final Future<Object?> Function(List<T> rows)? batch;
  final bool danger;

  /// Asks first, in these words: (title, body for the names or count). Deleting, removing people, ending access, sending and money always
  /// give one.
  final BulkAsk<T>? ask;

  /// What is said of the rows that worked ("12 moved").
  final String done;

  /// The total of money this touches, shown in the question ("KES 24,000").
  final String Function(List<T> rows)? total;
}

class BulkAsk<T> {
  const BulkAsk({required this.title, required this.yes, required this.names});
  final String title;
  final String yes;

  /// The rows' names for the question (a few, then the count).
  final String Function(T row) names;
}

/// The bar that takes the place of the tabs row while something is selected.
class SelectionBar<T> extends StatelessWidget {
  const SelectionBar({super.key, required this.controller, required this.actions, required this.rows, this.max = 4});
  final SelectionController controller;
  final List<BulkAction<T>> actions;

  /// The chosen rows (what the actions work on), in the order shown.
  final List<T> Function() rows;

  /// More actions than this go into a menu.
  final int max;

  @override
  Widget build(BuildContext context) {
    final chosen = rows();
    // an action shows only when at least one chosen row may have it
    final shown = [for (final a in actions) if (chosen.any((r) => a.reason(r) == null)) a];
    return LayoutBuilder(builder: (context, box) => _bar(context, chosen, shown, box.maxWidth));
  }

  Widget _bar(BuildContext context, List<T> chosen, List<BulkAction<T>> shown, double width) {
    // what the count, All and the X need first; the buttons that do not fit beside them go into the menu (small phones, large text)
    final text = MediaQuery.textScalerOf(context).scale(15) / 15;
    final room = ((width - 14 - 46 - 100 * text.clamp(1.0, 2.0)) / 48).floor().clamp(1, max);
    final inBar = shown.length > room ? shown.take(room - 1).toList() : shown;
    final menu = shown.length > room ? shown.skip(room - 1).toList() : <BulkAction<T>>[];
    final count = width < 320 ? '${controller.count}' : '${controller.count} selected';
    return Container(
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(color: Ex.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: kCardBorder)),
      child: Row(
        children: [
          Tip(icon: LucideIcons.x, label: 'Done', hint: 'End the selection', onPressed: controller.clear),
          const SizedBox(width: 6),
          Expanded(
            child: Row(
              children: [
                Flexible(child: Text(count, semanticsLabel: '${controller.count} selected', maxLines: 1, overflow: TextOverflow.ellipsis, style: Ex.text(size: 15, weight: FontWeight.w600))),
                const SizedBox(width: 2),
                TextButton(style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8), minimumSize: const Size(44, 44)), onPressed: controller.all, child: Text(controller.allSelected ? 'None' : 'All')),
              ],
            ),
          ),
          for (final a in inBar) ...[Tip(icon: a.icon, label: a.label, danger: a.danger, onPressed: () => runBulk<T>(context, a, chosen, controller)), const SizedBox(width: 6)],
          if (menu.isNotEmpty)
            PopupMenuButton<BulkAction<T>>(
              tooltip: 'More',
              icon: const Icon(LucideIcons.ellipsis, size: 20),
              onSelected: (a) => runBulk<T>(context, a, chosen, controller),
              itemBuilder: (c) => [
                for (final a in menu)
                  PopupMenuItem(value: a, child: Row(children: [Icon(a.icon, size: 18, color: a.danger ? Ex.redInk : Ex.ink), const SizedBox(width: 10), Text(a.label, style: Ex.text(size: 14.5, color: a.danger ? Ex.redInk : Ex.ink))])),
              ],
            ),
        ],
      ),
    );
  }
}

/// Shows the selection bar in place of [row] (the tabs row) while something is selected, and the row otherwise.
class TabsOrSelection<T> extends StatelessWidget {
  const TabsOrSelection({super.key, required this.controller, required this.row, required this.actions, required this.rows});
  final SelectionController controller;
  final Widget row;
  final List<BulkAction<T>> actions;
  final List<T> Function() rows;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => AnimatedSwitcher(
      duration: const Duration(milliseconds: 160),
      child: controller.active ? SelectionBar<T>(key: const ValueKey('selection'), controller: controller, actions: actions, rows: rows) : KeyedSubtree(key: const ValueKey('row'), child: row),
    ),
  );
}

/// The words of a report: "12 moved, 1 not: already placed". [why] counts the reasons rows did not work.
String bulkReport(String done, int worked, Map<String, int> why) {
  final failed = why.values.fold<int>(0, (a, b) => a + b);
  final head = '$worked $done';
  if (failed == 0) return head;
  final reasons = why.entries.map((e) => e.key).toSet().take(2).join('; ');
  return worked == 0 ? '$failed not $done: $reasons' : '$head, $failed not: $reasons';
}

/// Runs [a] on the chosen rows that may have it: asks (and says "3 of 5 will be changed" with the reasons), does them one by one with the
/// same per-row function, and tells the result once. The selection ends when it is done.
Future<void> runBulk<T>(BuildContext context, BulkAction<T> a, List<T> chosen, SelectionController selection) async {
  final ok = [for (final r in chosen) if (a.reason(r) == null) r];
  final skipped = <String, int>{};
  for (final r in chosen) {
    final why = a.reason(r);
    if (why != null) skipped[why] = (skipped[why] ?? 0) + 1;
  }
  if (ok.isEmpty) {
    toast(skipped.keys.take(2).join('; '), bad: true);
    return;
  }
  final partial = ok.length < chosen.length;
  if (a.ask != null || partial) {
    final ask = a.ask;
    final names = ask == null ? '' : _names(ok.map(ask.names).toList());
    final body = [
      if (partial) '${ok.length} of ${chosen.length} will be changed.',
      if (ask != null) '$names${a.total == null ? '' : '\nTotal: ${a.total!(ok)}'}',
      if (partial) [for (final e in skipped.entries) '${e.value} not: ${e.key}'].join('\n'),
    ].join('\n\n');
    final yes = await confirm(context, title: ask?.title ?? a.label, body: body, yes: ask?.yes ?? a.label, danger: a.danger);
    if (!yes) return;
  }
  var worked = 0;
  final why = <String, int>{...skipped};
  if (a.batch != null) {
    final e = await a.batch!(ok);
    if (e == bulkCancelled) return;
    if (e == bulkTold) return selection.clear();
    if (e is Map<String, int>) {
      worked = ok.length - e.values.fold<int>(0, (x, n) => x + n);
      e.forEach((k, n) => why[k] = (why[k] ?? 0) + n);
    } else if (e == null) {
      worked = ok.length;
    } else {
      why['$e'] = (why['$e'] ?? 0) + ok.length;
    }
  } else {
    for (final r in ok) {
      final e = await a.run!(r);
      if (e == null) {
        worked++;
      } else {
        why[e] = (why[e] ?? 0) + 1;
      }
    }
  }
  selection.clear();
  final report = bulkReport(a.done, worked, why);
  worked == 0 ? toast(report, bad: true) : done(report);
}

String _names(List<String> names) => names.length <= 4 ? names.join(', ') : '${names.take(3).join(', ')} and ${names.length - 3} more';

/// A row that is not an [Item] (a row of a table on wide screens) made selectable the same way: a long press selects, then a tap selects or
/// unselects; a mark shows on hover (in the place of the photo); ctrl or cmd + click and shift + click work. Without a [SelectionHost] above it,
/// it is just a tappable row. Rows of one table all keep the same room at the left ([slot] wide, with a gap), so the columns line up.
class SelectableBox extends StatefulWidget {
  const SelectableBox({super.key, required this.id, required this.child, this.onTap, this.leading, this.padding = const EdgeInsets.symmetric(horizontal: 16)});
  final Object? id;
  final Widget child;
  final VoidCallback? onTap;

  /// A person's photo, at the left (the mark takes its place while the row is marked).
  final Widget? leading;
  final EdgeInsetsGeometry padding;

  /// The room at the left of a row: the photo or mark, and the gap after it.
  static const slot = 44.0;

  /// Whether rows of a table under [context] keep that room (a photo or a selection mark may be there).
  static bool room(BuildContext context, {bool photos = false}) => photos || SelectionScope.maybeOf(context) != null;
  @override
  State<SelectableBox> createState() => _SelectableBoxState();
}

class _SelectableBoxState extends State<SelectableBox> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final sc = widget.id == null ? null : SelectionScope.maybeOf(context);
    final keep = SelectionScope.maybeOf(context) != null || widget.leading != null;
    Widget slot(Widget? w) => keep ? SizedBox(width: SelectableBox.slot, child: Align(alignment: Alignment.centerLeft, child: w)) : const SizedBox.shrink();
    if (sc == null) {
      return InkWell(
        onTap: widget.onTap,
        child: Padding(
          padding: widget.padding,
          child: Row(children: [slot(widget.leading), Expanded(child: widget.child)]),
        ),
      );
    }
    final id = widget.id!;
    final on = sc.contains(id);
    final marked = on || sc.active || _hover;
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: Material(
        color: on ? Ex.tealSoft : Colors.transparent,
        child: InkWell(
          onLongPress: () => sc.toggle(id),
          onTap: () {
            if (sc.active || _modifier || _shift) {
              if (_shift && sc.active) {
                sc.rangeTo(id);
              } else {
                sc.toggle(id);
              }
            } else {
              widget.onTap?.call();
            }
          },
          child: Padding(
            padding: widget.padding,
            child: Row(children: [slot(marked ? _Mark(on: on, onTap: () => sc.toggle(id)) : widget.leading), Expanded(child: widget.child)]),
          ),
        ),
      ),
    );
  }
}
