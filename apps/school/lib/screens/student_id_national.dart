// The 'National style' student identity card: front and back, drawn on one fixed ID-1 canvas
// (85.60 x 53.98 mm, corner radius 3.18 mm, 10 logical px per mm) and scaled as a whole, so the
// ratio never changes. A school card: the school's name and logo stand where a state's would
// not, 'STUDENT IDENTITY CARD' is on both sides, and it carries no government marks of any kind.
//
// Use: NationalIdCard(data: NationalIdData(...), back: false). Rows whose data is null or empty
// are left out and the rest closes up.
import 'dart:math' as math;

import 'package:barcode/barcode.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

/// ID-1 card size in millimetres, and the ratio that never changes.
const double kIdCardWidthMm = 85.60;
const double kIdCardHeightMm = 53.98;
const double kIdCornerMm = 3.18;
const double kIdRatio = kIdCardWidthMm / kIdCardHeightMm;

const double _w = 856.0; // 10 px per mm
const double _h = 539.8;
const double _r = 31.8;
const String _font = 'Roboto';
const Color _ink = Color(0xFF16202B);
const Color _muted = Color(0xFF59636F);

/// What the face needs; plain values, no database types.
class NationalIdData {
  const NationalIdData({
    required this.schoolName,
    required this.studentName,
    required this.admissionNo,
    required this.primary,
    required this.secondary,
    required this.tertiary,
    this.motto,
    this.logo,
    this.contact,
    this.address,
    this.photo,
    this.className,
    this.sex,
    this.dateOfBirth,
    this.house,
    this.residence,
    this.issued,
    this.validUntil,
    this.qr,
  });

  final String schoolName;
  final String? motto;
  final ImageProvider? logo; // null: the school's initials stand in
  final String? contact; // phone / e-mail line for 'If found'
  final String? address;
  final String studentName;
  final ImageProvider? photo;
  final String admissionNo;
  final String? className;
  final String? sex;
  final String? dateOfBirth; // already formatted
  final String? house;
  final String? residence; // 'Boarding' / 'Day'
  final String? issued;
  final String? validUntil;
  final Color primary, secondary, tertiary; // the three stripes, top to bottom
  final Widget? qr; // e.g. NationalIdQr('...'); null: left out
}

bool _has(String? s) => s != null && s.trim().isNotEmpty;

/// A QR code as a widget (white ground with quiet zone), for use as [NationalIdData.qr].
class NationalIdQr extends StatelessWidget {
  const NationalIdQr(this.data, {super.key});
  final String data;
  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Colors.white,
    child: Padding(
      padding: const EdgeInsets.all(4),
      child: CustomPaint(
        painter: _BarsPainter(Barcode.qrCode(), data),
        size: Size.infinite,
      ),
    ),
  );
}

class _BarsPainter extends CustomPainter {
  _BarsPainter(this.code, this.data);
  final Barcode code;
  final String data;
  @override
  void paint(Canvas canvas, Size size) {
    try {
      final p = Paint()
        ..color = Colors.black
        ..isAntiAlias = false;
      for (final e in code.make(
        data,
        width: size.width,
        height: size.height,
        drawText: false,
      )) {
        if (e is BarcodeBar && e.black) {
          canvas.drawRect(Rect.fromLTWH(e.left, e.top, e.width, e.height), p);
        }
      }
    } catch (_) {
      /* unencodable text: draw nothing rather than a wrong code */
    }
  }

  @override
  bool shouldRepaint(_BarsPainter o) => o.data != data;
}

/// The card face. [back] picks the side. Lays out at a fixed size and scales as a whole.
class NationalIdCard extends StatelessWidget {
  const NationalIdCard({super.key, required this.data, this.back = false});
  final NationalIdData data;
  final bool back;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.maybeOf(context) ?? const MediaQueryData();
    final face = _Pal(data);
    return MediaQuery(
      data: mq.copyWith(textScaler: TextScaler.noScaling),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: LayoutBuilder(
          builder: (context, k) {
            // the card takes the largest exact-ratio size that fits; a tight parent only places it
            var cw = k.maxWidth, ch = k.maxHeight;
            if (cw.isFinite && ch.isFinite) {
              cw = math.min(cw, ch * kIdRatio);
            } else if (!cw.isFinite) {
              cw = ch.isFinite ? ch * kIdRatio : _w;
            }
            ch = cw / kIdRatio;
            return Align(
              widthFactor: 1,
              heightFactor: 1,
              child: SizedBox(
                width: cw,
                height: ch,
                child: FittedBox(
                  fit: BoxFit.contain,
                  child: SizedBox(
                    width: _w,
                    height: _h,
                    child: DefaultTextStyle(
                      style: const TextStyle(
                        fontFamily: _font,
                        color: _ink,
                        fontSize: 12,
                        height: 1.15,
                        fontWeight: FontWeight.w400,
                        decoration: TextDecoration.none,
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(_r),
                        child: Stack(
                          clipBehavior: Clip.hardEdge,
                          children: [
                            Positioned.fill(
                              child: ColoredBox(color: face.paper),
                            ),
                            Positioned.fill(
                              child: RepaintBoundary(
                                child: CustomPaint(
                                  painter: _GuillochePainter(face, back),
                                ),
                              ),
                            ),
                            ...(back
                                ? _backChildren(data, face)
                                : _frontChildren(data, face)),
                            Positioned(
                              left: 34,
                              top: back ? 9 : 9,
                              width: _w - 68,
                              height: 8,
                              child: CustomPaint(
                                painter: _MicroPainter(
                                  data.schoolName,
                                  face.deep,
                                ),
                              ),
                            ),
                            Positioned(
                              left: 34,
                              top: _h - 56,
                              width: _w - 68,
                              height: 8,
                              child: CustomPaint(
                                painter: _MicroPainter(
                                  data.schoolName,
                                  face.deep,
                                ),
                              ),
                            ),
                            Positioned(
                              left: 0,
                              right: 0,
                              bottom: 0,
                              height: _bandH,
                              child: CustomPaint(painter: _BandPainter(face)),
                            ),
                            Positioned.fill(
                              child: IgnorePointer(
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(_r),
                                    border: Border.all(
                                      color: face.deep.withValues(alpha: .28),
                                      width: 1.4,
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
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

const double _bandH = 37;

class _Pal {
  _Pal(NationalIdData d)
    : a = d.primary,
      b = d.secondary,
      c = d.tertiary,
      deep = _deepen(d.primary),
      ta = _tone(d.primary),
      tb = _tone(d.secondary),
      tc = _tone(d.tertiary),
      paper = Color.alphaBlend(
        d.primary.withValues(alpha: .05),
        const Color(0xFFFCFBF8),
      );
  final Color a, b, c, deep, paper, ta, tb, tc;
}

/// A colour for fine lines: dark enough to show on paper even when the school's colour is pale.
Color _tone(Color c) {
  final h = HSLColor.fromColor(c);
  return h
      .withLightness(math.min(h.lightness, .42))
      .withSaturation(math.max(h.saturation, .35))
      .toColor();
}

Color _deepen(Color c) {
  final h = HSLColor.fromColor(c);
  return h
      .withLightness(math.min(h.lightness, .26))
      .withSaturation(math.min(1, h.saturation))
      .toColor();
}

// ---- type helpers (every width on the card is known, so text is fitted by measuring) ----

TextStyle _label() => const TextStyle(
  fontFamily: _font,
  fontSize: 10.5,
  fontWeight: FontWeight.w600,
  letterSpacing: 1.3,
  color: _muted,
  height: 1.1,
);

TextStyle _value(
  double size, {
  Color color = _ink,
  FontWeight w = FontWeight.w700,
}) => TextStyle(
  fontFamily: _font,
  fontSize: size,
  fontWeight: w,
  color: color,
  height: 1.12,
);

double _fitSize(
  String text,
  TextStyle st,
  double width,
  int maxLines,
  double min,
) {
  double s = st.fontSize!;
  bool fits(double size) {
    final t = st.copyWith(fontSize: size);
    final tp = TextPainter(
      text: TextSpan(text: text, style: t),
      textDirection: TextDirection.ltr,
      maxLines: maxLines,
    );
    if (maxLines == 1) {
      tp.layout();
      return tp.width <= width;
    }
    tp.layout(maxWidth: width);
    if (tp.didExceedMaxLines) return false;
    for (final w in text.split(RegExp(r'\s+'))) {
      final wp = TextPainter(
        text: TextSpan(text: w, style: t),
        textDirection: TextDirection.ltr,
      )..layout();
      if (wp.width > width) return false;
    }
    return true;
  }

  while (s > min && !fits(s)) {
    s -= .5;
  }
  return s;
}

Widget _fit(
  String text,
  TextStyle st,
  double width, {
  int maxLines = 1,
  double min = 9,
  TextAlign align = TextAlign.start,
}) {
  final s = _fitSize(text, st, width, maxLines, min);
  return SizedBox(
    width: width,
    child: Text(
      text,
      style: st.copyWith(fontSize: s),
      maxLines: maxLines,
      softWrap: maxLines > 1,
      overflow: TextOverflow.ellipsis,
      textAlign: align,
    ),
  );
}

class _Panel extends StatelessWidget {
  const _Panel({
    required this.pal,
    required this.child,
    this.pad = const EdgeInsets.all(14),
    this.alpha = .62,
  });
  final _Pal pal;
  final Widget child;
  final EdgeInsets pad;
  final double alpha;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: alpha),
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: pal.deep.withValues(alpha: .12), width: .8),
    ),
    child: Padding(padding: pad, child: child),
  );
}

Positioned _at(double x, double y, double w, double h, Widget child) =>
    Positioned(left: x, top: y, width: w, height: h, child: child);

// ---- shared pieces ----

String _initials(String name) {
  const skip = {'of', 'and', 'the', '&', 'school'};
  final words = name
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty && !skip.contains(w.toLowerCase()))
      .toList();
  if (words.isEmpty) {
    return name.trim().isEmpty ? 'S' : name.trim()[0].toUpperCase();
  }
  return words
      .take(3)
      .map((w) => String.fromCharCode(w.runes.first).toUpperCase())
      .join();
}

Widget _logo(NationalIdData d, _Pal p, double size) {
  final ring = Border.all(
    color: p.a.withValues(alpha: .75),
    width: size * .035,
  );
  Widget inner;
  if (d.logo != null) {
    inner = Padding(
      padding: EdgeInsets.all(size * .08),
      child: Image(
        image: d.logo!,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => _initialsText(d, p, size),
      ),
    );
  } else {
    inner = _initialsText(d, p, size);
  }
  return Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: Colors.white,
      shape: BoxShape.circle,
      border: ring,
    ),
    child: ClipOval(child: inner),
  );
}

Widget _initialsText(NationalIdData d, _Pal p, double size) {
  final t = _initials(d.schoolName);
  return Center(
    child: Text(
      t,
      style: TextStyle(
        fontFamily: _font,
        fontWeight: FontWeight.w800,
        color: p.deep,
        fontSize: size * (t.length > 2 ? .30 : .38),
        letterSpacing: 1,
      ),
    ),
  );
}

Widget _cardTitle(_Pal p, double size) => Row(
  mainAxisSize: MainAxisSize.min,
  children: [
    Container(width: 36, height: 1.2, color: p.deep.withValues(alpha: .5)),
    const SizedBox(width: 12),
    Text(
      'STUDENT IDENTITY CARD',
      style: TextStyle(
        fontFamily: _font,
        fontSize: size,
        fontWeight: FontWeight.w800,
        letterSpacing: size * .26,
        color: p.deep,
        height: 1.1,
      ),
    ),
    const SizedBox(width: 12),
    Container(width: 36, height: 1.2, color: p.deep.withValues(alpha: .5)),
  ],
);

Widget _rosetteSlot(_Pal p, double size) =>
    CustomPaint(size: Size(size, size), painter: _RosettePainter(p));

Widget _silhouette(_Pal p) =>
    CustomPaint(painter: _SilhouettePainter(p.deep), size: Size.infinite);

Widget _line(Color c) => Container(height: .8, color: c);

// ---- FRONT ----

List<Widget> _frontChildren(NationalIdData d, _Pal p) {
  final cells = <(String, String)>[
    if (_has(d.dateOfBirth)) ('DATE OF BIRTH', d.dateOfBirth!.trim()),
    if (_has(d.sex)) ('SEX', d.sex!.trim()),
    if (_has(d.className)) ('CLASS', d.className!.trim()),
    if (_has(d.house)) ('HOUSE', d.house!.trim()),
    if (_has(d.residence)) ('BOARDING / DAY', d.residence!.trim()),
    if (_has(d.issued)) ('DATE OF ISSUE', d.issued!.trim()),
    if (_has(d.validUntil)) ('VALID UNTIL', d.validUntil!.trim()),
  ];
  const inner = 388.0;
  const cw = (inner - 18) / 2;
  final rows = <Widget>[
    Text('FULL NAMES', style: _label()),
    const SizedBox(height: 4),
    _fit(
      d.studentName.trim().toUpperCase(),
      _value(23, w: FontWeight.w800),
      inner,
      maxLines: 2,
      min: 13,
    ),
  ];
  for (var i = 0; i < cells.length; i += 2) {
    rows.add(const SizedBox(height: 13));
    Widget cell((String, String) c) => SizedBox(
      width: cw,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(c.$1, style: _label()),
          const SizedBox(height: 3),
          _fit(c.$2, _value(19), cw, min: 11),
        ],
      ),
    );
    rows.add(
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          cell(cells[i]),
          if (i + 1 < cells.length) ...[
            const SizedBox(width: 18),
            cell(cells[i + 1]),
          ],
        ],
      ),
    );
  }

  final photo = ClipRRect(
    borderRadius: BorderRadius.circular(8),
    child: d.photo != null
        ? Image(
            image: d.photo!,
            fit: BoxFit.cover,
            alignment: const Alignment(0, -.35),
            errorBuilder: (_, _, _) =>
                ColoredBox(color: Colors.white, child: _silhouette(p)),
          )
        : ColoredBox(
            color: Colors.white.withValues(alpha: .9),
            child: _silhouette(p),
          ),
  );
  Widget framed(Widget c, {double alpha = 1}) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(9),
      border: Border.all(color: p.a.withValues(alpha: .8 * alpha), width: 2.2),
    ),
    child: Padding(padding: const EdgeInsets.all(2.2), child: c),
  );

  const grey = ColorFilter.matrix(<double>[
    .33, .59, .11, 0, 0, //
    .33, .59, .11, 0, 0,
    .33, .59, .11, 0, 0,
    0, 0, 0, 1, 0,
  ]);

  return [
    // header
    _at(
      150,
      22,
      556,
      104,
      _Panel(
        pal: p,
        pad: const EdgeInsets.symmetric(horizontal: 14),
        child: _header(d, p, 528),
      ),
    ),
    _at(40, 38, 84, 84, _logo(d, p, 84)),
    _at(736, 38, 84, 84, _rosetteSlot(p, 84)),
    // number line
    _at(150, 134, 556, 34, _numberLine(d, p)),
    // photo and signature
    _at(36, 180, 176, 232, framed(photo)),
    _at(
      28,
      420,
      192,
      56,
      _Panel(
        pal: p,
        pad: const EdgeInsets.fromLTRB(10, 0, 10, 6),
        alpha: .45,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Container(height: 1.2, color: _ink.withValues(alpha: .75)),
            const SizedBox(height: 4),
            Text(
              "HOLDER'S SIGNATURE",
              style: _label().copyWith(fontSize: 9, letterSpacing: 1.1),
            ),
          ],
        ),
      ),
    ),
    // details
    Positioned(
      left: 236,
      top: 178,
      width: 420,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 298),
        child: _Panel(
        pal: p,
        pad: const EdgeInsets.all(16),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: inner,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: rows,
            ),
          ),
        ),
      ),
    ),
    ),
    // second small faded portrait
    if (d.photo != null)
      _at(
        684,
        196,
        134,
        176,
        Opacity(
          opacity: .34,
          child: ColorFiltered(
            colorFilter: grey,
            child: framed(photo, alpha: .6),
          ),
        ),
      ),
  ];
}

Widget _header(NationalIdData d, _Pal p, double w) {
  final name = d.schoolName.trim().toUpperCase();
  final hasMotto = _has(d.motto);
  return Column(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      _fit(
        name,
        _value(
          31,
          color: p.deep,
          w: FontWeight.w800,
        ).copyWith(letterSpacing: 1.2),
        w,
        maxLines: 2,
        min: 14,
        align: TextAlign.center,
      ),
      if (hasMotto) ...[
        const SizedBox(height: 3),
        _fit(
          d.motto!.trim(),
          _value(
            13.5,
            color: _muted,
            w: FontWeight.w500,
          ).copyWith(fontStyle: FontStyle.italic),
          w,
          min: 9,
          align: TextAlign.center,
        ),
      ],
      const SizedBox(height: 8),
      _cardTitle(p, 14),
    ],
  );
}

Widget _numberLine(NationalIdData d, _Pal p) {
  return _Panel(
    pal: p,
    pad: const EdgeInsets.symmetric(horizontal: 14),
    alpha: .66,
    child: Center(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Text('ADMISSION NUMBER', style: _label()),
          const SizedBox(width: 16),
          Text(
            d.admissionNo.trim(),
            style: _value(
              23,
              color: p.deep,
              w: FontWeight.w800,
            ).copyWith(letterSpacing: 2),
          ),
        ],
      ),
    ),
  );
}

// ---- BACK ----

List<Widget> _backChildren(NationalIdData d, _Pal p) {
  final rows = <(String, String)>[
    ('FULL NAMES', d.studentName.trim().toUpperCase()),
    if (_has(d.className)) ('CLASS', d.className!.trim()),
    if (_has(d.dateOfBirth)) ('DATE OF BIRTH', d.dateOfBirth!.trim()),
    if (_has(d.sex)) ('SEX', d.sex!.trim()),
    if (_has(d.house)) ('HOUSE', d.house!.trim()),
    if (_has(d.residence)) ('BOARDING / DAY', d.residence!.trim()),
    if (_has(d.issued)) ('DATE OF ISSUE', d.issued!.trim()),
    if (_has(d.validUntil)) ('VALID UNTIL', d.validUntil!.trim()),
  ];
  const rowsInner = 456.0 - 32;
  const labelW = 136.0;
  const valueW = rowsInner - labelW;
  final rowW = <Widget>[];
  for (var i = 0; i < rows.length; i++) {
    final r = rows[i];
    final isName = i == 0;
    if (i > 0) rowW.add(_line(p.deep.withValues(alpha: .13)));
    if (isName) {
      rowW.add(
        Padding(
          padding: const EdgeInsets.only(top: 1, bottom: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(r.$1, style: _label()),
              const SizedBox(height: 3),
              _fit(
                r.$2,
                _value(20, w: FontWeight.w800),
                rowsInner,
                maxLines: 2,
                min: 12,
              ),
            ],
          ),
        ),
      );
      continue;
    }
    rowW.add(
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 4.2),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            SizedBox(
              width: labelW,
              child: Text(r.$1, style: _label()),
            ),
            _fit(
              r.$2,
              _value(isName ? 18 : 17),
              valueW,
              maxLines: isName ? 2 : 1,
              min: isName ? 11 : 10.5,
            ),
          ],
        ),
      ),
    );
  }

  final hasQr = d.qr != null;
  final foundW = hasQr ? 176.0 : 306.0;
  final found = <Widget>[
    Text('IF FOUND, RETURN TO', style: _label()),
    const SizedBox(height: 5),
    _fit(
      d.schoolName.trim(),
      _value(16, color: p.deep, w: FontWeight.w800),
      foundW - 28,
      maxLines: 3,
      min: 10,
    ),
    if (_has(d.address)) ...[
      const SizedBox(height: 4),
      _fit(
        d.address!.trim(),
        _value(12, color: _ink, w: FontWeight.w500),
        foundW - 28,
        maxLines: 3,
        min: 8,
      ),
    ],
    if (_has(d.contact)) ...[
      const SizedBox(height: 4),
      _fit(
        d.contact!.trim(),
        _value(12.5, color: _ink, w: FontWeight.w700),
        foundW - 28,
        maxLines: 2,
        min: 8,
      ),
    ],
  ];

  const conditions = [
    'This card is the property of the school and cannot be passed to another person.',
    'Carry it at school and on school business, and show it when asked.',
    'Report a lost card to the school office at once.',
    'This is a school card. Not a government document.',
  ];

  final barcode = _has(d.admissionNo)
      ? SizedBox(
          width: 268,
          height: 50,
          child: CustomPaint(
            painter: _BarsPainter(Barcode.code128(), d.admissionNo.trim()),
          ),
        )
      : null;

  return [
    _at(
      150,
      22,
      556,
      64,
      _Panel(
        pal: p,
        pad: const EdgeInsets.symmetric(horizontal: 14),
        child: _backHeader(d, p, 528),
      ),
    ),
    _at(40, 26, 56, 56, _logo(d, p, 56)),
    _at(764, 26, 56, 56, _rosetteSlot(p, 56)),
    // details in rows
    Positioned(
      left: 36,
      top: 98,
      width: 456,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 258),
        child: _Panel(
        pal: p,
        pad: const EdgeInsets.all(16),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: rowsInner,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: rowW,
            ),
          ),
        ),
      ),
    ),
    ),
    // if found
    Positioned(
      left: 508,
      top: 100,
      width: foundW,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 128),
        child: _Panel(
        pal: p,
        pad: const EdgeInsets.all(14),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: foundW - 28,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: found,
            ),
          ),
        ),
      ),
    ),
    ),
    if (hasQr)
      _at(
        700,
        100,
        120,
        120,
        DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: p.deep.withValues(alpha: .3), width: .8),
          ),
          child: ClipRRect(borderRadius: BorderRadius.circular(6), child: d.qr),
        ),
      ),
    // conditions
    _at(
      508,
      238,
      312,
      108,
      _Panel(
        pal: p,
        pad: const EdgeInsets.fromLTRB(14, 10, 14, 8),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: 284,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('CONDITIONS OF USE', style: _label()),
                const SizedBox(height: 4),
                for (var i = 0; i < conditions.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      '${i + 1}.  ${conditions[i]}',
                      style: const TextStyle(
                        fontFamily: _font,
                        fontSize: 10.5,
                        color: _ink,
                        height: 1.22,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
    // barcode
    if (barcode != null)
      _at(
        36,
        366,
        300,
        92,
        _Panel(
          pal: p,
          pad: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          alpha: .95,
          child: Column(
            children: [
              barcode,
              const SizedBox(height: 5),
              Text(
                d.admissionNo.trim(),
                style: _value(12.5).copyWith(letterSpacing: 3),
              ),
            ],
          ),
        ),
      ),
    // principal's signature
    _at(
      508,
      366,
      312,
      92,
      _Panel(
        pal: p,
        pad: const EdgeInsets.fromLTRB(16, 0, 16, 10),
        alpha: .45,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Container(height: 1.2, color: _ink.withValues(alpha: .75)),
            const SizedBox(height: 5),
            Text(
              "PRINCIPAL'S SIGNATURE",
              style: _label().copyWith(fontSize: 9, letterSpacing: 1.1),
            ),
          ],
        ),
      ),
    ),
  ];
}

Widget _backHeader(NationalIdData d, _Pal p, double w) => Column(
  mainAxisAlignment: MainAxisAlignment.center,
  children: [
    _fit(
      d.schoolName.trim().toUpperCase(),
      _value(20, color: p.deep, w: FontWeight.w800).copyWith(letterSpacing: 1),
      w,
      maxLines: 2,
      min: 10,
      align: TextAlign.center,
    ),
    const SizedBox(height: 5),
    _cardTitle(p, 12),
  ],
);

// ---- painters ----

class _GuillochePainter extends CustomPainter {
  _GuillochePainter(this.p, this.back);
  final _Pal p;
  final bool back;

  @override
  void paint(Canvas canvas, Size size) {
    final cols = [p.ta, p.tb, p.tc];
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = .55
      ..isAntiAlias = true;
    // two braided families of fine waves
    for (var fam = 0; fam < 2; fam++) {
      const n = 46;
      for (var i = 0; i < n; i++) {
        final y0 = (i + .5) * size.height / n;
        final path = Path();
        for (double x = -4; x <= size.width + 4; x += 3) {
          final ph = i * (fam == 0 ? .17 : -.21) + fam * 1.7 + (back ? 1.1 : 0);
          final y =
              y0 +
              15 * math.sin(x * .026 + ph) +
              8 * math.sin(x * .071 - ph * 1.6) +
              (fam == 1 ? 5 * math.sin(x * .13 + i * .4) : 0);
          x == -4 ? path.moveTo(x, y) : path.lineTo(x, y);
        }
        stroke.color = cols[(i + fam) % 3].withValues(
          alpha: fam == 0 ? .40 : .28,
        );
        canvas.drawPath(path, stroke);
      }
    }
    // rosettes
    final spots = back
        ? const [
            (Offset(110, 395), 78.0),
            (Offset(430, 235), 112.0),
            (Offset(790, 400), 80.0),
          ]
        : const [
            (Offset(125, 340), 100.0),
            (Offset(752, 330), 96.0),
            (Offset(450, 330), 120.0),
          ];
    for (var k = 0; k < spots.length; k++) {
      _rosette(canvas, spots[k].$1, spots[k].$2, cols, k);
    }
  }

  void _rosette(Canvas canvas, Offset c, double R, List<Color> cols, int k) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = .5
      ..isAntiAlias = true;
    for (var set = 0; set < 2; set++) {
      final lobes = set == 0 ? 14 + k : 9 + k;
      const rings = 30;
      for (var j = 0; j < rings; j++) {
        final base = R * (.14 + .86 * j / rings);
        final amp = R * (set == 0 ? .075 : .05) * (.4 + j / rings);
        final path = Path();
        for (var s = 0; s <= 360; s++) {
          final t = s * math.pi / 180;
          final rr =
              base + amp * math.sin(lobes * t + j * (set == 0 ? .36 : -.5));
          final pt = c + Offset(rr * math.cos(t), rr * math.sin(t));
          s == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
        }
        path.close();
        paint.color = cols[(j + set + k) % 3].withValues(
          alpha: set == 0 ? .50 : .34,
        );
        canvas.drawPath(path, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_GuillochePainter o) =>
      o.p.a != p.a || o.p.b != p.b || o.p.c != p.c || o.back != back;
}

class _RosettePainter extends CustomPainter {
  _RosettePainter(this.p);
  final _Pal p;
  @override
  void paint(Canvas canvas, Size s) {
    final c = s.center(Offset.zero);
    final R = s.width / 2;
    canvas.drawCircle(
      c,
      R,
      Paint()..color = Colors.white.withValues(alpha: .8),
    );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = .6;
    final cols = [p.ta, p.tb, p.tc];
    for (var j = 0; j < 22; j++) {
      final base = R * (.1 + .88 * j / 22);
      final amp = R * .07 * (.4 + j / 22);
      final path = Path();
      for (var k = 0; k <= 240; k++) {
        final t = k * 2 * math.pi / 240;
        final rr = base + amp * math.sin(12 * t + j * .4);
        final pt = c + Offset(rr * math.cos(t), rr * math.sin(t));
        k == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
      }
      paint.color = cols[j % 3].withValues(alpha: .8);
      canvas.drawPath(path, paint);
    }
    canvas.drawCircle(
      c,
      R - .8,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = p.deep.withValues(alpha: .45),
    );
  }

  @override
  bool shouldRepaint(_RosettePainter o) => false;
}

class _MicroPainter extends CustomPainter {
  _MicroPainter(this.name, this.color);
  final String name;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final unit = '${name.trim().toUpperCase()}  ·  ';
    final style = TextStyle(
      fontFamily: _font,
      fontSize: 5.6,
      fontWeight: FontWeight.w600,
      letterSpacing: .7,
      color: color.withValues(alpha: .6),
    );
    final one = TextPainter(
      text: TextSpan(text: unit, style: style),
      textDirection: TextDirection.ltr,
    )..layout();
    final reps = (size.width / math.max(1, one.width)).ceil() + 1;
    final tp = TextPainter(
      text: TextSpan(text: unit * reps, style: style),
      textDirection: TextDirection.ltr,
    )..layout();
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    tp.paint(canvas, Offset(0, (size.height - tp.height) / 2));
    canvas.restore();
  }

  @override
  bool shouldRepaint(_MicroPainter o) => o.name != name || o.color != color;
}

class _BandPainter extends CustomPainter {
  _BandPainter(this.p);
  final _Pal p;
  @override
  void paint(Canvas canvas, Size size) {
    const gap = 2.0;
    final sh = (size.height - 2 * gap) / 3;
    canvas.drawRect(Offset.zero & size, Paint()..color = Colors.white);
    final cols = [p.ta, p.tb, p.tc];
    for (var i = 0; i < 3; i++) {
      canvas.drawRect(
        Rect.fromLTWH(0, i * (sh + gap), size.width, sh),
        Paint()..color = cols[i],
      );
    }
  }

  @override
  bool shouldRepaint(_BandPainter o) => false;
}

class _SilhouettePainter extends CustomPainter {
  _SilhouettePainter(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size s) {
    final f = Paint()..color = color.withValues(alpha: .16);
    canvas.drawCircle(Offset(s.width / 2, s.height * .38), s.width * .2, f);
    final body = Path()
      ..moveTo(s.width * .14, s.height)
      ..quadraticBezierTo(
        s.width * .14,
        s.height * .64,
        s.width / 2,
        s.height * .64,
      )
      ..quadraticBezierTo(
        s.width * .86,
        s.height * .64,
        s.width * .86,
        s.height,
      )
      ..close();
    canvas.drawPath(body, f);
  }

  @override
  bool shouldRepaint(_SilhouettePainter o) => o.color != color;
}
