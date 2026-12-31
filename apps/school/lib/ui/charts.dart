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

// ---- Charts for reading numbers (the analysis of exams): lines, bars, grades side by side, spreads and a grid of values. ----
// Same style as above: flat colours, no gradients, brand tokens from Ex. They read in light and in dark, and without colour: every value is
// written (on the mark or beside it), series differ in line style and marker as well as colour, and every chart has a plain-words summary
// for screen readers and names for its axes.

/// The colours of a chart for the surface it is on.
class Viz {
  const Viz(this.dark);
  final bool dark;
  static Viz of(BuildContext context) => Viz(Theme.of(context).brightness == Brightness.dark);

  Color get ink => dark ? const Color(0xFFE8EAF2) : Ex.ink;
  Color get muted => dark ? const Color(0xFFB4BACF) : Ex.muted;
  Color get grid => dark ? const Color(0x33FFFFFF) : Ex.line;
  Color get track => dark ? const Color(0x26FFFFFF) : Ex.paper3;
  Color get surface => dark ? const Color(0xFF1B1F3A) : Ex.white;

  /// The first and second series: blue and orange, apart for everyone, and drawn with different markers too.
  Color get main => dark ? const Color(0xFF6AB7FF) : const Color(0xFF0B5CAD);
  Color get other => dark ? const Color(0xFFFFB454) : const Color(0xFFB35400);
  Color get good => dark ? const Color(0xFF4FD1B5) : Ex.tealInk;
  Color get bad => dark ? const Color(0xFFFF8A80) : Ex.redInk;

  static const _light = [Color(0xFF0072B2), Color(0xFF56B4E9), Color(0xFFF0B000), Color(0xFFD55E00)];
  static const _dark = [Color(0xFF4DA3E0), Color(0xFF8CCBF2), Color(0xFFF2C14E), Color(0xFFF08040)];

  /// The colour of band [i] of [n], 0 the best: blue through yellow to vermillion. Never relied on alone: bands are named where they are drawn.
  Color band(int i, int n) {
    final p = dark ? _dark : _light;
    if (n <= 1) return p.first;
    final t = i / (n - 1) * (p.length - 1);
    final a = t.floor().clamp(0, p.length - 1), b = (a + 1).clamp(0, p.length - 1);
    return Color.lerp(p[a], p[b], t - a)!;
  }

  /// A text colour that reads on [c].
  Color on(Color c) => c.computeLuminance() > 0.38 ? const Color(0xFF111633) : Colors.white;

  /// A sequential colour for a value 0 to 1 (low = pale, high = deep blue).
  Color scale(double t) => Color.lerp(dark ? const Color(0xFF2A3050) : const Color(0xFFEAF2FA), dark ? const Color(0xFF4DA3E0) : const Color(0xFF0B5CAD), t.clamp(0.0, 1.0))!;
}

enum Mark { circle, square, diamond, triangle }

/// One line of a [LineChart]. Values are percents (0 to 100); a null leaves a gap.
class LineSeries {
  const LineSeries(this.name, this.values, {this.color, this.dashed = false, this.mark = Mark.circle, this.dashedFrom, this.label = true});
  final String name;
  final List<double?> values;
  final Color? color;

  /// A whole line drawn dashed; or only from this point on (a forecast).
  final bool dashed;
  final int? dashedFrom;
  final Mark mark;

  /// Write the value at each point (when there are few points).
  final bool label;
}

/// Lines over a row of named points (exams), with a value axis in percent, gridlines, a goal line and a shaded range. [summary] is said by screen readers.
class LineChart extends StatelessWidget {
  const LineChart({
    super.key,
    required this.series,
    required this.labels,
    required this.summary,
    this.height = 210,
    this.yTitle = 'Mean, %',
    this.xTitle,
    this.goal,
    this.goalLabel,
    this.rangeAt,
    this.range,
    this.low,
    this.high,
  });
  final List<LineSeries> series;
  final List<String> labels;
  final String summary;
  final double height;
  final String yTitle;
  final String? xTitle;
  final double? goal;
  final String? goalLabel;

  /// A shaded band of values at one point (a forecast's range): the point, and the low and high of it.
  final int? rangeAt;
  final (double, double)? range;

  /// The value axis limits; chosen from the values when null.
  final double? low, high;

  @override
  Widget build(BuildContext context) {
    final v = Viz.of(context);
    final scaler = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3);
    return Semantics(
      label: summary,
      container: true,
      child: ExcludeSemantics(
        child: SizedBox(
          height: height + (xTitle == null ? 0 : 18),
          width: double.infinity,
          child: CustomPaint(painter: _LinePainter(this, v, scaler)),
        ),
      ),
    );
  }
}

class _LinePainter extends CustomPainter {
  _LinePainter(this.c, this.v, this.scaler);
  final LineChart c;
  final Viz v;
  final TextScaler scaler;

  TextPainter _text(String s, {double size = 11.5, Color? color, FontWeight weight = FontWeight.w500, TextAlign align = TextAlign.left}) => TextPainter(
    text: TextSpan(text: s, style: Ex.text(size: size, color: color ?? v.muted, weight: weight)),
    textDirection: TextDirection.ltr,
    textScaler: scaler,
    textAlign: align,
    maxLines: 1,
  )..layout();

  @override
  void paint(Canvas canvas, Size size) {
    final all = <double>[for (final s in c.series) for (final x in s.values) ?x, ?c.goal, if (c.range != null) ...[c.range!.$1, c.range!.$2]];
    var lo = c.low ?? (all.isEmpty ? 0 : all.reduce(math.min));
    var hi = c.high ?? (all.isEmpty ? 100 : all.reduce(math.max));
    final span0 = hi - lo;
    final step = span0 <= 12 ? 2.0 : span0 <= 30 ? 5.0 : span0 <= 60 ? 10.0 : 20.0;
    if (c.low == null) lo = math.max(0, ((lo - 3) / step).floor() * step);
    if (c.high == null) hi = math.min(100, ((hi + 3) / step).ceil() * step);
    if (hi - lo < step * 2) hi = lo + step * 2;
    final ticks = <double>[for (var t = lo; t <= hi + 0.001; t += step) t];
    final labelW = ticks.map((t) => _text(t.toStringAsFixed(0)).width).fold(0.0, math.max);
    final titleH = _text(c.yTitle, size: 11).height;
    final xH = _text('Ag', size: 11.5).height + 8;
    final plot = Rect.fromLTRB(labelW + 10, titleH + 8, size.width - 12, c.xTitle == null ? size.height - xH : size.height - xH - 18);
    if (plot.width < 20 || plot.height < 20) return;
    final grid = Paint()
      ..color = v.grid
      ..strokeWidth = 1;
    double y(double val) => plot.bottom - (val - lo) / (hi - lo) * plot.height;
    final n = math.max(1, c.labels.length);
    double x(int i) => n == 1 ? plot.center.dx : plot.left + 14 + (plot.width - 28) * i / (n - 1);

    _text(c.yTitle, size: 11, color: v.muted, weight: FontWeight.w600).paint(canvas, Offset(0, 0));
    for (final t in ticks) {
      canvas.drawLine(Offset(plot.left, y(t)), Offset(plot.right, y(t)), grid);
      final tp = _text(t.toStringAsFixed(0));
      tp.paint(canvas, Offset(plot.left - 6 - tp.width, y(t) - tp.height / 2));
    }
    // the x labels: all of them when they fit, else every other, always the last
    final widths = [for (final s in c.labels) _text(s).width];
    final room = n == 1 ? plot.width : (plot.width - 28) / (n - 1);
    final widest = widths.isEmpty ? 0.0 : widths.reduce(math.max);
    var every = 1;
    while (widest * 0.9 > room * every && every < n) {
      every++;
    }
    for (var i = 0; i < n; i++) {
      if (i % every != 0 && i != n - 1) continue;
      if (i != n - 1 && i + every > n - 1 && (n - 1 - i) < every && every > 1) continue;
      final tp = _text(c.labels[i], align: TextAlign.center);
      final dx = (x(i) - tp.width / 2).clamp(0.0, size.width - tp.width);
      tp.paint(canvas, Offset(dx, plot.bottom + 6));
    }
    if (c.xTitle != null) {
      final tp = _text(c.xTitle!, size: 11, weight: FontWeight.w600);
      tp.paint(canvas, Offset(plot.center.dx - tp.width / 2, size.height - tp.height));
    }
    if (c.goal != null) {
      final gp = Paint()
        ..color = v.good
        ..strokeWidth = 1.5;
      _dash(canvas, Offset(plot.left, y(c.goal!)), Offset(plot.right, y(c.goal!)), gp, 6, 4);
      if (c.goalLabel != null) {
        final tp = _text(c.goalLabel!, color: v.good, weight: FontWeight.w700, size: 11);
        tp.paint(canvas, Offset(plot.right - tp.width, y(c.goal!) - tp.height - 1));
      }
    }
    if (c.rangeAt != null && c.range != null) {
      final cx = x(c.rangeAt!);
      final r = RRect.fromRectAndRadius(Rect.fromLTRB(cx - 11, y(c.range!.$2), cx + 11, y(c.range!.$1)), const Radius.circular(6));
      canvas.drawRRect(r, Paint()..color = v.main.withValues(alpha: 0.16));
      canvas.drawRRect(
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = v.main.withValues(alpha: 0.7),
      );
      for (final (val, above) in [(c.range!.$2, true), (c.range!.$1, false)]) {
        final tp = _text(val.toStringAsFixed(0), size: 10.5, color: v.main, weight: FontWeight.w700);
        tp.paint(canvas, Offset(cx - tp.width / 2 - (cx > plot.right - 30 ? 16 : 0), above ? y(val) - tp.height - 1 : y(val) + 1));
      }
    }
    var si = 0;
    for (final s in c.series) {
      final color = s.color ?? (si == 0 ? v.main : v.other);
      final pts = <int, Offset>{for (var i = 0; i < s.values.length && i < n; i++) if (s.values[i] != null) i: Offset(x(i), y(s.values[i]!.clamp(lo, hi)))};
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = si == 0 ? 2.6 : 2.0
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = color;
      final keys = pts.keys.toList()..sort();
      for (var k = 1; k < keys.length; k++) {
        final a = pts[keys[k - 1]]!, b = pts[keys[k]]!;
        final dashed = s.dashed || (s.dashedFrom != null && keys[k] >= s.dashedFrom!);
        dashed ? _dash(canvas, a, b, paint, 6, 5) : canvas.drawLine(a, b, paint);
      }
      final few = keys.length <= 8;
      for (final i in keys) {
        final p = pts[i]!;
        final hollow = s.dashedFrom != null && i >= s.dashedFrom!;
        _mark(canvas, p, s.mark, color, hollow ? v.surface : color, v.surface, si == 0 ? 5.0 : 4.2);
        if (s.label && (few || i == keys.last)) {
          final tp = _text(s.values[i]!.toStringAsFixed(0), size: 11, color: si == 0 ? v.ink : color, weight: FontWeight.w700);
          final up = si == 0;
          tp.paint(canvas, Offset((p.dx - tp.width / 2).clamp(plot.left, size.width - tp.width), up ? p.dy - tp.height - 7 : p.dy + 7));
        }
      }
      si++;
    }
  }

  void _mark(Canvas canvas, Offset p, Mark m, Color edge, Color fill, Color ring, double r) {
    final edgePaint = Paint()..color = edge;
    final fillPaint = Paint()..color = fill;
    final ringPaint = Paint()..color = ring;
    Path shape(double rr) => switch (m) {
      Mark.circle => (Path()..addOval(Rect.fromCircle(center: p, radius: rr))),
      Mark.square => (Path()..addRect(Rect.fromCenter(center: p, width: rr * 1.8, height: rr * 1.8))),
      Mark.diamond => (Path()..moveTo(p.dx, p.dy - rr * 1.25)..lineTo(p.dx + rr * 1.25, p.dy)..lineTo(p.dx, p.dy + rr * 1.25)..lineTo(p.dx - rr * 1.25, p.dy)..close()),
      Mark.triangle => (Path()..moveTo(p.dx, p.dy - rr * 1.2)..lineTo(p.dx + rr * 1.15, p.dy + rr * 0.9)..lineTo(p.dx - rr * 1.15, p.dy + rr * 0.9)..close()),
    };
    canvas.drawPath(shape(r + 1.6), ringPaint);
    canvas.drawPath(shape(r), edgePaint);
    if (fill != edge) canvas.drawPath(shape(r * 0.55), fillPaint);
  }

  void _dash(Canvas canvas, Offset a, Offset b, Paint paint, double on, double off) {
    final len = (b - a).distance;
    if (len == 0) return;
    final dir = (b - a) / len;
    for (var d = 0.0; d < len; d += on + off) {
      canvas.drawLine(a + dir * d, a + dir * math.min(d + on, len), paint);
    }
  }

  @override
  bool shouldRepaint(_LinePainter o) => o.c != c || o.v.dark != v.dark || o.scaler != scaler;
}

/// One bar of [HBars].
class BarRow {
  const BarRow(this.label, this.value, {this.note, this.before, this.color, this.sub, this.onTap});
  final String label;

  /// Percent, 0 to 100.
  final double? value;

  /// Written after the bar (the value if null).
  final String? note;

  /// A tick for another value (the exam before, last year).
  final double? before;
  final Color? color;

  /// A small line under the label.
  final String? sub;
  final VoidCallback? onTap;
}

/// Horizontal bars with the label above each bar (so long names wrap at any text size), the value written at the end, and a reference line.
class HBars extends StatelessWidget {
  const HBars({super.key, required this.rows, required this.summary, this.reference, this.referenceLabel, this.max = 100, this.axisTitle = 'Mean, %', this.beforeLabel, this.barHeight = 12});
  final List<BarRow> rows;
  final String summary;
  final double? reference;
  final String? referenceLabel;
  final double max;
  final String axisTitle;
  final String? beforeLabel;
  final double barHeight;

  @override
  Widget build(BuildContext context) {
    final v = Viz.of(context);
    return Semantics(
      label: summary,
      container: true,
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(axisTitle, style: Ex.text(size: 11, weight: FontWeight.w600, color: v.muted)),
            const SizedBox(height: 6),
            for (final r in rows) _row(context, v, r),
            if (reference != null || beforeLabel != null)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Wrap(
                  spacing: 14,
                  runSpacing: 2,
                  children: [
                    if (reference != null) Text('| ${referenceLabel ?? 'Reference'} ${reference!.toStringAsFixed(0)}%', style: Ex.text(size: 11.5, color: v.muted)),
                    if (beforeLabel != null) Text('◆ $beforeLabel', style: Ex.text(size: 11.5, color: v.muted)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _row(BuildContext context, Viz v, BarRow r) {
    final color = r.color ?? v.main;
    final body = Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(r.label, style: Ex.text(size: 13.5, weight: FontWeight.w600, color: v.ink)),
          if (r.sub != null) Text(r.sub!, style: Ex.text(size: 12, color: v.muted)),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: barHeight + 8,
                  child: CustomPaint(painter: _BarPainter(r.value, r.before, reference, max, color, v, barHeight)),
                ),
              ),
              const SizedBox(width: 10),
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 40),
                child: Text(r.note ?? (r.value == null ? '—' : '${r.value!.toStringAsFixed(0)}%'), textAlign: TextAlign.right, style: Ex.text(size: 13.5, weight: FontWeight.w700, color: v.ink)),
              ),
            ],
          ),
        ],
      ),
    );
    return r.onTap == null ? body : InkWell(onTap: r.onTap, child: body);
  }
}

class _BarPainter extends CustomPainter {
  _BarPainter(this.value, this.before, this.reference, this.max, this.color, this.v, this.h);
  final double? value, before, reference;
  final double max, h;
  final Color color;
  final Viz v;
  @override
  void paint(Canvas canvas, Size size) {
    final top = (size.height - h) / 2;
    final track = RRect.fromRectAndRadius(Rect.fromLTWH(0, top, size.width, h), Radius.circular(h / 2));
    canvas.drawRRect(track, Paint()..color = v.track);
    if (value != null) {
      final w = (size.width * value!.clamp(0, max) / max).clamp(h, size.width).toDouble();
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(0, top, w, h), Radius.circular(h / 2)), Paint()..color = color);
    }
    if (reference != null) {
      final rx = size.width * reference!.clamp(0, max) / max;
      canvas.drawLine(
        Offset(rx, top - 3),
        Offset(rx, top + h + 3),
        Paint()
          ..color = v.ink
          ..strokeWidth = 2,
      );
    }
    if (before != null) {
      final bx = size.width * before!.clamp(0, max) / max;
      final p = Path()
        ..moveTo(bx, top - 4)
        ..lineTo(bx + 5, top + h / 2)
        ..lineTo(bx, top + h + 4)
        ..lineTo(bx - 5, top + h / 2)
        ..close();
      canvas.drawPath(p, Paint()..color = v.surface);
      canvas.drawPath(
        p,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = v.other,
      );
    }
  }

  @override
  bool shouldRepaint(_BarPainter o) => o.value != value || o.before != before || o.reference != reference || o.color != color || o.v.dark != v.dark;
}

/// One part of a stacked bar.
class StackPart {
  const StackPart(this.label, this.value, this.color);
  final String label;
  final num value;
  final Color color;
}

/// A bar split in parts (how many students are in each grade), the count written in each part with its label, so it reads without colour.
class StackRow extends StatelessWidget {
  const StackRow({super.key, required this.label, required this.parts, this.height = 30, this.sub});
  final String label;
  final String? sub;
  final List<StackPart> parts;
  final double height;

  @override
  Widget build(BuildContext context) {
    final v = Viz.of(context);
    final total = parts.fold<num>(0, (a, p) => a + p.value);
    final scaler = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.4);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(label, style: Ex.text(size: 13.5, weight: FontWeight.w600, color: v.ink)),
          if (sub != null) Text(sub!, style: Ex.text(size: 12, color: v.muted)),
          const SizedBox(height: 4),
          LayoutBuilder(
            builder: (context, box) => ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                height: height * math.max(1, scaler.scale(1) * 0.9),
                child: total <= 0
                    ? Container(color: v.track, alignment: Alignment.center, child: Text(parts.isEmpty ? 'No grades are set up' : 'Nobody', style: Ex.text(size: 12, color: v.muted)))
                    : Row(
                        children: [
                          for (final p in parts)
                            if (p.value > 0)
                              Expanded(
                                flex: math.max(1, (p.value * 1000 / total).round()),
                                child: Container(
                                  color: p.color,
                                  alignment: Alignment.center,
                                  child: p.value * box.maxWidth / total >= 26
                                      ? Text(p.value * box.maxWidth / total >= 54 ? '${p.label} ${p.value}' : '${p.value}', maxLines: 1, overflow: TextOverflow.clip, style: Ex.text(size: 12, weight: FontWeight.w700, color: v.on(p.color)))
                                      : null,
                                ),
                              ),
                        ],
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A key to a stacked bar: each part's colour with its name.
class StackKey extends StatelessWidget {
  const StackKey(this.parts, {super.key});
  final List<(String, Color)> parts;
  @override
  Widget build(BuildContext context) {
    final v = Viz.of(context);
    return Wrap(
      spacing: 14,
      runSpacing: 4,
      children: [
        for (final p in parts)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(color: p.$2, borderRadius: BorderRadius.circular(3)),
              ),
              const SizedBox(width: 6),
              Text(p.$1, style: Ex.text(size: 12.5, color: v.muted)),
            ],
          ),
      ],
    );
  }
}

/// One row of [Spread]: the least, lower quarter, middle, upper quarter and most of a set of marks (percent), and its mean.
class SpreadRow {
  const SpreadRow(this.label, this.min, this.q1, this.median, this.q3, this.max, this.mean, {this.n});
  final String label;
  final double min, q1, median, q3, max, mean;
  final int? n;
}

/// The spread of marks as a line from the least to the most, a box over the middle half, a bar at the middle and a diamond at the mean, on a 0 to 100 axis.
class Spread extends StatelessWidget {
  const Spread({super.key, required this.rows, required this.summary});
  final List<SpreadRow> rows;
  final String summary;
  @override
  Widget build(BuildContext context) {
    final v = Viz.of(context);
    return Semantics(
      label: summary,
      container: true,
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Marks, %: least, middle half, most', style: Ex.text(size: 11, weight: FontWeight.w600, color: v.muted)),
            const SizedBox(height: 6),
            for (final r in rows)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(r.n == null ? r.label : '${r.label} · ${r.n} ${r.n == 1 ? 'student' : 'students'}', style: Ex.text(size: 13, weight: FontWeight.w600, color: v.ink)),
                    SizedBox(height: 30, child: CustomPaint(painter: _SpreadPainter(r, v, MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3)))),
                  ],
                ),
              ),
            const SizedBox(height: 2),
            Text('Box: the middle half of the students. Bar: the middle student. ◆ Mean.', style: Ex.text(size: 11.5, color: v.muted)),
          ],
        ),
      ),
    );
  }
}

class _SpreadPainter extends CustomPainter {
  _SpreadPainter(this.r, this.v, this.scaler);
  final SpreadRow r;
  final Viz v;
  final TextScaler scaler;
  @override
  void paint(Canvas canvas, Size size) {
    const pad = 22.0;
    double x(double p) => pad + (size.width - 2 * pad) * (p.clamp(0, 100)) / 100;
    final cy = 11.0;
    final line = Paint()
      ..color = v.muted
      ..strokeWidth = 1.6;
    canvas.drawLine(Offset(x(r.min), cy), Offset(x(r.max), cy), line);
    for (final e in [r.min, r.max]) {
      canvas.drawLine(Offset(x(e), cy - 5), Offset(x(e), cy + 5), line);
    }
    final box = RRect.fromRectAndRadius(Rect.fromLTRB(x(r.q1), cy - 8, math.max(x(r.q3), x(r.q1) + 2), cy + 8), const Radius.circular(4));
    canvas.drawRRect(box, Paint()..color = v.main.withValues(alpha: 0.28));
    canvas.drawRRect(
      box,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = v.main,
    );
    canvas.drawLine(
      Offset(x(r.median), cy - 8),
      Offset(x(r.median), cy + 8),
      Paint()
        ..color = v.ink
        ..strokeWidth = 2.6,
    );
    final d = Path()
      ..moveTo(x(r.mean), cy - 6)
      ..lineTo(x(r.mean) + 6, cy)
      ..lineTo(x(r.mean), cy + 6)
      ..lineTo(x(r.mean) - 6, cy)
      ..close();
    canvas.drawPath(d, Paint()..color = v.other);
    canvas.drawPath(
      d,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = v.surface,
    );
    void label(String s, double at, {bool right = false}) {
      final tp = TextPainter(text: TextSpan(text: s, style: Ex.text(size: 10.5, color: v.muted, weight: FontWeight.w600)), textDirection: TextDirection.ltr, textScaler: scaler)..layout();
      tp.paint(canvas, Offset((at - tp.width / 2).clamp(0.0, size.width - tp.width), size.height - tp.height));
    }
    label(r.min.toStringAsFixed(0), x(r.min));
    label(r.median.toStringAsFixed(0), x(r.median));
    label(r.max.toStringAsFixed(0), x(r.max));
  }

  @override
  bool shouldRepaint(_SpreadPainter o) => o.r != r || o.v.dark != v.dark;
}

/// A grid of values, each written in its cell and shaded by size (class by topic): reads without colour because the number is there.
class ValueGrid extends StatelessWidget {
  const ValueGrid({super.key, required this.columns, required this.rows, required this.summary, this.cell = 64, this.first = 130});
  final List<String> columns;

  /// A row name and its values in percent (null = no data).
  final List<(String, List<double?>)> rows;
  final String summary;
  final double cell;
  final double first;

  @override
  Widget build(BuildContext context) {
    final v = Viz.of(context);
    final scale = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.6).scale(1);
    final w = cell * math.max(1.0, scale * 0.9);
    final fw = first * math.max(1.0, scale * 0.9);
    Widget head(String s, double width) => SizedBox(
      width: width,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 4),
        child: Text(s, maxLines: 3, overflow: TextOverflow.ellipsis, textAlign: width == fw ? TextAlign.left : TextAlign.center, style: Ex.text(size: 11.5, weight: FontWeight.w600, color: v.muted)),
      ),
    );
    return Semantics(
      label: summary,
      container: true,
      child: ExcludeSemantics(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(crossAxisAlignment: CrossAxisAlignment.end, children: [head('', fw), for (final c in columns) head(c, w)]),
              for (final r in rows)
                Row(
                  children: [
                    SizedBox(
                      width: fw,
                      child: Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: Text(r.$1, maxLines: 2, overflow: TextOverflow.ellipsis, style: Ex.text(size: 13, weight: FontWeight.w600, color: v.ink)),
                      ),
                    ),
                    for (final x in r.$2)
                      Container(
                        width: w - 4,
                        height: 40 * math.max(1.0, scale * 0.8),
                        margin: const EdgeInsets.all(2),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(color: x == null ? v.track : v.scale(x / 100), borderRadius: BorderRadius.circular(6)),
                        child: Text(x == null ? '—' : '${x.round()}', style: Ex.text(size: 13, weight: FontWeight.w700, color: x == null ? v.muted : v.on(v.scale(x / 100)))),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
