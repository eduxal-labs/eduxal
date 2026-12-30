part of 'idcard_faces.dart';

// Designs 0 to 4. The canvas is 856 x 539.8 (a tenth of a millimetre to the unit): margins are 40, the photo 200 x 250, a logo 90 to 110,
// the name leads (44 to 50), then the class and number (28), then the small labels (20, never smaller).

const _inkC = Color(0xFF111827);
const _mutedC = Color(0xFF4B5563);
const _paperC = Color(0xFFFFFFFF);
const _m = 40.0;

/// "STUDENT ID" in a pill.
Widget _pill(String text, Color bg, Color fg, {double size = 22}) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
  decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(40)),
  child: Text(text, style: _head(size, fg, spacing: 1.6)),
);

/// The back of a card says the same on every design: the code (with whose card it is under it), what to do if found, the school's contact
/// and the signature line.
Widget _backRow(
  IdCard card, {
  required Color ink,
  required Color muted,
  required Color line,
  Widget? qr,
  double qrSize = 220,
  double textWidth = 400,
  Color? idInk,
  Color? idMuted,
  bool showId = true,
}) {
  final side = qr ?? _Qr(card.code, qrSize);
  final under = SizedBox(
    width: qrSize,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Fit(
          card.name,
          width: qrSize,
          lines: 2,
          style: _head(24, idInk ?? ink),
          min: 20,
        ),
        const SizedBox(height: 2),
        _one(
          'No. ${card.number}',
          _body(22, idMuted ?? muted, w: FontWeight.w700),
        ),
      ],
    ),
  );
  return Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SizedBox(
        width: qrSize + (qr == null ? 0 : 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            side,
            if (showId)
              Flexible(
                child: Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: ClipRect(child: under),
                ),
              ),
          ],
        ),
      ),
      const SizedBox(width: 34),
      Expanded(
        child: LayoutBuilder(
          builder: (context, box) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _shrink(
                  box.maxWidth,
                  _foundText(card, ink: ink, muted: muted, line: line),
                ),
              ),
              const SizedBox(height: 8),
              _signature(null, ink: muted, line: ink),
            ],
          ),
        ),
      ),
    ],
  );
}

// ---- 0 Classic: a coloured header, photo at the left ----

Widget _classic(IdCard card, IdColors c, IdSetting s, IdSide side) {
  final header = Container(
    height: 132,
    color: c.main,
    padding: const EdgeInsets.symmetric(horizontal: _m),
    child: Row(
      children: [
        _Logo(card, c, 92, plate: true),
        const SizedBox(width: 24),
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: _Fit(
              card.school,
              width: 470,
              lines: 2,
              style: _head(34, c.onMain),
              min: 22,
            ),
          ),
        ),
        const SizedBox(width: 16),
        _pill('STUDENT ID', c.second, c.onSecond),
      ],
    ),
  );
  if (side == IdSide.back) {
    return ColoredBox(
      color: _paperC,
      child: Column(
        children: [
          Container(
            height: 84,
            color: c.main,
            padding: const EdgeInsets.symmetric(horizontal: _m),
            child: Row(
              children: [
                Expanded(
                  child: _Fit(
                    card.school,
                    width: 560,
                    style: _head(30, c.onMain),
                    min: 22,
                  ),
                ),
                const SizedBox(width: 16),
                Text('STUDENT ID', style: _head(22, c.onMain, spacing: 1.6)),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(_m, 34, _m, 30),
              child: _backRow(
                card,
                ink: _inkC,
                muted: c.mainInk,
                line: c.main,
                qr: _Qr(card.code, 240, frame: c.main),
                textWidth: 450,
              ),
            ),
          ),
          _stripes(c, thickness: 12),
        ],
      ),
    );
  }
  return ColoredBox(
    color: _paperC,
    child: Column(
      children: [
        header,
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: _m),
            child: Row(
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
                const SizedBox(width: 34),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, box) => _shrink(
                      box.maxWidth,
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _Fit(
                            card.name,
                            width: box.maxWidth,
                            lines: 2,
                            style: _head(46, _inkC),
                            min: 26,
                          ),
                          const SizedBox(height: 18),
                          _grid(
                            card.rows,
                            col: (box.maxWidth - 24) / 2,
                            gap: 24,
                            rowGap: 14,
                            cell: (l, v, w) => _Field(
                              l,
                              v,
                              width: w,
                              labelColor: c.mainInk,
                              valueColor: _inkC,
                            ),
                          ),
                        ],
                      ),
                      alignment: Alignment.centerLeft,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        _stripes(c, thickness: 12),
      ],
    ),
  );
}

// ---- 1 Modern: a colour panel with a round photo ----

Widget _modern(IdCard card, IdColors c, IdSetting s, IdSide side) {
  final front = side == IdSide.front;
  final panel = Container(
    width: front ? 290 : 236,
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [c.main, darker(c.main, 0.3)],
      ),
    ),
    child: Stack(
      children: [
        Positioned(
          right: -70,
          top: -70,
          child: Container(
            width: 190,
            height: 190,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _paperC.withValues(alpha: 0.1),
            ),
          ),
        ),
        Positioned(
          left: -60,
          bottom: -80,
          child: Container(
            width: 210,
            height: 210,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _paperC.withValues(alpha: 0.07),
            ),
          ),
        ),
        Positioned.fill(
          child: front
              ? Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _Photo(
                      card,
                      c,
                      width: 200,
                      height: 200,
                      circle: true,
                      border: c.second,
                      borderWidth: 6,
                    ),
                    const SizedBox(height: 22),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: _paperC,
                        borderRadius: BorderRadius.circular(40),
                      ),
                      child: _one('No. ${card.number}', _head(28, c.mainInk)),
                    ),
                  ],
                )
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _Logo(card, c, 110, plate: true),
                    const SizedBox(height: 20),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Text(
                        'STUDENT ID',
                        textAlign: TextAlign.center,
                        style: _head(
                          24,
                          textOn(darker(c.main, 0.15)),
                          spacing: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ],
    ),
  );
  final right = front
      ? Padding(
          padding: const EdgeInsets.fromLTRB(_m, 34, _m, 34),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _Logo(card, c, 60),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _Fit(
                      card.school,
                      width: 390,
                      style: _head(26, c.mainInk),
                      lines: 2,
                      min: 20,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'STUDENT ID',
                style: _body(20, c.secondInk, w: FontWeight.w800, spacing: 3),
              ),
              const Spacer(),
              _Fit(
                card.name,
                width: 486,
                lines: 2,
                style: _head(50, _inkC),
                min: 26,
              ),
              Container(
                margin: const EdgeInsets.symmetric(vertical: 16),
                height: 6,
                width: 90,
                decoration: BoxDecoration(
                  color: c.second,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              _grid(
                card.rows.skip(1).toList(),
                col: 226,
                gap: 28,
                rowGap: 16,
                cell: (l, v, w) => _Field(
                  l,
                  v,
                  width: w,
                  labelColor: _mutedC,
                  valueColor: _inkC,
                  valueSize: 30,
                ),
              ),
              const Spacer(),
            ],
          ),
        )
      : Padding(
          padding: const EdgeInsets.fromLTRB(_m, 34, 36, 34),
          child: _backRow(
            card,
            ink: _inkC,
            muted: c.mainInk,
            line: c.main,
            qrSize: 210,
            textWidth: 300,
          ),
        );
  return ColoredBox(
    color: _paperC,
    child: Row(
      children: [
        if (front) panel,
        Expanded(child: right),
        if (!front) panel,
      ],
    ),
  );
}

// ---- 2 Bold: full colour with a big name ----

Widget _bold(IdCard card, IdColors c, IdSetting s, IdSide side) {
  final on = c.onMain;
  final soft = on.withValues(alpha: 0.82);
  final front = side == IdSide.front;
  final deco = [
    Positioned(
      right: front ? -120 : -190,
      bottom: front ? -150 : -200,
      child: Container(
        width: front ? 420 : 380,
        height: front ? 420 : 380,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: c.third.withValues(alpha: 0.55),
        ),
      ),
    ),
    Positioned(
      right: front ? 70 : -40,
      bottom: front ? -190 : -250,
      child: Container(
        width: front ? 330 : 300,
        height: front ? 330 : 300,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: c.second.withValues(alpha: 0.9),
        ),
      ),
    ),
  ];
  if (!front) {
    return Stack(
      children: [
        ColoredBox(color: c.main, child: const SizedBox.expand()),
        ...deco,
        Padding(
          padding: const EdgeInsets.fromLTRB(_m, 36, _m, 34),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Qr(card.code, 230),
              const SizedBox(width: 34),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _pill('STUDENT ID', c.second, c.onSecond, size: 22),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: _paperC,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: _foundText(
                        card,
                        ink: _inkC,
                        muted: c.mainInk,
                        line: c.main,
                      ),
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
  return Stack(
    children: [
      ColoredBox(color: c.main, child: const SizedBox.expand()),
      ...deco,
      Padding(
        padding: const EdgeInsets.fromLTRB(_m, 34, _m, 34),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _Logo(card, c, 64, plate: true),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _Fit(
                          card.school,
                          width: 400,
                          lines: 2,
                          style: _head(26, on),
                          min: 20,
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  _Fit(
                    card.name,
                    width: 500,
                    lines: 2,
                    style: _head(52, on, w: FontWeight.w900),
                    min: 28,
                  ),
                  const SizedBox(height: 14),
                  _grid(
                    card.rows,
                    col: 236,
                    gap: 22,
                    rowGap: 8,
                    cell: (l, v, w) => _Field(
                      l,
                      v,
                      width: w,
                      labelColor: soft,
                      valueColor: on,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 24),
            Column(
              children: [
                _Photo(
                  card,
                  c,
                  width: 200,
                  height: 250,
                  radius: 24,
                  border: c.second,
                  borderWidth: 6,
                ),
                const Spacer(),
                _pill('STUDENT ID', c.second, c.onSecond, size: 20),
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
  final hair = Container(height: 1.5, color: const Color(0xFFE5E7EB));
  final top = Row(
    children: [
      _Logo(card, c, 60),
      const SizedBox(width: 16),
      Expanded(
        child: _Fit(
          card.school,
          width: 520,
          style: _head(26, c.mainInk, w: FontWeight.w700),
          lines: 2,
          min: 20,
        ),
      ),
      const SizedBox(width: 12),
      Text(
        'STUDENT ID',
        style: _body(20, _inkC, w: FontWeight.w800, spacing: 3),
      ),
    ],
  );
  final front = side == IdSide.front;
  return Stack(
    children: [
      const ColoredBox(color: _paperC, child: SizedBox.expand()),
      Positioned(
        left: 0,
        right: 0,
        top: 0,
        height: 10,
        child: ColoredBox(color: c.main),
      ),
      Positioned(
        left: 0,
        top: 10,
        width: 120,
        height: 6,
        child: ColoredBox(color: c.second),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(_m, 38, _m, 34),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            top,
            const SizedBox(height: 16),
            hair,
            const SizedBox(height: 20),
            Expanded(
              child: front
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: LayoutBuilder(
                            builder: (context, box) => _shrink(
                              box.maxWidth,
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _Fit(
                                    card.name,
                                    width: box.maxWidth,
                                    lines: 2,
                                    style: _head(44, _inkC, w: FontWeight.w700),
                                    min: 26,
                                  ),
                                  const SizedBox(height: 12),
                                  for (final r in card.rows)
                                    Padding(
                                      padding: const EdgeInsets.only(
                                        bottom: 10,
                                      ),
                                      child: Row(
                                        children: [
                                          SizedBox(
                                            width: 190,
                                            child: Text(
                                              r.$1,
                                              maxLines: 1,
                                              style: _body(
                                                22,
                                                _mutedC,
                                                w: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                          _Fit(
                                            r.$2,
                                            width: 330,
                                            lines: 2,
                                            style: _body(
                                              28,
                                              _inkC,
                                              w: FontWeight.w700,
                                            ),
                                            min: 20,
                                          ),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 24),
                        _Photo(card, c, width: 200, height: 250, radius: 4),
                      ],
                    )
                  : _backRow(
                      card,
                      ink: _inkC,
                      muted: c.mainInk,
                      line: _inkC,
                      qr: _Qr(card.code, 230, frame: const Color(0xFFE5E7EB)),
                      textWidth: 450,
                    ),
            ),
          ],
        ),
      ),
    ],
  );
}

// ---- 4 National style: the general layout of a national ID card, as a school card (drawn in screens/student_id_national.dart) ----

Widget _national(IdCard card, IdColors c, IdSetting s, IdSide side) =>
    NationalIdCard(
      back: side == IdSide.back,
      data: NationalIdData(
        schoolName: card.school,
        logo: card.logo == null ? null : MemoryImage(card.logo!),
        studentName: card.name,
        photo: card.photo == null ? null : MemoryImage(card.photo!),
        admissionNo: '${card.number}',
        className: card.klass,
        sex: card.sex,
        dateOfBirth: card.born,
        validUntil: card.validUntil,
        contact: card.contact,
        primary: c.main,
        secondary: c.second,
        tertiary: c.third,
        qr: NationalIdQr(card.code),
      ),
    );
