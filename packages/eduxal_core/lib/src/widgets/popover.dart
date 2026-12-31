// The one way the app opens something small next to a control: a quiet popover under it on wide screens, a sheet from the bottom
// on phones. Selects, menus and the date and time pickers all use it, so they open, close and look the same.

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// The white panel of a popover, a menu or a dialog: a hairline border and a small radius (no shadows).
BoxDecoration panelDecoration({double radius = Rad.menu}) => BoxDecoration(
  color: Ex.white,
  borderRadius: BorderRadius.circular(radius),
  border: Border.all(color: Ex.line3),
);

/// The rectangle of the widget behind [context] in the app's own area (what routes are laid out in; on a phone on its side that may start
/// beside the phone's buttons), or null when it has none yet.
Rect? rectOf(BuildContext context) {
  final box = context.findRenderObject();
  if (box is! RenderBox || !box.hasSize || !box.attached) return null;
  final area = Navigator.maybeOf(context, rootNavigator: true)?.overlay?.context.findRenderObject();
  return box.localToGlobal(Offset.zero, ancestor: area) & box.size;
}

class _PopLayout extends SingleChildLayoutDelegate {
  _PopLayout(this.anchor, this.screen, this.pad, this.width, this.maxHeight, this.alignEnd);
  final Rect anchor;
  final Size screen;
  final EdgeInsets pad;
  final double? width;
  final double maxHeight;
  final bool alignEnd;
  static const gap = 6.0;
  static const edge = 8.0;

  double get _below => screen.height - pad.bottom - edge - anchor.bottom - gap;
  double get _above => anchor.top - pad.top - edge - gap;
  // under the field when the whole panel fits there, else on the side with more room
  bool get _down => _below >= maxHeight || _below >= _above;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints c) {
    final w = (width ?? anchor.width).clamp(180.0, screen.width - 2 * edge);
    final room = _down ? _below : _above;
    return BoxConstraints(minWidth: w, maxWidth: w, maxHeight: room < maxHeight ? (room < 120 ? 120 : room) : maxHeight);
  }

  @override
  Offset getPositionForChild(Size size, Size child) {
    var x = alignEnd ? anchor.right - child.width : anchor.left;
    if (x + child.width > screen.width - edge) x = screen.width - edge - child.width;
    if (x < edge) x = edge;
    final y = _down ? anchor.bottom + gap : anchor.top - gap - child.height;
    return Offset(x, y.clamp(pad.top + edge, screen.height - pad.bottom - edge - child.height).toDouble());
  }

  @override
  bool shouldRelayout(_PopLayout old) => old.anchor != anchor || old.screen != screen || old.width != width || old.alignEnd != alignEnd;
}

class _PopRoute<T> extends PopupRoute<T> {
  _PopRoute({required this.anchor, required this.builder, required this.width, required this.maxHeight, required this.label, required this.alignEnd});
  final Rect anchor;
  final WidgetBuilder builder;
  final double? width;
  final double maxHeight;
  final String label;
  final bool alignEnd;

  @override
  Color? get barrierColor => null;
  @override
  bool get barrierDismissible => true;
  @override
  String? get barrierLabel => label;
  @override
  Duration get transitionDuration => const Duration(milliseconds: 140);
  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 90);

  @override
  Widget buildPage(BuildContext context, Animation<double> animation, Animation<double> secondary) {
    final media = MediaQuery.of(context);
    return CustomSingleChildLayout(
      delegate: _PopLayout(anchor, media.size, media.padding + EdgeInsets.only(bottom: media.viewInsets.bottom), width, maxHeight, alignEnd),
      child: FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
        child: ScaleTransition(
          alignment: Alignment.topCenter,
          scale: Tween(begin: 0.97, end: 1.0).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic)),
          child: Semantics(
            scopesRoute: true,
            explicitChildNodes: true,
            label: label,
            child: Material(type: MaterialType.transparency, child: DecoratedBox(decoration: panelDecoration(), child: ClipRRect(borderRadius: BorderRadius.circular(Rad.menu), child: builder(context)))),
          ),
        ),
      ),
    );
  }
}

/// Opens [builder] in a panel under (or, when there is no room, over) [anchor]. Back, Escape and a tap outside close it.
/// The content closes it with `Navigator.pop(context, value)`.
Future<T?> showExPopover<T>(BuildContext context, {required Rect anchor, required WidgetBuilder builder, double? width, double maxHeight = 380, String label = 'Choices', bool alignEnd = false}) =>
    Navigator.of(context, rootNavigator: true).push<T>(_PopRoute<T>(anchor: anchor, builder: builder, width: width, maxHeight: maxHeight, label: label, alignEnd: alignEnd));

/// A sheet from the bottom with the app's look: paper, rounded top, a grip, an optional [title].
Future<T?> showExSheet<T>(BuildContext context, {String? title, required WidgetBuilder builder, bool full = false, double? maxWidth}) => showModalBottomSheet<T>(
  context: context,
  constraints: maxWidth == null ? null : BoxConstraints(maxWidth: maxWidth),
  useRootNavigator: true,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  backgroundColor: Ex.paper,
  elevation: 0,
  shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(Rad.sheet))),
  builder: (c) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(c).bottom),
    child: ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(c).height * (full ? 0.92 : 0.86)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null) Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 8), child: Text(title, style: Ex.heading(size: 19))),
          Flexible(child: builder(c)),
        ],
      ),
    ),
  ),
);

/// Opens [builder] the way the screen asks: a popover next to [anchor] on wide screens, a sheet on phones. [anchor] is the widget that was
/// tapped (give the context of the control itself, not of the whole page).
Future<T?> showExChooser<T>(BuildContext anchor, {required String title, required WidgetBuilder builder, double? width, double maxHeight = 380, bool sheetFull = false}) {
  final r = rectOf(anchor);
  final media = MediaQuery.of(anchor);
  if (!isWide(anchor) || r == null) return showExSheet<T>(anchor, title: title, builder: builder, full: sheetFull);
  // a "control" that fills most of the screen (a page) has no sensible place to hang from: centre the panel instead
  final huge = r.width > media.size.width * 0.7 || r.height > media.size.height * 0.5;
  final at = huge ? Rect.fromCenter(center: Offset(media.size.width / 2, media.size.height * 0.28), width: width ?? 320, height: 1) : r;
  return showExPopover<T>(anchor, anchor: at, builder: builder, width: width, maxHeight: maxHeight, label: title);
}

/// Moves a highlight with the arrow keys over [count] rows; Enter picks the highlighted one; Escape closes.
class ListKeys extends StatelessWidget {
  const ListKeys({super.key, required this.child, required this.count, required this.hot, required this.onHot, required this.onPick, this.onClose});
  final Widget child;
  final int count;
  /// The highlighted row now (read when a key arrives, so two quick keys never see an old value).
  final int Function() hot;
  final ValueChanged<int> onHot;
  final VoidCallback onPick;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) => Focus(
    canRequestFocus: false,
    skipTraversal: true,
    onKeyEvent: (node, e) {
      if (e is KeyUpEvent) return KeyEventResult.ignored;
      final k = e.logicalKey;
      if (k == LogicalKeyboardKey.arrowDown && count > 0) {
        onHot((hot() + 1) % count);
        return KeyEventResult.handled;
      }
      if (k == LogicalKeyboardKey.arrowUp && count > 0) {
        onHot((hot() - 1 + count) % count);
        return KeyEventResult.handled;
      }
      if (k == LogicalKeyboardKey.enter || k == LogicalKeyboardKey.numpadEnter) {
        if (count > 0 && hot() >= 0) {
          onPick();
          return KeyEventResult.handled;
        }
      }
      if (k == LogicalKeyboardKey.escape) {
        (onClose ?? () => Navigator.of(context).maybePop())();
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    },
    child: child,
  );
}
