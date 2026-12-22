// Drawing pieces for Home (copied from the Console overview, apps/staff/lib/pages/overview_widgets.dart; Ring renamed Donut): rings, sparklines, day bars, count-up numbers and a staggered reveal.
// Flat colours only (no gradients), brand tokens from Ex.

import 'dart:math' as math;

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;

/// Fades and lifts its child in after [delay], once.
class Reveal extends StatefulWidget {
  const Reveal({super.key, required this.child, this.delay = Duration.zero});
  final Widget child;
  final Duration delay;
  @override
  State<Reveal> createState() => _RevealState();
}

class _RevealState extends State<Reveal> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 520));
  late final _a = CurvedAnimation(parent: _c, curve: Curves.easeOutCubic);

  @override
  void initState() {
    super.initState();
    Future.delayed(widget.delay, () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _a,
    builder: (context, child) => Opacity(
      opacity: _a.value,
      child: Transform.translate(offset: Offset(0, 14 * (1 - _a.value)), child: child),
    ),
    child: widget.child,
  );
}

/// A whole number that counts up from 0 when it first shows.
class CountUp extends StatelessWidget {
  const CountUp(this.value, {super.key, required this.style, this.format});
  final int value;
  final TextStyle style;
  final String Function(int)? format;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: value.toDouble()),
    duration: const Duration(milliseconds: 900),
    curve: Curves.easeOutCubic,
    builder: (context, v, _) => Text((format ?? n)(v.round()), style: style),
  );
}

/// One slice of a ring.
class Slice {
  const Slice(this.value, this.color, this.label);
  final num value;
  final Color color;
  final String label;
}

/// A donut of slices that sweeps in; [center] sits in the hole.
class Donut extends StatelessWidget {
  const Donut({super.key, required this.slices, this.size = 56, this.stroke = 6, this.center});
  final List<Slice> slices;
  final double size;
  final double stroke;
  final Widget? center;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: const Duration(milliseconds: 1000),
    curve: Curves.easeOutCubic,
    builder: (context, t, _) => SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _DonutPainter(slices, stroke, t),
        child: center == null ? null : Center(child: center),
      ),
    ),
  );
}

class _DonutPainter extends CustomPainter {
  _DonutPainter(this.slices, this.stroke, this.t);
  final List<Slice> slices;
  final double stroke;
  final double t;
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromCircle(center: size.center(Offset.zero), radius: (size.shortestSide - stroke) / 2);
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = Ex.paper3;
    canvas.drawArc(rect, 0, math.pi * 2, false, track);
    final total = slices.fold<num>(0, (a, s) => a + s.value);
    if (total <= 0) return;
    final gap = slices.where((s) => s.value > 0).length > 1 ? 0.06 : 0.0;
    var start = -math.pi / 2;
    final full = math.pi * 2 * t;
    for (final s in slices) {
      if (s.value <= 0) continue;
      final sweep = full * s.value / total;
      final p = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..color = s.color;
      final draw = math.max(0.0, sweep - gap);
      if (draw > 0) canvas.drawArc(rect, start + gap / 2, draw, false, p);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter o) => o.t != t || o.slices != slices;
}

/// A line over weekly (or daily) totals that draws itself in, with a dot on the last point.
class Spark extends StatelessWidget {
  const Spark({super.key, required this.values, this.color = Ex.teal, this.height = 40});
  final List<int> values;
  final Color color;
  final double height;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: const Duration(milliseconds: 1100),
    curve: Curves.easeOutCubic,
    builder: (context, t, _) => SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(painter: _SparkPainter(values, color, t)),
    ),
  );
}

class _SparkPainter extends CustomPainter {
  _SparkPainter(this.values, this.color, this.t);
  final List<int> values;
  final Color color;
  final double t;
  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;
    final mx = math.max(1, values.reduce(math.max));
    final dx = size.width / (values.length - 1);
    Offset at(int i) => Offset(i * dx, size.height - 4 - (size.height - 8) * values[i] / mx);
    final path = Path()..moveTo(at(0).dx, at(0).dy);
    for (var i = 1; i < values.length; i++) {
      final a = at(i - 1), b = at(i);
      final mid = (a.dx + b.dx) / 2;
      path.cubicTo(mid, a.dy, mid, b.dy, b.dx, b.dy);
    }
    // Soft flat fill under the line.
    final fill = Path.from(path)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, size.width * t, size.height));
    canvas.drawPath(fill, Paint()..color = color.withValues(alpha: 0.10));
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round
        ..color = color,
    );
    canvas.restore();
    if (t > 0.98) {
      final last = at(values.length - 1);
      canvas.drawCircle(last, 4.5, Paint()..color = Ex.white);
      canvas.drawCircle(last, 3, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_SparkPainter o) => o.t != t || o.values != values;
}

/// Bars per day; each bar is split into a good part and a bad part (e.g. finished vs failed runs).
class DayBars extends StatelessWidget {
  const DayBars({super.key, required this.good, required this.bad, this.height = 40, this.color = Ex.teal});
  final List<int> good;
  final List<int> bad;
  final double height;
  final Color color;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: const Duration(milliseconds: 900),
    curve: Curves.easeOutBack,
    builder: (context, t, _) => SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(painter: _BarsPainter(good, bad, color, t.clamp(0, 1.1).toDouble())),
    ),
  );
}

class _BarsPainter extends CustomPainter {
  _BarsPainter(this.good, this.bad, this.color, this.t);
  final List<int> good, bad;
  final Color color;
  final double t;
  @override
  void paint(Canvas canvas, Size size) {
    final k = good.length;
    if (k == 0) return;
    var mx = 1;
    for (var i = 0; i < k; i++) {
      mx = math.max(mx, good[i] + bad[i]);
    }
    final w = size.width / k;
    final bw = math.min(14.0, w * 0.56);
    for (var i = 0; i < k; i++) {
      final x = i * w + (w - bw) / 2;
      final total = good[i] + bad[i];
      final r = const Radius.circular(4);
      if (total == 0) {
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, size.height - 3, bw, 3), r), Paint()..color = Ex.paper3);
        continue;
      }
      final h = (size.height - 2) * total / mx * t;
      final gh = h * good[i] / total;
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, size.height - h, bw, h), r), Paint()..color = Ex.red);
      if (gh > 0) canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, size.height - gh, bw, gh), r), Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_BarsPainter o) => o.t != t;
}

/// A small coloured dot and a label, for legends.
class LegendDot extends StatelessWidget {
  const LegendDot(this.color, this.text, {super.key});
  final Color color;
  final String text;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
      const SizedBox(width: 6),
      Flexible(
        child: Text(
          text,
          style: Ex.text(size: 12.5, color: Ex.muted),
          overflow: TextOverflow.ellipsis,
        ),
      ),
    ],
  );
}

/// Totals per bucket of [days] days, oldest first, for items with a `created` ms stamp.
List<int> buckets(Iterable<int> stamps, {int count = 8, int days = 7}) {
  final now = DateTime.now();
  final end = DateTime(now.year, now.month, now.day).add(const Duration(days: 1)).millisecondsSinceEpoch;
  final span = days * 86400000;
  final out = List<int>.filled(count, 0);
  for (final s in stamps) {
    final back = (end - s) ~/ span;
    if (back >= 0 && back < count) out[count - 1 - back]++;
  }
  return out;
}
