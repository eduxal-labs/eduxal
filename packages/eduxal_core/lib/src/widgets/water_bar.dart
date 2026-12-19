// A bottom navigation bar drawn as water. Its top edge is a liquid surface with a smooth crest
// under the active tab; the active tab floats on the crest in an ink circle, the others sit lower,
// "submerged". When the tab changes the crest travels to it with a springy overshoot, tabs rise as
// the crest passes under them, and the gentle ripple on the surface swells for a moment.
// One ticker drives everything; with reduced motion the crest jumps and the surface is still.

import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import '../theme.dart';

class WaterBar extends StatefulWidget {
  const WaterBar({super.key, required this.items, required this.selected, required this.onSelected});

  /// Icon and label of each tab, left to right.
  final List<(IconData, String)> items;

  /// The active tab, or -1 for none (the crest then rests flat and every tab is submerged).
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  State<WaterBar> createState() => _WaterBarState();
}

// Geometry (logical pixels, from the top of the bar).
const double _height = 80; // plus the bottom safe area
const double _surface = 32; // resting water line
const double _crest = 20; // how far the crest rises above the water line
const double _circle = 46; // active tab's circle
const double _floatY = 24; // centre of a fully lifted icon (on the crest)
const double _sunkY = 42; // centre of a submerged icon
const double _labelY = 66; // centre of the labels
const Duration _travel = Duration(milliseconds: 720);
// Eases in and out, overshooting a little past the tab before settling, like a swell rolling to a stop.
const Curve _roll = Cubic(0.45, 0, 0.25, 1.3);

// Colours: two solid teal tints for the water (no gradients), ink for the floating circle.
const Color _back = Color(0xFFBDEBE2); // far wave, a deeper tint showing above the near one
const Color _front = Ex.tealSoft; // near water, the bar's body
const Color _edge = Color(0xFF8FDCCD); // thin line on the near surface

class _Clock extends ChangeNotifier {
  void tick() => notifyListeners();
}

class _WaterBarState extends State<WaterBar> with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_onTick);
  final _clock = _Clock();
  Duration _now = Duration.zero;

  // Crest position as a fraction of tab slots (0 = centre of the first tab).
  // The crest's last position outlives this state: a route change can rebuild the bar, and the
  // crest should still travel from where it was.
  static double? _carry;
  late double _pos = _carry ?? _rest(widget.selected);
  double _from = 0;
  double _to = 0;
  Duration? _moveStart;
  bool _still = false;

  double _rest(int i) => i < 0 ? (widget.items.length - 1) / 2 : i.toDouble();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _still = MediaQuery.disableAnimationsOf(context);
    if (!_still && _moveStart == null && _pos != _rest(widget.selected)) {
      _from = _pos;
      _to = _rest(widget.selected);
      _moveStart = _now;
    }
    if (_still) {
      _ticker.stop();
      _moveStart = null;
      _pos = _carry = _rest(widget.selected);
    } else if (!_ticker.isActive) {
      _ticker.start();
    }
  }

  @override
  void didUpdateWidget(WaterBar old) {
    super.didUpdateWidget(old);
    if (old.selected == widget.selected) return;
    if (_still) {
      _pos = _carry = _rest(widget.selected);
      _clock.tick();
      return;
    }
    _from = _pos;
    _to = _rest(widget.selected);
    _moveStart = _now;
    _lastEnd = null;
  }

  void _onTick(Duration t) {
    _now = t;
    final start = _moveStart;
    if (start != null) {
      final p = ((t - start).inMicroseconds / _travel.inMicroseconds).clamp(0.0, 1.0);
      _pos = _from + (_to - _from) * _roll.transform(p);
      _carry = _pos;
      if (p >= 1) {
        _moveStart = null;
        _lastEnd = t;
      }
    }
    _clock.tick();
  }

  /// 0..1: how stirred the water is (1 right as a move starts, fading over ~1.2 s).
  double get _stir {
    final start = _moveStart;
    final since = start == null ? null : (_now - start).inMilliseconds;
    if (since == null) return _afterglow();
    return 1 - (since / 1200).clamp(0.0, 1.0);
  }

  // Keeps the swell fading after the travel itself ends.
  Duration? _lastEnd;
  double _afterglow() {
    if (_lastEnd == null) return 0;
    final ms = (_now - _lastEnd!).inMilliseconds;
    return ms > 600 ? 0 : (1 - ms / 600) * 0.45;
  }

  @override
  void dispose() {
    _ticker.dispose();
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    final n = widget.items.length;
    return RepaintBoundary(
      child: SizedBox(
        height: _height + bottom,
        child: LayoutBuilder(
          builder: (context, box) {
            final slot = box.maxWidth / n;
            return AnimatedBuilder(
              animation: _clock,
              builder: (context, _) {
                final secs = _now.inMicroseconds / 1e6;
                final stir = _still ? 0.0 : _stir;
                final crestX = (_pos + 0.5) * slot;
                final lifted = widget.selected >= 0;
                final wave = _Wave(time: _still ? 0 : secs, stir: stir, crestX: crestX, crest: lifted ? _crest : 0, width: box.maxWidth);
                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned.fill(child: CustomPaint(painter: _WaterPainter(wave))),
                    // The float: one ink circle riding the crest, carried with it to the new tab.
                    if (lifted)
                      Positioned(
                        left: crestX - _circle / 2,
                        top: _floatY + wave.ripple(crestX) * 0.6 - _circle / 2,
                        width: _circle,
                        height: _circle,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: Ex.ink,
                            shape: BoxShape.circle,
                            boxShadow: [BoxShadow(color: Ex.ink.withValues(alpha: 0.22), blurRadius: 10, offset: const Offset(0, 4))],
                          ),
                        ),
                      ),
                    for (var i = 0; i < n; i++) _tab(i, slot, crestX, wave, lifted),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _tab(int i, double slot, double crestX, _Wave wave, bool lifted) {
    final (icon, label) = widget.items[i];
    final cx = (i + 0.5) * slot;
    // How much of the crest is under this tab: 1 on top of it, 0 a tab away.
    final d = (cx - crestX) / (slot * 0.55);
    final lift = lifted ? math.exp(-d * d) : 0.0;
    final active = i == widget.selected;
    final bob = wave.ripple(cx) * 0.6;
    final y = _sunkY + (_floatY - _sunkY) * lift + bob;
    final cover = ((lift - 0.55) / 0.3).clamp(0.0, 1.0); // white once the float is under it
    final iconColor = Color.lerp(Ex.tealInk.withValues(alpha: 0.62), Ex.white, cover)!;
    return Positioned(
      left: i * slot,
      width: slot,
      top: 0,
      height: _height,
      child: Semantics(
        button: true,
        selected: active,
        label: label,
        child: Tooltip(
          message: label,
          excludeFromSemantics: true,
          child: InkResponse(
            onTap: () => widget.onSelected(i),
            radius: 32,
            highlightShape: BoxShape.circle,
            splashColor: Ex.teal.withValues(alpha: 0.16),
            highlightColor: Colors.transparent,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  top: y - 11,
                  child: ExcludeSemantics(child: Icon(icon, size: 22, color: iconColor)),
                ),
                Positioned(
                  left: 2,
                  right: 2,
                  top: _labelY - 9,
                  child: ExcludeSemantics(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Ex.text(
                        size: 12,
                        weight: active ? FontWeight.w700 : FontWeight.w500,
                        color: active ? Ex.ink : Ex.tealInk.withValues(alpha: 0.72),
                      ),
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

/// The water surface at one moment: resting line, crest bump and travelling ripples.
class _Wave {
  const _Wave({required this.time, required this.stir, required this.crestX, required this.crest, required this.width});
  final double time;
  final double stir;
  final double crestX;
  final double crest;
  final double width;

  /// Ripple height at x (positive = down), for the near water.
  double ripple(double x, {double phase = 0}) {
    final amp = 2.2 + 4.5 * stir;
    final k = 2 * math.pi / 150;
    return amp * (0.6 * math.sin(k * x - time * 1.6 + phase) + 0.4 * math.sin(k * 1.9 * x + time * 1.1 + phase * 1.7));
  }

  /// Crest bump: a bell under the active tab, slightly wider at its foot so it reads as a swell.
  double bump(double x) {
    final d = (x - crestX) / 38;
    return crest * math.exp(-d * d);
  }

  double y(double x, {double phase = 0, double lift = 0}) => _surface - lift - bump(x) + ripple(x, phase: phase);
}

class _WaterPainter extends CustomPainter {
  _WaterPainter(this.w);
  final _Wave w;

  Path _body(Size s, double Function(double) top) {
    final p = Path()..moveTo(0, s.height);
    for (double x = 0; x <= s.width + 4; x += 4) {
      p.lineTo(x, top(x));
    }
    return p
      ..lineTo(s.width, s.height)
      ..close();
  }

  @override
  void paint(Canvas canvas, Size s) {
    // Far wave first: out of phase and a little higher, so its tint peeks above the near water.
    canvas.drawPath(_body(s, (x) => w.y(x, phase: 2.1, lift: 4)), Paint()..color = _back);
    final near = _body(s, (x) => w.y(x));
    canvas.drawPath(near, Paint()..color = _front);
    // A thin brighter line on the near surface only (not the sides or bottom).
    final edge = Path()..moveTo(0, w.y(0));
    for (double x = 4; x <= s.width + 4; x += 4) {
      edge.lineTo(x, w.y(x));
    }
    canvas.drawPath(
      edge,
      Paint()
        ..color = _edge
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
  }

  @override
  bool shouldRepaint(_WaterPainter old) => true;
}
