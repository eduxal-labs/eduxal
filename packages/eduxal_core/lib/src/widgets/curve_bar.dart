// The phones' bottom navigation bar: a flat bar whose top edge dips into a smooth curve under the
// active tab, as if the active tab's circle were pressing into it. The active icon floats in an ink
// circle inside the dip; the other tabs sit flat. When the tab changes the dip slides to the new tab
// and the circle sinks a little mid-way, then rises into place. Reduced motion: it jumps.

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart' hide Icons;

import '../theme.dart';

class CurveBar extends StatefulWidget {
  const CurveBar({super.key, required this.items, required this.selected, required this.onSelected});

  /// Icon and label of each tab, left to right.
  final List<(IconData, String)> items;

  /// The active tab, or -1 for none (the bar is then flat).
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  State<CurveBar> createState() => _CurveBarState();
}

// Geometry, in logical pixels from the top of the widget.
const double _raise = 26; // room above the bar for the floating circle
const double _bar = 64; // the bar itself, plus the bottom safe area
const double _depth = 40; // how deep the dip goes
const double _half = 58; // half the dip's width
const double _circle = 48;
const double _circleY = _raise - 4; // centre of the circle at rest
const double _iconY = _raise + 22; // centre of a flat tab's icon
const double _labelY = _raise + 46; // centre of the labels
const Duration _slide = Duration(milliseconds: 460);

class _CurveBarState extends State<CurveBar> with SingleTickerProviderStateMixin {
  // The dip's last position survives rebuilds (a route change can recreate the bar).
  static double? _carry;
  late final AnimationController _c = AnimationController(vsync: this, duration: _slide);
  late double _from = _carry ?? widget.selected.toDouble();
  late double _to = widget.selected.toDouble();

  double get _t => Curves.easeOutCubic.transform(_c.value);
  double get _pos => _from + (_to - _from) * _t;

  @override
  void initState() {
    super.initState();
    _c.value = 1;
    final from = _carry;
    _carry = _to;
    // A route change may have rebuilt the bar: slide from where the dip was.
    if (from != null && from != _to && widget.selected >= 0) {
      _from = from;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _go(widget.selected, from: from);
      });
      _c.value = 0;
    }
  }

  @override
  void didUpdateWidget(CurveBar old) {
    super.didUpdateWidget(old);
    if (widget.selected != old.selected && widget.selected >= 0) _go(widget.selected, from: _pos);
  }

  void _go(int i, {required double from}) {
    _from = from;
    _to = i.toDouble();
    _carry = _to;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _c.value = 1;
    } else {
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    final n = widget.items.length;
    return SizedBox(
      height: _raise + _bar + bottom,
      child: LayoutBuilder(
        builder: (context, box) {
          final slot = box.maxWidth / n;
          return AnimatedBuilder(
            animation: _c,
            builder: (context, _) {
              final has = widget.selected >= 0;
              final cx = slot * (_pos + 0.5);
              // Mid-slide the circle sinks a little into the bar, then rises back.
              final sink = math.sin(math.pi * _c.value) * 14;
              final dip = has ? _depth : 0.0;
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(child: CustomPaint(painter: _BarPainter(cx: cx, depth: dip))),
                  for (var i = 0; i < n; i++)
                    Positioned(
                      left: slot * i,
                      width: slot,
                      top: _raise,
                      bottom: 0,
                      child: Semantics(
                        button: true,
                        selected: i == widget.selected,
                        label: widget.items[i].$2,
                        child: InkResponse(
                          onTap: () => widget.onSelected(i),
                          // Kept inside the tab's slot: a hover or splash circle must not bulge above the bar.
                          containedInkWell: true,
                          highlightShape: BoxShape.rectangle,
                          hoverColor: Colors.transparent,
                          child: Stack(
                            clipBehavior: Clip.none,
                            alignment: Alignment.topCenter,
                            children: [
                              // The flat icon fades away as the dip arrives under it.
                              Positioned(
                                top: _iconY - _raise - 11,
                                child: Opacity(
                                  opacity: (((cx - slot * (i + 0.5)).abs() / slot).clamp(0.0, 1.0)),
                                  child: Icon(widget.items[i].$1, size: 22, color: Ex.muted),
                                ),
                              ),
                              Positioned(
                                top: _labelY - _raise - 8,
                                // a long name (Departments, Administration) shrinks to its slot instead of running into the next tab's
                                child: SizedBox(
                                  width: slot - 2,
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      widget.items[i].$2,
                                      maxLines: 1,
                                      style: Ex.text(
                                        size: 11.5,
                                        weight: i == widget.selected ? FontWeight.w700 : FontWeight.w500,
                                        color: i == widget.selected ? Ex.ink : Ex.muted,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  if (has)
                    Positioned(
                      left: cx - _circle / 2,
                      top: _circleY - _circle / 2 + sink,
                      child: IgnorePointer(
                        child: Container(
                          width: _circle,
                          height: _circle,
                          decoration: BoxDecoration(
                            color: Ex.ink,
                            shape: BoxShape.circle,
                            boxShadow: [BoxShadow(color: Ex.ink.withValues(alpha: 0.22), blurRadius: 14, offset: const Offset(0, 6))],
                          ),
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 220),
                            transitionBuilder: (c, a) => ScaleTransition(scale: a, child: FadeTransition(opacity: a, child: c)),
                            child: Icon(widget.items[widget.selected].$1, key: ValueKey(widget.selected), size: 22, color: Ex.white),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _BarPainter extends CustomPainter {
  _BarPainter({required this.cx, required this.depth});
  final double cx;
  final double depth;

  @override
  void paint(Canvas canvas, Size size) {
    const top = _raise;
    final p = Path()
      ..moveTo(0, top)
      ..lineTo(cx - _half, top)
      ..cubicTo(cx - _half + 24, top, cx - 34, top + depth, cx, top + depth)
      ..cubicTo(cx + 34, top + depth, cx + _half - 24, top, cx + _half, top)
      ..lineTo(size.width, top);
    final body = Path.from(p)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawShadow(body, Ex.ink.withValues(alpha: 0.35), 6, false);
    canvas.drawPath(body, Paint()..color = Ex.white);
    canvas.drawPath(p, Paint()
      ..color = Ex.line3
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1);
  }

  @override
  bool shouldRepaint(_BarPainter old) => old.cx != cx || old.depth != depth;
}
