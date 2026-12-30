// The ten card designs, front and back. Each face is drawn on a fixed canvas of 856 x 539.8 (exactly the proportions of a bank card,
// 85.60 x 53.98 mm: one unit is a tenth of a millimetre) and scaled to fit, so a card looks the same on a phone, on a wide screen and on paper.
// On that canvas: margins of 40 (4 mm), a photo of 200 x 250 (20 x 25 mm), a logo of 90 to 110 (9 to 11 mm) and no writing under 20
// (5.7 points when printed); the name leads, then class and number, then the small labels.
// Text never grows with the device's text size (a card is an object, not a page), but a long name shrinks to fit its place.

import 'dart:math' as math;
import 'package:barcode/barcode.dart';
import 'package:eduxal_core/eduxal_core.dart' show Ex;
import 'package:flutter/widgets.dart';

import '../screens/student_id_national.dart';
import 'idcard_data.dart';

part 'idcard_designs_a.dart';
part 'idcard_designs_b.dart';

enum IdSide { front, back }

/// A card face, scaled to the room it is given.
class IdFace extends StatelessWidget {
  const IdFace({
    super.key,
    required this.card,
    required this.setting,
    required this.design,
    required this.side,
  });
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
              borderRadius: BorderRadius.circular(idCardRadius),
              child: DefaultTextStyle(
                style: Ex.text(size: 24, color: const Color(0xFF111827)),
                child: switch (design) {
                  1 => _modern(card, colors, setting, side),
                  2 => _bold(card, colors, setting, side),
                  3 => _clean(card, colors, setting, side),
                  4 => _national(card, colors, setting, side),
                  5 => _diagonal(card, colors, setting, side),
                  6 => _tall(card, colors, setting, side),
                  7 => _waves(card, colors, setting, side),
                  8 => _dark(card, colors, setting, side),
                  9 => _pattern(card, colors, setting, side),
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

TextStyle _body(
  double size,
  Color color, {
  FontWeight w = FontWeight.w500,
  double? spacing,
  double? height,
}) => Ex.text(
  size: size,
  weight: w,
  color: color,
  height: height,
).copyWith(letterSpacing: spacing);
TextStyle _head(
  double size,
  Color color, {
  FontWeight w = FontWeight.w800,
  double? spacing,
}) => Ex.heading(
  size: size,
  weight: w,
  color: color,
).copyWith(letterSpacing: spacing);

/// Text that shrinks (down to [min]) until it fits [lines] lines in [width].
class _Fit extends StatelessWidget {
  const _Fit(
    this.text, {
    required this.width,
    required this.style,
    this.lines = 1,
    this.min = 20,
  });
  final String text;
  final double width;
  final TextStyle style;
  final int lines;
  final double min;

  @override
  Widget build(BuildContext context) {
    final base = style.fontSize ?? 24;
    bool fits(double size, int n) {
      final p = TextPainter(
        text: TextSpan(
          text: text,
          style: style.copyWith(fontSize: size),
        ),
        maxLines: n,
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: width);
      final ok = !p.didExceedMaxLines;
      p.dispose();
      return ok;
    }

    // Shrink on one line first, down to 85 %; only then let it take more lines, starting a little smaller.
    var size = base, n = 1;
    while (size > min && size > base * 0.85 && !fits(size, 1)) {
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
    return SizedBox(
      width: width,
      child: Text(
        text,
        style: style.copyWith(fontSize: size),
        maxLines: n,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

/// [child] at [width], shrunk to fit if it is taller than the room it is given (a very long name or contact must never spill).
Widget _shrink(
  double width,
  Widget child, {
  Alignment alignment = Alignment.topLeft,
}) => FittedBox(
  fit: BoxFit.scaleDown,
  alignment: alignment,
  child: SizedBox(width: width, child: child),
);

/// One line of writing that is made smaller rather than cut or allowed to spill, when the room is short.
Widget _one(
  String text,
  TextStyle style, {
  Alignment alignment = Alignment.centerLeft,
}) => FittedBox(
  fit: BoxFit.scaleDown,
  alignment: alignment,
  child: Text(text, maxLines: 1, style: style),
);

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
      final img = Image.memory(
        card.logo!,
        width: size,
        height: size,
        fit: BoxFit.contain,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => _initialsMark(card.school, colors, size),
      );
      return plate
          ? Container(
              width: size,
              height: size,
              padding: EdgeInsets.all(size * 0.08),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFFFF),
                borderRadius: BorderRadius.circular(r),
              ),
              child: img,
            )
          : SizedBox(width: size, height: size, child: img);
    }
    return _initialsMark(card.school, colors, size, plate: plate);
  }
}

String _initials(String name) {
  final words = name
      .split(RegExp(r'\s+'))
      .where(
        (w) => RegExp(r'^[A-Za-z]').hasMatch(w) && w[0] == w[0].toUpperCase(),
      )
      .toList();
  if (words.isEmpty)
    return name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();
  return words.take(2).map((w) => w[0]).join().toUpperCase();
}

Widget _initialsMark(
  String school,
  IdColors c,
  double size, {
  bool plate = false,
}) {
  final bg = plate ? const Color(0xFFFFFFFF) : c.main;
  return Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(size * 0.2),
      border: plate ? null : Border.all(color: c.second, width: size * 0.04),
    ),
    child: Text(
      _initials(school),
      style: _head(size * 0.38, plate ? c.mainInk : c.onMain),
    ),
  );
}

/// The student's photo, or their initials, in a shape.
class _Photo extends StatelessWidget {
  const _Photo(
    this.card,
    this.colors, {
    required this.width,
    required this.height,
    this.radius = 18,
    this.circle = false,
    this.border,
    this.borderWidth = 0,
  });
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
        ? Image.memory(
            card.photo!,
            width: width - 2 * borderWidth,
            height: height - 2 * borderWidth,
            fit: BoxFit.cover,
            gaplessPlayback: true,
            errorBuilder: (_, _, _) => _initialsBox(),
          )
        : _initialsBox();
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        shape: shape,
        borderRadius: br,
        border: borderWidth > 0
            ? Border.all(color: border ?? colors.main, width: borderWidth)
            : null,
        color: const Color(0xFFE5E7EB),
      ),
      clipBehavior: Clip.antiAlias,
      child: inner,
    );
  }

  Widget _initialsBox() {
    final bg = Color.lerp(colors.main, const Color(0xFFFFFFFF), 0.78)!;
    return Container(
      width: width - 2 * borderWidth,
      height: height - 2 * borderWidth,
      alignment: Alignment.center,
      color: bg,
      child: Text(
        _initials(card.name),
        style: _head(
          math.min(width, height) * 0.38,
          inkOnPaper(colors.main, paper: bg),
        ),
      ),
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
      decoration: BoxDecoration(
        color: const Color(0xFFFFFFFF),
        borderRadius: BorderRadius.circular(size * 0.05),
        border: frame == null ? null : Border.all(color: frame!, width: 3),
      ),
      child: CustomPaint(
        painter: _QrPainter(data),
        size: Size(size - 2 * pad, size - 2 * pad),
      ),
    );
  }
}

class _QrPainter extends CustomPainter {
  _QrPainter(this.data);
  final String data;
  @override
  void paint(Canvas canvas, Size size) {
    final bars = Barcode.qrCode(
      errorCorrectLevel: BarcodeQRCorrectionLevel.medium,
    ).make(data, width: size.width, height: size.height);
    final paint = Paint()..color = const Color(0xFF000000);
    for (final b in bars) {
      if (b is BarcodeBar && b.black)
        canvas.drawRect(Rect.fromLTWH(b.left, b.top, b.width, b.height), paint);
    }
  }

  @override
  bool shouldRepaint(_QrPainter old) => old.data != data;
}

/// A label over a value, the way a card prints a field.
class _Field extends StatelessWidget {
  const _Field(
    this.label,
    this.value, {
    required this.width,
    required this.labelColor,
    required this.valueColor,
    this.valueSize = 28,
  });
  final String label, value;
  final double width, valueSize;
  final Color labelColor, valueColor;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label.toUpperCase(),
          maxLines: 1,
          style: _body(20, labelColor, w: FontWeight.w700, spacing: 1.6),
        ),
        const SizedBox(height: 2),
        _Fit(
          value,
          width: width,
          lines: 3,
          style: _head(valueSize, valueColor, w: FontWeight.w700),
          min: 20,
        ),
      ],
    ),
  );
}

/// Label and value cells in two columns, in the order given.
Widget _grid(
  List<(String, String)> rows, {
  required double col,
  double gap = 24,
  double rowGap = 12,
  required Widget Function(String label, String value, double width) cell,
}) => Column(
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
            if (i + 1 < rows.length) ...[
              SizedBox(width: gap),
              cell(rows[i + 1].$1, rows[i + 1].$2, col),
            ],
          ],
        ),
      ),
  ],
);

/// Three coloured stripes (the school's colours), as a bar across.
Widget _stripes(IdColors c, {required double thickness}) {
  const parts = [5, 3, 2];
  final cols = [c.main, c.second, c.third];
  return Row(
    children: [
      for (var i = 0; i < 3; i++)
        Expanded(
          flex: parts[i],
          child: SizedBox(
            height: thickness,
            child: ColoredBox(color: cols[i]),
          ),
        ),
    ],
  );
}

String _contactLine(IdCard card) => card.contact ?? '';

/// Back of a card: what to do if found, the school's contact. [ink] is the text colour, [muted] the quiet colour.
Widget _foundText(
  IdCard card, {
  double? width,
  required Color ink,
  required Color muted,
  required Color line,
  double size = 22,
}) {
  final contact = _contactLine(card);
  return SizedBox(
    width: width,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'IF FOUND',
          style: _body(20, muted, w: FontWeight.w800, spacing: 2),
        ),
        const SizedBox(height: 6),
        Text(
          'Please return this card to the school named on the front, or hand it in at any school.',
          maxLines: 4,
          overflow: TextOverflow.ellipsis,
          style: _body(size, ink, w: FontWeight.w600, height: 1.25),
        ),
        if (contact.isNotEmpty) ...[
          const SizedBox(height: 14),
          Text(
            'CONTACT',
            style: _body(20, muted, w: FontWeight.w800, spacing: 2),
          ),
          const SizedBox(height: 4),
          Text(
            contact,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: _body(size + 2, ink, w: FontWeight.w700, height: 1.2),
          ),
        ],
      ],
    ),
  );
}

Widget _signature(double? width, {required Color ink, required Color line}) =>
    SizedBox(
      width: width,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(height: 2, color: line),
          const SizedBox(height: 5),
          _one('Signature of student', _body(20, ink, w: FontWeight.w600)),
        ],
      ),
    );
