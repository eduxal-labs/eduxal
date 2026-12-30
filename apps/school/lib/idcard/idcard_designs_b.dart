part of 'idcard_faces.dart';

// Designs 5 to 9. Same canvas, same margins (40), photo (200 x 250), logo (90 to 110) and smallest writing (20) as designs 0 to 4.

const _w = idCardWide;

/// A name, then its fields in two columns: the block that sits beside a photo on most fronts.
Widget _who(
  IdCard card, {
  required double width,
  required Color ink,
  required Color label,
  double name = 46,
  double col = 0,
  double rowGap = 14,
  int skip = 0,
}) => LayoutBuilder(
  builder: (context, box) {
    final w = box.maxWidth.isFinite ? math.min(width, box.maxWidth) : width;
    return _shrink(
      w,
      _whoColumn(
        card,
        width: w,
        ink: ink,
        label: label,
        name: name,
        col: col,
        rowGap: rowGap,
        skip: skip,
      ),
    );
  },
);

Widget _whoColumn(
  IdCard card, {
  required double width,
  required Color ink,
  required Color label,
  double name = 46,
  double col = 0,
  double rowGap = 14,
  int skip = 0,
}) {
  final c = col == 0 ? (width - 20) / 2 : col;
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      _Fit(card.name, width: width, lines: 2, style: _head(name, ink), min: 26),
      const SizedBox(height: 16),
      _grid(
        card.rows.skip(skip).toList(),
        col: c,
        gap: 20,
        rowGap: rowGap,
        cell: (l, v, w) =>
            _Field(l, v, width: w, labelColor: label, valueColor: ink),
      ),
    ],
  );
}

// ---- 5 Diagonal: a slanted band of colour with the photo on it ----

class _DiagonalPainter extends CustomPainter {
  _DiagonalPainter(this.c, this.top, this.slant);
  final IdColors c;
  final double top, slant;
  @override
  void paint(Canvas canvas, Size size) {
    Path band(double from, double to) => Path()
      ..moveTo(from, 0)
      ..lineTo(to, 0)
      ..lineTo(to - slant, size.height)
      ..lineTo(from - slant, size.height)
      ..close();
    canvas.drawPath(band(-slant, top), Paint()..color = c.main);
    canvas.drawPath(band(top, top + 26), Paint()..color = c.second);
    canvas.drawPath(band(top + 40, top + 50), Paint()..color = c.third);
  }

  @override
  bool shouldRepaint(_DiagonalPainter old) =>
      old.top != top ||
      old.slant != slant ||
      old.c.main != c.main ||
      old.c.second != c.second ||
      old.c.third != c.third;
}

Widget _diagonal(IdCard card, IdColors c, IdSetting s, IdSide side) {
  final front = side == IdSide.front;
  final top = front ? 396.0 : 236.0;
  const slant = 110.0;
  final edge = top + 50 - slant * 0.0; // the band's widest reach (at the top)
  return Stack(
    children: [
      const ColoredBox(color: _paperC, child: SizedBox.expand()),
      Positioned.fill(
        child: CustomPaint(painter: _DiagonalPainter(c, top, slant)),
      ),
      if (front) ...[
        Positioned(
          left: _m,
          top: 34,
          child: Row(children: [_Logo(card, c, 90, plate: true)]),
        ),
        Positioned(
          left: _m + 106,
          top: 44,
          width: 190,
          child: Text(
            'STUDENT ID',
            style: _head(28, c.onMain, spacing: 3).copyWith(height: 1.1),
          ),
        ),
        Positioned(
          left: _m,
          top: 150,
          child: _Photo(
            card,
            c,
            width: 200,
            height: 250,
            radius: 16,
            border: _paperC,
            borderWidth: 6,
          ),
        ),
        Positioned(
          left: _m,
          top: 424,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 7),
            decoration: BoxDecoration(
              color: _paperC,
              borderRadius: BorderRadius.circular(40),
            ),
            child: _one('No. ${card.number}', _head(28, c.mainInk)),
          ),
        ),
        Positioned(
          left: edge + 30,
          top: 36,
          right: _m,
          bottom: 40,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Fit(
                card.school,
                width: _w - edge - 30 - _m,
                lines: 2,
                style: _head(28, c.mainInk),
                min: 20,
              ),
              const Spacer(),
              _who(
                card,
                width: _w - edge - 30 - _m,
                ink: _inkC,
                label: _mutedC,
                name: 48,
                rowGap: 16,
                skip: 1,
              ),
              const Spacer(),
            ],
          ),
        ),
      ] else ...[
        Positioned(left: 36, top: 40, child: _Logo(card, c, 100, plate: true)),
        Positioned(
          left: 36,
          top: 152,
          width: 170,
          child: Text('STUDENT ID', style: _head(22, c.onMain, spacing: 2)),
        ),
        Positioned(
          left: 36,
          top: 200,
          width: 150,
          child: _Fit(
            card.school,
            width: 150,
            lines: 5,
            style: _head(24, c.onMain),
            min: 20,
          ),
        ),
        Positioned(
          left: edge + 36,
          top: 36,
          right: _m,
          bottom: 34,
          child: _backRow(
            card,
            ink: _inkC,
            muted: c.mainInk,
            line: _inkC,
            qrSize: 200,
          ),
        ),
      ],
    ],
  );
}

// ---- 6 Portrait: the photo runs the full height of the card ----

Widget _tall(IdCard card, IdColors c, IdSetting s, IdSide side) {
  final front = side == IdSide.front;
  const panelW = 290.0;
  final photoPanel = SizedBox(
    width: panelW,
    child: Stack(
      fit: StackFit.expand,
      children: [
        if (card.photo != null)
          Image.memory(
            card.photo!,
            fit: BoxFit.cover,
            alignment: Alignment.topCenter,
            gaplessPlayback: true,
            errorBuilder: (_, _, _) => const SizedBox.shrink(),
          )
        else
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [lighter(c.main, 0.55), lighter(c.main, 0.25)],
              ),
            ),
            child: Center(
              child: Text(_initials(card.name), style: _head(110, c.mainInk)),
            ),
          ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: 190,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [const Color(0x00000000), const Color(0xE6000000)],
              ),
            ),
          ),
        ),
        Positioned(
          left: 28,
          bottom: 30,
          right: 20,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _one(
                'STUDENT ID',
                _body(
                  20,
                  const Color(0xFFFFFFFF),
                  w: FontWeight.w800,
                  spacing: 3,
                ),
              ),
              const SizedBox(height: 4),
              _one('No. ${card.number}', _head(36, const Color(0xFFFFFFFF))),
            ],
          ),
        ),
      ],
    ),
  );
  final colorPanel = Container(
    width: panelW,
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [c.main, darker(c.main, 0.35)],
      ),
    ),
    padding: const EdgeInsets.all(30),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _Logo(card, c, 110, plate: true),
        const SizedBox(height: 22),
        _Fit(
          card.school,
          width: panelW - 60,
          lines: 4,
          style: _head(28, c.onMain).copyWith(height: 1.1),
          min: 20,
        ),
        const SizedBox(height: 14),
        Text(
          'STUDENT ID',
          style: _body(20, c.onMain, w: FontWeight.w800, spacing: 3),
        ),
      ],
    ),
  );
  final strip = SizedBox(
    width: 16,
    child: Column(
      children: [
        Expanded(flex: 5, child: ColoredBox(color: c.main)),
        Expanded(flex: 3, child: ColoredBox(color: c.second)),
        Expanded(flex: 2, child: ColoredBox(color: c.third)),
      ],
    ),
  );
  final body = front
      ? Padding(
          padding: const EdgeInsets.fromLTRB(36, 34, 28, 34),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _Logo(card, c, 66),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _Fit(
                      card.school,
                      width: 380,
                      lines: 2,
                      style: _head(26, c.mainInk),
                      min: 20,
                    ),
                  ),
                ],
              ),
              Container(
                margin: const EdgeInsets.only(top: 14),
                height: 4,
                width: 70,
                color: c.second,
              ),
              const Spacer(),
              _who(
                card,
                width: _w - panelW - 16 - 64,
                ink: _inkC,
                label: c.mainInk,
                name: 48,
                rowGap: 14,
                skip: 1,
              ),
            ],
          ),
        )
      : Padding(
          padding: const EdgeInsets.fromLTRB(36, 36, 28, 34),
          child: _backRow(
            card,
            ink: _inkC,
            muted: c.mainInk,
            line: _inkC,
            qrSize: 210,
          ),
        );
  return ColoredBox(
    color: _paperC,
    child: Row(
      children: [
        if (front) photoPanel else colorPanel,
        Expanded(child: body),
        strip,
      ],
    ),
  );
}

// ---- 7 Waves: soft waves of the school colours ----

class _WavePainter extends CustomPainter {
  _WavePainter(this.c, this.base, this.amp);
  final IdColors c;
  final double base, amp;

  Path _wave(Size size, double y, double a, double phase, double turns) {
    final p = Path()..moveTo(0, size.height);
    for (var x = 0.0; x <= size.width + 8; x += 8) {
      p.lineTo(
        x,
        y + a * math.sin(x / size.width * 2 * math.pi * turns + phase),
      );
    }
    return p
      ..lineTo(size.width, size.height)
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      _wave(size, base - 46, amp * 1.1, 0.6, 1.1),
      Paint()..color = c.third.withValues(alpha: 0.35),
    );
    canvas.drawPath(
      _wave(size, base - 22, amp, 2.4, 1.3),
      Paint()..color = c.second.withValues(alpha: 0.75),
    );
    final rect = Offset.zero & size;
    canvas.drawPath(
      _wave(size, base, amp * 0.9, 4.2, 1.0),
      Paint()
        ..shader = LinearGradient(
          colors: [c.main, darker(c.main, 0.28)],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_WavePainter old) =>
      old.base != base ||
      old.amp != amp ||
      old.c.main != c.main ||
      old.c.second != c.second ||
      old.c.third != c.third;
}

Widget _waves(IdCard card, IdColors c, IdSetting s, IdSide side) {
  final front = side == IdSide.front;
  const base = 452.0;
  return Stack(
    children: [
      const ColoredBox(color: _paperC, child: SizedBox.expand()),
      Positioned.fill(child: CustomPaint(painter: _WavePainter(c, base, 16))),
      Positioned(
        left: _m,
        right: _m,
        top: 34,
        child: Row(
          children: [
            _Logo(card, c, 90),
            const SizedBox(width: 20),
            Expanded(
              child: _Fit(
                card.school,
                width: 470,
                lines: 2,
                style: _head(30, c.mainInk),
                min: 22,
              ),
            ),
            const SizedBox(width: 14),
            Text(
              'STUDENT ID',
              style: _body(20, _inkC, w: FontWeight.w800, spacing: 3),
            ),
          ],
        ),
      ),
      if (front) ...[
        Positioned(
          left: _m,
          top: 132,
          child: _Photo(
            card,
            c,
            width: 200,
            height: 250,
            radius: 28,
            border: _paperC,
            borderWidth: 5,
          ),
        ),
        Positioned(
          left: _m + 200 + 34,
          top: 140,
          right: _m,
          child: _who(
            card,
            width: _w - 2 * _m - 234,
            ink: _inkC,
            label: c.mainInk,
            name: 46,
            rowGap: 12,
            skip: 1,
          ),
        ),
        Positioned(
          left: _m,
          right: _m,
          bottom: 26,
          child: Row(
            children: [
              Flexible(child: _one('No. ${card.number}', _head(30, c.onMain))),
              const SizedBox(width: 16),
              if (card.validUntil != null)
                Flexible(
                  flex: 2,
                  child: _one(
                    'Valid until ${card.validUntil}',
                    _body(24, c.onMain, w: FontWeight.w700),
                    alignment: Alignment.centerRight,
                  ),
                ),
            ],
          ),
        ),
      ] else ...[
        Positioned(
          left: _m,
          right: _m,
          top: 136,
          height: 250,
          child: _backRow(
            card,
            ink: _inkC,
            muted: c.mainInk,
            line: _inkC,
            qrSize: 200,
            showId: false,
          ),
        ),
        Positioned(
          left: _m,
          right: _m,
          bottom: 26,
          child: Row(
            children: [
              Expanded(
                child: _Fit(
                  card.name,
                  width: 560,
                  style: _head(28, c.onMain),
                  min: 20,
                ),
              ),
              const SizedBox(width: 16),
              Flexible(
                child: _one(
                  'No. ${card.number}',
                  _head(28, c.onMain),
                  alignment: Alignment.centerRight,
                ),
              ),
            ],
          ),
        ),
      ],
    ],
  );
}

// ---- 8 Dark: a dark card with fine lines in the second colour ----

Widget _dark(IdCard card, IdColors c, IdSetting s, IdSide side) {
  final base = Color.lerp(c.main, const Color(0xFF000000), 0.88)!;
  final lift = Color.lerp(c.main, const Color(0xFF000000), 0.7)!;
  final accent = inkOnDark(
    c.second.computeLuminance() < 0.12 ? lighter(c.second, 0.5) : c.second,
    base,
    need: 7,
  );
  const ink = Color(0xFFF9FAFB), muted = Color(0xFFB6BDC9);
  final front = side == IdSide.front;
  return Stack(
    children: [
      DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [lift, base, base],
          ),
        ),
        child: const SizedBox.expand(),
      ),
      Positioned(
        left: 14,
        top: 14,
        right: 14,
        bottom: 14,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(21),
            border: Border.all(color: accent.withValues(alpha: 0.75), width: 2),
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(_m + 6, 44, _m + 6, 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _Logo(card, c, 84, plate: true),
                const SizedBox(width: 20),
                Expanded(
                  child: _Fit(
                    card.school,
                    width: 440,
                    lines: 2,
                    style: _head(28, ink),
                    min: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  'STUDENT ID',
                  style: _body(20, accent, w: FontWeight.w800, spacing: 4),
                ),
              ],
            ),
            Container(
              margin: const EdgeInsets.symmetric(vertical: 16),
              height: 2,
              color: accent.withValues(alpha: 0.6),
            ),
            Expanded(
              child: front
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _Photo(
                          card,
                          c,
                          width: 200,
                          height: 250,
                          radius: 8,
                          border: accent,
                          borderWidth: 3,
                        ),
                        const SizedBox(width: 32),
                        Expanded(
                          child: _who(
                            card,
                            width: 460,
                            ink: ink,
                            label: accent,
                            name: 46,
                            rowGap: 12,
                          ),
                        ),
                      ],
                    )
                  : _backRow(
                      card,
                      ink: ink,
                      muted: accent,
                      line: accent,
                      qr: _Qr(card.code, 210, frame: accent),
                      qrSize: 210,
                      idInk: ink,
                      idMuted: muted,
                    ),
            ),
          ],
        ),
      ),
    ],
  );
}

// ---- 9 Crest: a pattern made from the school's logo ----

/// A faint grey copy of the logo (or of the school's initials when it has none), to tile.
const _grey = ColorFilter.matrix(<double>[
  0.33, 0.59, 0.11, 0, 0, //
  0.33, 0.59, 0.11, 0, 0,
  0.33, 0.59, 0.11, 0, 0,
  0, 0, 0, 1, 0,
]);

Widget _crestPattern(IdCard card, IdColors c) {
  final mark = card.logo != null
      ? Opacity(
          opacity: 0.2,
          child: ColorFiltered(
            colorFilter: _grey,
            child: Image.memory(
              card.logo!,
              width: 74,
              height: 74,
              fit: BoxFit.contain,
              gaplessPlayback: true,
              errorBuilder: (_, _, _) => const SizedBox(width: 74, height: 74),
            ),
          ),
        )
      : SizedBox(
          width: 74,
          height: 74,
          child: Center(
            child: Text(
              _initials(card.school),
              style: _head(44, c.onMain.withValues(alpha: 0.14)),
            ),
          ),
        );
  return ClipRect(
    child: OverflowBox(
      maxWidth: 1300,
      maxHeight: 1000,
      child: Transform.rotate(
        angle: -0.32,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var r = 0; r < 9; r++)
              Padding(
                padding: EdgeInsets.only(left: r.isEven ? 0 : 66, bottom: 28),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < 9; i++)
                      Padding(
                        padding: const EdgeInsets.only(right: 58),
                        child: mark,
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

Widget _pattern(IdCard card, IdColors c, IdSetting s, IdSide side) {
  final front = side == IdSide.front;
  return Stack(
    children: [
      DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [c.main, darker(c.main, 0.25)],
          ),
        ),
        child: const SizedBox.expand(),
      ),
      Positioned.fill(child: _crestPattern(card, c)),
      Positioned(
        left: 34,
        right: 34,
        top: 26,
        height: 90,
        child: Row(
          children: [
            Expanded(
              child: _Fit(
                card.school,
                width: 520,
                lines: 2,
                style: _head(32, c.onMain),
                min: 22,
              ),
            ),
            const SizedBox(width: 14),
            _pill('STUDENT ID', c.second, c.onSecond, size: 22),
          ],
        ),
      ),
      Positioned(
        left: 28,
        right: 28,
        top: 126,
        bottom: 28,
        child: Container(
          decoration: BoxDecoration(
            color: _paperC,
            borderRadius: BorderRadius.circular(22),
            boxShadow: const [
              BoxShadow(
                color: Color(0x33000000),
                blurRadius: 14,
                offset: Offset(0, 4),
              ),
            ],
          ),
          padding: const EdgeInsets.fromLTRB(26, 22, 26, 22),
          child: front
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    _Photo(
                      card,
                      c,
                      width: 200,
                      height: 250,
                      radius: 14,
                      border: c.main,
                      borderWidth: 4,
                    ),
                    const SizedBox(width: 30),
                    Expanded(
                      child: _who(
                        card,
                        width: 500,
                        ink: _inkC,
                        label: c.mainInk,
                        name: 44,
                        rowGap: 12,
                      ),
                    ),
                  ],
                )
              : _backRow(
                  card,
                  ink: _inkC,
                  muted: c.mainInk,
                  line: _inkC,
                  qrSize: 190,
                ),
        ),
      ),
    ],
  );
}
