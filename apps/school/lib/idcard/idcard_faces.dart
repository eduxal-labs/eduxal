// The five card designs, front and back. Each face is drawn on a fixed canvas of 856 x 540 (the proportions of a bank card,
// 85.6 x 54 mm: one unit is a tenth of a millimetre) and scaled to fit, so a card looks the same on a phone, on a wide screen and on paper.
// Text never grows with the device's text size (a card is an object, not a page), but a long name shrinks to fit its place.

import 'dart:math' as math;
import 'package:barcode/barcode.dart';
import 'package:eduxal_core/eduxal_core.dart' show Ex;
import 'package:flutter/widgets.dart';

import 'idcard_data.dart';

enum IdSide { front, back }

/// A card face, scaled to the room it is given.
class IdFace extends StatelessWidget {
  const IdFace({super.key, required this.card, required this.setting, required this.design, required this.side});
  final IdCard card;
  final IdSetting setting;

  /// Which design to draw (the setting's own, or one being tried).
  final int design;
  final IdSide side;

  @override
  Widget build(BuildContext context) {
    final colors = IdColors(setting.colors);
    return AspectRatio(
      aspectRatio: idCardWide / idCardHigh,
      child: MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
        child: FittedBox(
          fit: BoxFit.fill,
          child: SizedBox(
            width: idCardWide,
            height: idCardHigh,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(34),
              child: DefaultTextStyle(
                style: Ex.text(size: 24, color: const Color(0xFF111827)),
                child: switch (design) {
                  1 => _modern(card, colors, setting, side),
                  2 => _bold(card, colors, setting, side),
                  3 => _clean(card, colors, setting, side),
                  4 => _national(card, colors, setting, side),
                  _ => _classic(card, colors, setting, side),
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---- small parts ----

TextStyle _body(double size, Color color, {FontWeight w = FontWeight.w500, double? spacing, double? height}) => Ex.text(size: size, weight: w, color: color, height: height).copyWith(letterSpacing: spacing);
TextStyle _head(double size, Color color, {FontWeight w = FontWeight.w800, double? spacing}) => Ex.heading(size: size, weight: w, color: color).copyWith(letterSpacing: spacing);

/// Text that shrinks (down to [min]) until it fits [lines] lines in [width].
class _Fit extends StatelessWidget {
  const _Fit(this.text, {required this.width, required this.style, this.lines = 1, this.min = 14});
  final String text;
  final double width;
  final TextStyle style;
  final int lines;
  final double min;

  @override
  Widget build(BuildContext context) {
    final base = style.fontSize ?? 24;
    bool fits(double size, int n) {
      final p = TextPainter(text: TextSpan(text: text, style: style.copyWith(fontSize: size)), maxLines: n, textDirection: TextDirection.ltr)..layout(maxWidth: width);
      final ok = !p.didExceedMaxLines;
      p.dispose();
      return ok;
    }

    // Shrink on one line first, down to 70 %; only then let it take more lines, starting a little smaller.
    var size = base, n = 1;
    while (size > min && size > base * 0.7 && !fits(size, 1)) {
      size -= 1;
    }
    if (lines > 1 && !fits(size, 1)) {
      n = lines;
      size = math.max(min, base * 0.86);
      while (size > min && !fits(size, n)) {
        size -= 1;
      }
    } else if (!fits(size, 1)) {
      while (size > min && !fits(size, 1)) {
        size -= 1;
      }
    }
    return SizedBox(width: width, child: Text(text, style: style.copyWith(fontSize: size), maxLines: n, overflow: TextOverflow.ellipsis));
  }
}

/// The school's logo, or its initials on the main colour.
class _Logo extends StatelessWidget {
  const _Logo(this.card, this.colors, this.size, {this.plate = false});
  final IdCard card;
  final IdColors colors;
  final double size;

  /// A white plate behind the logo, for logos with a transparent background on a coloured band.
  final bool plate;
  @override
  Widget build(BuildContext context) {
    final r = size * 0.2;
    if (card.logo != null) {
      final img = Image.memory(card.logo!, width: size, height: size, fit: BoxFit.contain, gaplessPlayback: true, errorBuilder: (_, _, _) => _initialsMark(card.school, colors, size));
      return plate
          ? Container(
              width: size,
              height: size,
              padding: EdgeInsets.all(size * 0.08),
              decoration: BoxDecoration(color: const Color(0xFFFFFFFF), borderRadius: BorderRadius.circular(r)),
              child: img,
            )
          : SizedBox(width: size, height: size, child: img);
    }
    return _initialsMark(card.school, colors, size, plate: plate);
  }
}

String _initials(String name) {
  final words = name.split(RegExp(r'\s+')).where((w) => RegExp(r'^[A-Za-z]').hasMatch(w) && w[0] == w[0].toUpperCase()).toList();
  if (words.isEmpty) return name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();
  return words.take(2).map((w) => w[0]).join().toUpperCase();
}

Widget _initialsMark(String school, IdColors c, double size, {bool plate = false}) {
  final bg = plate ? const Color(0xFFFFFFFF) : c.main;
  return Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(size * 0.2), border: plate ? null : Border.all(color: c.second, width: size * 0.04)),
    child: Text(_initials(school), style: _head(size * 0.38, plate ? c.mainInk : c.onMain)),
  );
}

/// The student's photo, or their initials, in a shape.
class _Photo extends StatelessWidget {
  const _Photo(this.card, this.colors, {required this.width, required this.height, this.radius = 18, this.circle = false, this.border, this.borderWidth = 0});
  final IdCard card;
  final IdColors colors;
  final double width, height, radius, borderWidth;
  final bool circle;
  final Color? border;

  @override
  Widget build(BuildContext context) {
    final shape = circle ? BoxShape.circle : BoxShape.rectangle;
    final br = circle ? null : BorderRadius.circular(radius);
    final inner = card.photo != null
        ? Image.memory(card.photo!, width: width - 2 * borderWidth, height: height - 2 * borderWidth, fit: BoxFit.cover, gaplessPlayback: true, errorBuilder: (_, _, _) => _initialsBox())
        : _initialsBox();
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(shape: shape, borderRadius: br, border: borderWidth > 0 ? Border.all(color: border ?? colors.main, width: borderWidth) : null, color: const Color(0xFFE5E7EB)),
      clipBehavior: Clip.antiAlias,
      child: circle ? ClipOval(child: inner) : inner,
    );
  }

  Widget _initialsBox() {
    final bg = Color.lerp(colors.main, const Color(0xFFFFFFFF), 0.78)!;
    return Container(
      width: width - 2 * borderWidth,
      height: height - 2 * borderWidth,
      alignment: Alignment.center,
      color: bg,
      child: Text(_initials(card.name), style: _head(math.min(width, height) * 0.38, inkOnPaper(colors.main, paper: bg))),
    );
  }
}

/// The QR code, on a white square with a quiet border so it scans.
class _Qr extends StatelessWidget {
  const _Qr(this.data, this.size, {this.frame});
  final String data;
  final double size;
  final Color? frame;
  @override
  Widget build(BuildContext context) {
    final pad = size * 0.07;
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(pad),
      decoration: BoxDecoration(color: const Color(0xFFFFFFFF), borderRadius: BorderRadius.circular(size * 0.05), border: frame == null ? null : Border.all(color: frame!, width: 3)),
      child: CustomPaint(painter: _QrPainter(data), size: Size(size - 2 * pad, size - 2 * pad)),
    );
  }
}

class _QrPainter extends CustomPainter {
  _QrPainter(this.data);
  final String data;
  @override
  void paint(Canvas canvas, Size size) {
    final bars = Barcode.qrCode(errorCorrectLevel: BarcodeQRCorrectionLevel.medium).make(data, width: size.width, height: size.height);
    final paint = Paint()..color = const Color(0xFF000000);
    for (final b in bars) {
      if (b is BarcodeBar && b.black) canvas.drawRect(Rect.fromLTWH(b.left, b.top, b.width, b.height), paint);
    }
  }

  @override
  bool shouldRepaint(_QrPainter old) => old.data != data;
}

/// A label over a value, the way a card prints a field.
class _Field extends StatelessWidget {
  const _Field(this.label, this.value, {required this.width, required this.labelColor, required this.valueColor, this.valueSize = 30, this.labelSize = 17});
  final String label, value;
  final double width, valueSize, labelSize;
  final Color labelColor, valueColor;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label.toUpperCase(), maxLines: 1, style: _body(labelSize, labelColor, w: FontWeight.w700, spacing: 1.6)),
        const SizedBox(height: 2),
        _Fit(value, width: width, style: _head(valueSize, valueColor, w: FontWeight.w700), min: 16),
      ],
    ),
  );
}

/// Label and value cells in two columns, in the order given.
Widget _grid(List<(String, String)> rows, {required double col, double gap = 24, double rowGap = 12, required Widget Function(String label, String value, double width) cell}) => Column(
  crossAxisAlignment: CrossAxisAlignment.start,
  mainAxisSize: MainAxisSize.min,
  children: [
    for (var i = 0; i < rows.length; i += 2)
      Padding(
        padding: EdgeInsets.only(bottom: i + 2 < rows.length ? rowGap : 0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            cell(rows[i].$1, rows[i].$2, col),
            if (i + 1 < rows.length) ...[SizedBox(width: gap), cell(rows[i + 1].$1, rows[i + 1].$2, col)],
          ],
        ),
      ),
  ],
);

/// Three coloured stripes (the school's colours), as a bar across or down.
Widget _stripes(IdColors c, {required double thickness, bool across = true, List<int> parts = const [5, 3, 2]}) {
  final cols = [c.main, c.second, c.third];
  return Flex(
    direction: across ? Axis.horizontal : Axis.vertical,
    children: [
      for (var i = 0; i < 3; i++) Expanded(flex: parts[i], child: SizedBox(width: across ? null : thickness, height: across ? thickness : null, child: ColoredBox(color: cols[i]))),
    ],
  );
}

String _contactLine(IdCard card) => card.contact ?? '';

/// Back of a card: what to do if found, the school's contact, the signature line. [ink] is the text colour, [muted] the quiet colour.
Widget _foundText(IdCard card, {required double width, required Color ink, required Color muted, required Color line, double size = 25}) {
  final contact = _contactLine(card);
  return SizedBox(
    width: width,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('IF FOUND', style: _body(18, muted, w: FontWeight.w800, spacing: 2)),
        const SizedBox(height: 6),
        Text('Please return this card to the school named on the front, or hand it in at any school.', maxLines: 3, overflow: TextOverflow.ellipsis, style: _body(size, ink, w: FontWeight.w600, height: 1.25)),
        if (contact.isNotEmpty) ...[
          const SizedBox(height: 14),
          Text('CONTACT', style: _body(18, muted, w: FontWeight.w800, spacing: 2)),
          const SizedBox(height: 4),
          Text(contact, maxLines: 2, overflow: TextOverflow.ellipsis, style: _body(size, ink, w: FontWeight.w700, height: 1.2)),
        ],
      ],
    ),
  );
}

Widget _signature(double width, {required Color ink, required Color line, String label = 'Signature of student'}) => SizedBox(
  width: width,
  child: Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(height: 2, color: line),
      const SizedBox(height: 5),
      Text(label, style: _body(18, ink, w: FontWeight.w600)),
    ],
  ),
);

// ---- 0 Classic: a coloured header, photo at the left ----

Widget _classic(IdCard card, IdColors c, IdSetting s, IdSide side) {
  const paper = Color(0xFFFFFFFF);
  final header = Container(
    height: 128,
    color: c.main,
    padding: const EdgeInsets.symmetric(horizontal: 36),
    child: Row(
      children: [
        _Logo(card, c, 84, plate: true),
        const SizedBox(width: 22),
        Expanded(
          child: Align(alignment: Alignment.centerLeft, child: _Fit(card.school, width: 520, lines: 2, style: _head(36, c.onMain), min: 20)),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
          decoration: BoxDecoration(color: c.second, borderRadius: BorderRadius.circular(40)),
          child: Text('STUDENT ID', style: _head(22, c.onSecond, spacing: 1.8)),
        ),
      ],
    ),
  );
  if (side == IdSide.back) {
    return ColoredBox(
      color: paper,
      child: Column(
        children: [
          Container(
            height: 76,
            color: c.main,
            padding: const EdgeInsets.symmetric(horizontal: 36),
            child: Row(children: [Expanded(child: _Fit(card.school, width: 560, style: _head(28, c.onMain), min: 16)), Text('STUDENT ID', style: _head(22, c.onMain, spacing: 1.8))]),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(36, 28, 36, 20),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Qr(card.code, 262, frame: c.main),
                  const SizedBox(width: 34),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _foundText(card, width: 450, ink: const Color(0xFF111827), muted: c.mainInk, line: c.main),
                        const Spacer(),
                        _signature(450, ink: const Color(0xFF4B5563), line: const Color(0xFF111827)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: 14, child: _stripes(c, thickness: 14)),
        ],
      ),
    );
  }
  final rows = card.rows;
  return ColoredBox(
    color: paper,
    child: Column(
      children: [
        header,
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(36, 26, 36, 18),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Photo(card, c, width: 214, height: 268, radius: 18, border: c.main, borderWidth: 5),
                const SizedBox(width: 34),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _Fit(card.name, width: 534, lines: 2, style: _head(50, const Color(0xFF111827)), min: 22),
                      const SizedBox(height: 14),
                      const SizedBox(height: 4),
                      _grid(rows, col: 255, rowGap: 16, cell: (l, v, w) => _Field(l, v, width: w, labelColor: c.mainInk, valueColor: const Color(0xFF111827), valueSize: 30, labelSize: 18)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        SizedBox(height: 14, child: _stripes(c, thickness: 14)),
      ],
    ),
  );
}

// ---- 1 Modern: a colour panel with a round photo ----

Widget _modern(IdCard card, IdColors c, IdSetting s, IdSide side) {
  final panel = Container(
    width: side == IdSide.front ? 292 : 236,
    decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [c.main, darker(c.main, 0.3)])),
    child: Stack(
      children: [
        Positioned(right: -70, top: -70, child: Container(width: 190, height: 190, decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xFFFFFFFF).withValues(alpha: 0.1)))),
        Positioned(left: -60, bottom: -80, child: Container(width: 210, height: 210, decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xFFFFFFFF).withValues(alpha: 0.07)))),
        Positioned.fill(
          child: side == IdSide.front
            ? Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _Photo(card, c, width: 196, height: 196, circle: true, border: c.second, borderWidth: 7),
                  const SizedBox(height: 22),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                    decoration: BoxDecoration(color: const Color(0xFFFFFFFF), borderRadius: BorderRadius.circular(40)),
                    child: Text('No. ${card.number}', style: _head(26, c.mainInk)),
                  ),
                ],
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _Logo(card, c, 120, plate: true),
                  const SizedBox(height: 22),
                  Padding(padding: const EdgeInsets.symmetric(horizontal: 24), child: Text('STUDENT ID', textAlign: TextAlign.center, style: _head(23, textOn(darker(c.main, 0.15)), spacing: 1.4))),
                ],
              ),
        ),
      ],
    ),
  );
  final right = side == IdSide.front
      ? Padding(
          padding: const EdgeInsets.fromLTRB(40, 30, 36, 26),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _Logo(card, c, 48),
                  const SizedBox(width: 14),
                  Expanded(child: _Fit(card.school, width: 380, style: _head(25, c.mainInk), lines: 2, min: 15)),
                ],
              ),
              const SizedBox(height: 12),
              Text('STUDENT ID', style: _body(19, c.secondInk, w: FontWeight.w800, spacing: 3)),
              const Spacer(),
              _Fit(card.name, width: 480, lines: 2, style: _head(46, const Color(0xFF111827)), min: 22),
              Container(margin: const EdgeInsets.symmetric(vertical: 14), height: 6, width: 90, decoration: BoxDecoration(color: c.second, borderRadius: BorderRadius.circular(3))),
              _grid(card.rows.skip(1).toList(), col: 226, gap: 26, rowGap: 12, cell: (l, v, w) => _Field(l, v, width: w, labelColor: const Color(0xFF6B7280), valueColor: const Color(0xFF111827), valueSize: 27)),
            ],
          ),
        )
      : Padding(
          padding: const EdgeInsets.fromLTRB(36, 34, 30, 26),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Qr(card.code, 210),
              const SizedBox(width: 26),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _foundText(card, width: 300, ink: const Color(0xFF111827), muted: c.mainInk, line: c.main, size: 21),
                    const Spacer(),
                    _signature(300, ink: const Color(0xFF4B5563), line: const Color(0xFF111827)),
                  ],
                ),
              ),
            ],
          ),
        );
  return ColoredBox(
    color: const Color(0xFFFFFFFF),
    child: Row(children: [if (side == IdSide.front) panel, Expanded(child: right), if (side == IdSide.back) panel]),
  );
}

// ---- 2 Bold: full colour with a big name ----

Widget _bold(IdCard card, IdColors c, IdSetting s, IdSide side) {
  final on = c.onMain;
  final soft = on.withValues(alpha: 0.78);
  final big = side == IdSide.front;
  final deco = [
    Positioned(right: big ? -120 : -190, bottom: big ? -150 : -200, child: Container(width: big ? 420 : 380, height: big ? 420 : 380, decoration: BoxDecoration(shape: BoxShape.circle, color: c.third.withValues(alpha: 0.55)))),
    Positioned(right: big ? 70 : -40, bottom: big ? -190 : -250, child: Container(width: big ? 330 : 300, height: big ? 330 : 300, decoration: BoxDecoration(shape: BoxShape.circle, color: c.second.withValues(alpha: 0.9)))),
  ];
  if (side == IdSide.back) {
    final plateInk = const Color(0xFF111827);
    return Stack(
      children: [
        ColoredBox(color: c.main, child: const SizedBox.expand()),
        ...deco,
        Padding(
          padding: const EdgeInsets.fromLTRB(40, 34, 40, 30),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Qr(card.code, 270),
              const SizedBox(width: 36),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
                      decoration: BoxDecoration(color: c.second, borderRadius: BorderRadius.circular(8)),
                      child: Text('STUDENT ID', style: _head(24, c.onSecond, spacing: 2.2)),
                    ),
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(color: const Color(0xFFFFFFFF), borderRadius: BorderRadius.circular(14)),
                      child: _foundText(card, width: 380, ink: plateInk, muted: c.mainInk, line: c.main, size: 22),
                    ),
                    const Spacer(),
                    _signature(300, ink: soft, line: on),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
  final rows = card.rows;
  return Stack(
    children: [
      ColoredBox(color: c.main, child: const SizedBox.expand()),
      ...deco,
      Padding(
        padding: const EdgeInsets.fromLTRB(40, 32, 40, 30),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _Logo(card, c, 58, plate: true),
                      const SizedBox(width: 16),
                      Expanded(child: _Fit(card.school, width: 400, lines: 2, style: _head(25, on), min: 15)),
                    ],
                  ),
                  const Spacer(),
                  _Fit(card.name, width: 500, lines: 2, style: _head(58, on, w: FontWeight.w900), min: 24),
                  const SizedBox(height: 12),
                  _grid(rows, col: 236, gap: 22, rowGap: 8, cell: (l, v, w) => _Field(l, v, width: w, labelColor: soft, valueColor: on, valueSize: 26, labelSize: 15)),
                ],
              ),
            ),
            const SizedBox(width: 24),
            Column(
              children: [
                _Photo(card, c, width: 218, height: 272, radius: 26, border: c.second, borderWidth: 8),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(color: c.second, borderRadius: BorderRadius.circular(8)),
                  child: Text('STUDENT ID', style: _head(20, c.onSecond, spacing: 1.6)),
                ),
              ],
            ),
          ],
        ),
      ),
    ],
  );
}

// ---- 3 Clean: white and quiet ----

Widget _clean(IdCard card, IdColors c, IdSetting s, IdSide side) {
  const ink = Color(0xFF111827), muted = Color(0xFF6B7280);
  final hair = Container(height: 1.5, color: const Color(0xFFE5E7EB));
  final top = Row(
    children: [
      _Logo(card, c, 54),
      const SizedBox(width: 16),
      Expanded(child: _Fit(card.school, width: 520, style: _head(26, c.mainInk, w: FontWeight.w700), lines: 2, min: 15)),
      Text('STUDENT ID', style: _body(20, ink, w: FontWeight.w800, spacing: 3.5)),
    ],
  );
  return Stack(
    children: [
      const ColoredBox(color: Color(0xFFFFFFFF), child: SizedBox.expand()),
      Positioned(left: 0, right: 0, top: 0, height: 10, child: ColoredBox(color: c.main)),
      Positioned(left: 0, top: 10, width: 120, height: 6, child: ColoredBox(color: c.second)),
      Positioned(right: 0, bottom: 0, width: 120, height: 8, child: ColoredBox(color: c.second)),
      Positioned(left: 0, right: 120, bottom: 0, height: 8, child: ColoredBox(color: c.main)),
      Padding(
        padding: const EdgeInsets.fromLTRB(44, 40, 44, 32),
        child: side == IdSide.front
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  top,
                  const SizedBox(height: 18),
                  hair,
                  const SizedBox(height: 20),
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _Fit(card.name, width: 520, lines: 2, style: _head(50, ink, w: FontWeight.w700), min: 22),
                              const SizedBox(height: 16),
                              for (final r in card.rows)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 11),
                                  child: Row(
                                    children: [
                                      SizedBox(width: 200, child: Text(r.$1, maxLines: 1, style: _body(23, muted, w: FontWeight.w600))),
                                      _Fit(r.$2, width: 320, style: _body(28, ink, w: FontWeight.w700), min: 15),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 24),
                        _Photo(card, c, width: 218, height: 272, radius: 6),
                      ],
                    ),
                  ),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  top,
                  const SizedBox(height: 18),
                  hair,
                  const SizedBox(height: 22),
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _Qr(card.code, 252, frame: const Color(0xFFE5E7EB)),
                        const SizedBox(width: 36),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _foundText(card, width: 440, ink: ink, muted: c.mainInk, line: ink),
                              const Spacer(),
                              _signature(440, ink: muted, line: ink),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    ],
  );
}

// ---- 4 National style: the general layout of a national ID card, as a school card ----
// Header line, photo at the left, label and value rows, fine wavy lines, coloured stripes. The school's name and logo stand where a
// state's name and arms would be, STUDENT ID is on both sides, and there is nothing a government card carries: no state name or arms,
// no national or serial number, no machine readable zone, no official signature or hologram. A line on the back says it is a school card.

class _WavesPainter extends CustomPainter {
  _WavesPainter(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    for (var k = 0; k < 26; k++) {
      final path = Path();
      final y0 = -30.0 + k * 24;
      final amp = 16 + (k % 4) * 3.0, len = 210 + (k % 5) * 18.0, shift = k * 37.0;
      path.moveTo(0, y0);
      for (double x = 0; x <= size.width; x += 8) {
        path.lineTo(x, y0 + amp * math.sin((x + shift) / len * 2 * math.pi) + 10 * math.sin((x - shift) / (len * 0.43) * 2 * math.pi));
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_WavesPainter old) => old.color != color;
}

Widget _national(IdCard card, IdColors c, IdSetting s, IdSide side) {
  const ink = Color(0xFF16181D), muted = Color(0xFF4A505C);
  final bg = Stack(
    children: [
      ColoredBox(color: Color.lerp(const Color(0xFFFFFFFF), c.main, 0.045)!, child: const SizedBox.expand()),
      Positioned.fill(child: CustomPaint(painter: _WavesPainter(Color.lerp(const Color(0xFFFFFFFF), c.main, 0.2)!.withValues(alpha: 0.55)))),
    ],
  );
  // The stripes down the right edge and under the header, in the school's colours where the flag's would be.
  final edge = Positioned(right: 0, top: 0, bottom: 0, width: 26, child: _stripes(c, thickness: 26, across: false, parts: const [5, 3, 2]));
  final header = Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      SizedBox(
        height: 92,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(36, 14, 62, 0),
          child: Row(
            children: [
              _Logo(card, c, 66),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Fit(card.school.toUpperCase(), width: 580, lines: 2, style: _head(27, c.mainInk, w: FontWeight.w800, spacing: 1.5), min: 14),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      Container(
        margin: const EdgeInsets.only(left: 36, right: 62),
        height: 38,
        child: Row(
          children: [
            Expanded(flex: 5, child: Container(color: c.main, alignment: Alignment.centerLeft, padding: const EdgeInsets.only(left: 16), child: Text('STUDENT ID', style: _head(23, c.onMain, spacing: 4)))),
            Expanded(flex: 3, child: ColoredBox(color: c.second, child: const SizedBox.expand())),
            Expanded(flex: 2, child: ColoredBox(color: c.third, child: const SizedBox.expand())),
          ],
        ),
      ),
    ],
  );
  if (side == IdSide.back) {
    final contact = _contactLine(card);
    return Stack(
      children: [
        bg,
        edge,
        Positioned(left: 0, right: 0, top: 0, child: header),
        Positioned(
          left: 36,
          right: 62,
          top: 152,
          bottom: 20,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Qr(card.code, 236, frame: c.main),
              const SizedBox(width: 30),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Fit(card.name.toUpperCase(), width: 500, style: _head(26, ink, w: FontWeight.w800, spacing: 0.4), min: 15),
                    const SizedBox(height: 4),
                    Text('ADMISSION NO. ${card.number}${card.klass == null ? '' : '   ·   ${card.klass!.toUpperCase()}'}', maxLines: 1, overflow: TextOverflow.ellipsis, style: _body(19, muted, w: FontWeight.w700, spacing: 0.8)),
                    const SizedBox(height: 14),
                    Text('IF FOUND', style: _body(17, c.mainInk, w: FontWeight.w800, spacing: 2)),
                    const SizedBox(height: 3),
                    Text('Please return this card to the school named on the front, or hand it in at any school.', maxLines: 2, overflow: TextOverflow.ellipsis, style: _body(21, ink, w: FontWeight.w600, height: 1.2)),
                    if (contact.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(contact, maxLines: 2, overflow: TextOverflow.ellipsis, style: _body(21, ink, w: FontWeight.w800, height: 1.2)),
                    ],
                    const Spacer(),
                    _signature(480, ink: muted, line: ink, label: "Holder's signature"),
                    const SizedBox(height: 8),
                    Text('School card. Not a government document.', style: _body(16, muted, w: FontWeight.w600, spacing: 0.3)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
  final rows = card.rows;
  Widget field(String l, String v, double w) => _Field(l, v, width: w, labelColor: c.mainInk, valueColor: ink, valueSize: 27, labelSize: 15);
  return Stack(
    children: [
      bg,
      edge,
      Positioned(left: 0, right: 0, top: 0, child: header),
      Positioned(
        left: 36,
        top: 150,
        child: _Photo(card, c, width: 214, height: 268, radius: 6, border: c.mainInk, borderWidth: 3),
      ),
      Positioned(
        left: 276,
        right: 62,
        top: 144,
        bottom: 18,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            field('Full name', card.name.toUpperCase(), 500),
            const SizedBox(height: 10),
            _grid(rows, col: 248, gap: 22, rowGap: 10, cell: (l, v, w) => field(l, v, w)),
          ],
        ),
      ),
    ],
  );
}
