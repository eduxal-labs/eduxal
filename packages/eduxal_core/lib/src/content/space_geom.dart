// Answer spaces as drawing primitives in millimetres (A4 units: lines 8 mm apart, grid squares
// 5 mm, graph sizes in cm). The paper PDF draws them at true size; the screen scales them keeping
// their shape. One geometry, two painters, so screen and paper always match.

import 'dart:math' as math;

import '../api/client.dart' show Json;
import 'model.dart';

sealed class Prim {
  const Prim();
}

/// A line; [weight] in mm, [tone] 0 = black … 1 = white.
class PLine extends Prim {
  const PLine(this.x1, this.y1, this.x2, this.y2, {this.weight = 0.25, this.tone = 0.45});
  final double x1, y1, x2, y2, weight, tone;
}

class PRect extends Prim {
  const PRect(this.x, this.y, this.w, this.h, {this.weight = 0.3, this.tone = 0.35, this.radius = 0});
  final double x, y, w, h, weight, tone, radius;
}

class PCircle extends Prim {
  const PCircle(this.x, this.y, this.r, {this.weight = 0.3, this.tone = 0.3});
  final double x, y, r, weight, tone;
}

/// Text placed with its box's top-left at (x, y) (or centred on x when [centre]); [size] in pt.
class PText extends Prim {
  const PText(this.x, this.y, this.text, {this.size = 9, this.centre = false, this.right = false, this.bold = false, this.width});
  final double x, y, size;
  final String text;
  final bool centre, right, bold;
  final double? width;
}

class Shape {
  Shape(this.height, this.prims);
  final double height;
  final List<Prim> prims;
}

const lineGap = 8.0; // mm between ruled lines
const square = 5.0; // mm grid square

String _num(num v) => v == v.roundToDouble() ? '${v.round()}' : v.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '');

/// The primitives of one space at [width] mm wide. `choice` is drawn with the options (see
/// views.dart / paper_pdf.dart), so it has no shape here.
Shape spaceShape(Space s, double width) {
  final p = <Prim>[];
  switch (s.kind) {
    case 'lines':
      final n = s.n('lines', 4).clamp(1, 40);
      for (var i = 1; i <= n; i++) {
        p.add(PLine(0, i * lineGap, width, i * lineGap));
      }
      return Shape(n * lineGap + 2, p);
    case 'answer':
      final w = switch (s.s('width')) {
        'full' => width,
        'half' => width / 2,
        _ => 45.0,
      };
      final before = s.s('before') ?? '', after = s.s('after') ?? '';
      // right-aligned like a printed exam: "Answer = ______ litres"
      final afterW = after.isEmpty ? 0.0 : after.length * 1.9 + 3;
      final x2 = width - afterW;
      final x1 = math.max(0.0, x2 - w);
      if (before.isNotEmpty) p.add(PText(x1 - 2, 4.4, before, right: true));
      p.add(PLine(x1, 9, x2, 9, weight: 0.3, tone: 0.2));
      if (after.isNotEmpty) p.add(PText(x2 + 2, 4.4, after));
      return Shape(12, p);
    case 'digits':
      final n = s.n('count', 3).clamp(1, 20);
      final dec = s.j['decimal'] == null ? null : s.n('decimal', 0);
      final sign = s.j['sign'] == true;
      const bw = 7.0, bh = 9.0, gap = 1.5;
      var x = 0.0;
      if (sign) {
        p.add(PRect(x, 1, bw, bh, radius: 0.8));
        p.add(PText(x + bw / 2, -3.2, '±', size: 7, centre: true));
        x += bw + gap * 2;
      }
      for (var i = 0; i < n; i++) {
        if (dec != null && i == dec && i > 0) {
          p.add(PCircle(x + 0.6, bh - 0.4, 0.6, weight: 0.6, tone: 0));
          x += 2.4;
        }
        p.add(PRect(x, 1, bw, bh, radius: 0.8));
        x += bw + gap;
      }
      return Shape(bh + 3, p);
    case 'grid':
      final rows = s.n('rows', 6).clamp(1, 50);
      final cols = s.n('cols', (width / square).floor()).clamp(1, 36);
      final w = math.min(cols * square, width - (width % square));
      final h = rows * square;
      for (var r = 0; r <= rows; r++) {
        p.add(PLine(0, r * square, w, r * square, weight: 0.12, tone: 0.65));
      }
      for (var c = 0; c * square <= w + 0.01; c++) {
        p.add(PLine(c * square, 0, c * square, h, weight: 0.12, tone: 0.65));
      }
      return Shape(h + 2, p);
    case 'graph':
      return _graph(s, width);
    case 'box':
      final h = s.n('height', 6).clamp(1, 40) * lineGap;
      final w = s.s('width') == 'half' ? width / 2 : width;
      p.add(PRect(0, 0, w, h, radius: 1.5));
      return Shape(h + 2, p);
    case 'table':
      final cols = [for (final c in (s.j['columns'] as List?) ?? const []) '$c'];
      final rows = s.n('rows', 3).clamp(1, 30);
      final cells = [
        for (final r in (s.j['cells'] as List?) ?? const []) [for (final c in r as List) c?.toString()],
      ];
      final nc = math.max(1, cols.isNotEmpty ? cols.length : (cells.isEmpty ? 2 : cells.first.length));
      final cw = width / nc;
      const rh = 10.0;
      final head = cols.isEmpty ? 0.0 : 9.0;
      final h = head + rows * rh;
      p.add(PRect(0, 0, width, h, weight: 0.3, tone: 0.3));
      if (head > 0) {
        p.add(PRect(0, 0, width, head, weight: 0.3, tone: 0.3));
        for (var c = 0; c < nc; c++) {
          p.add(PText(c * cw + cw / 2, 2.4, c < cols.length ? cols[c] : '', bold: true, centre: true, width: cw - 2));
        }
      }
      for (var r = 1; r < rows; r++) {
        p.add(PLine(0, head + r * rh, width, head + r * rh, weight: 0.25, tone: 0.4));
      }
      for (var c = 1; c < nc; c++) {
        p.add(PLine(c * cw, 0, c * cw, h, weight: 0.25, tone: 0.4));
      }
      for (var r = 0; r < math.min(rows, cells.length); r++) {
        for (var c = 0; c < math.min(nc, cells[r].length); c++) {
          final v = cells[r][c];
          if (v != null) p.add(PText(c * cw + cw / 2, head + r * rh + 3, v.replaceAll(r'$', ''), centre: true, width: cw - 2));
        }
      }
      return Shape(h + 2, p);
    case 'numberline':
      final lo = s.d('min', 0), hi = s.d('max', 10);
      final step = s.d('step', 1) <= 0 ? 1.0 : s.d('step', 1);
      const pad = 6.0, y = 8.0;
      final len = width - 2 * pad;
      p.add(PLine(pad - 3, y, width - pad + 3, y, weight: 0.35, tone: 0.1));
      final n = ((hi - lo) / step).round().clamp(1, 200);
      for (var i = 0; i <= n; i++) {
        final x = pad + len * i / n;
        p.add(PLine(x, y - 2, x, y + 2, weight: 0.3, tone: 0.1));
        p.add(PText(x, y + 3.2, _num(lo + step * i), size: 7.5, centre: true));
      }
      return Shape(16, p);
    case 'none':
    case 'choice':
      return Shape(0, p);
    default:
      return Shape(4 * lineGap + 2, [for (var i = 1; i <= 4; i++) PLine(0, i * lineGap, width, i * lineGap)]);
  }
}

Shape _graph(Space s, double avail) {
  final p = <Prim>[];
  final wcm = s.d('width', 10).clamp(2, 18), hcm = s.d('height', 8).clamp(2, 25);
  final x = s.axis('x'), y = s.axis('y');
  const left = 8.0, top = 4.0; // room for y labels and the y axis name
  final w = math.min(wcm * 10, avail - left - 6), h = hcm * 10;
  // millimetre paper: 1 mm faint, 5 mm light, 10 mm firm
  for (var i = 0; i <= w + 0.01; i++) {
    final major = i % 10 == 0, mid = i % 5 == 0;
    p.add(PLine(left + i, top, left + i, top + h, weight: major ? 0.18 : (mid ? 0.12 : 0.06), tone: major ? 0.55 : (mid ? 0.65 : 0.8)));
  }
  for (var j = 0; j <= h + 0.01; j++) {
    final major = j % 10 == 0, mid = j % 5 == 0;
    p.add(PLine(left, top + j, left + w, top + j, weight: major ? 0.18 : (mid ? 0.12 : 0.06), tone: major ? 0.55 : (mid ? 0.65 : 0.8)));
  }
  var bottom = top + h;
  if (x != null && y != null) {
    double ax(Json a, String k, double d) => (a[k] as num?)?.toDouble() ?? d;
    final x0 = ax(x, 'min', 0), x1 = ax(x, 'max', 10), xs = ax(x, 'step', 1);
    final y0 = ax(y, 'min', 0), y1 = ax(y, 'max', 10), ys = ax(y, 'step', 1);
    double px(double v) => left + (v - x0) / (x1 - x0) * w;
    double py(double v) => top + h - (v - y0) / (y1 - y0) * h;
    final ox = px(0.0.clamp(x0, x1)), oy = py(0.0.clamp(y0, y1));
    p.add(PLine(left, oy, left + w, oy, weight: 0.4, tone: 0));
    p.add(PLine(ox, top, ox, top + h, weight: 0.4, tone: 0));
    if (xs > 0) {
      for (var v = x0; v <= x1 + 1e-9; v += xs) {
        if (v.abs() < 1e-9 && y0 < 0) continue;
        p.add(PLine(px(v), oy - 1, px(v), oy + 1, weight: 0.3, tone: 0));
        p.add(PText(px(v), oy + 1.4, _num(v), size: 6.5, centre: true));
      }
    }
    if (ys > 0) {
      for (var v = y0; v <= y1 + 1e-9; v += ys) {
        if (v.abs() < 1e-9) continue;
        p.add(PLine(ox - 1, py(v), ox + 1, py(v), weight: 0.3, tone: 0));
        p.add(PText(ox - 1.6, py(v) - 1.4, _num(v), size: 6.5, right: true));
      }
    }
    if (x['label'] != null) p.add(PText(left + w + 1.5, oy - 2, '${x['label']}', size: 8, bold: true));
    if (y['label'] != null) p.add(PText(ox + 1.5, top - 4, '${y['label']}', size: 8, bold: true));
    bottom = math.max(bottom, oy + 5);
  }
  return Shape(bottom + 2, p);
}
