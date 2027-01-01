// The timetable grid, in the look of the school's own picture of a week: the times (with the number of the lesson) along the top; for each day a
// full-width band with its name, under it for each grade a quieter band, under that a row for each class with its name at the left and its lessons
// as softly coloured boxes with a stronger line of the subject's colour at the left edge. Breaks are narrow quiet columns.
//
// It takes exactly the width it is given, and follows when the window changes: on a tablet or a computer the whole table is made smaller as one
// to fit the page (it scrolls down only for a very large school); a phone keeps a readable size and scrolls (rows are built as they come into view). The head, the names at the left and the band of the day stay in place while the lessons scroll under them.
//
// On wide screens a person can switch Edit on: the lines between the boxes can be dragged (width of the times, of the names, height of the rows),
// and someone who may change the timetable can drag a lesson to a free time or onto another lesson of the class to swap them (tt_move.dart).

import 'dart:async';
import 'dart:math' as math;

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:flutter/gestures.dart' show PointerDeviceKind, PointerScrollEvent, PointerSignalEvent;
import 'package:material_ui/material_ui.dart' hide Icons;

import '../screens/office_a_common.dart' show hm;
import '../ui/kit.dart';
import 'tt_arrange.dart';
import 'tt_codes.dart';
import 'tt_data.dart';
import 'tt_views.dart';

/// What a cell says first, second and third, for the view it is in.
List<String> cellLines(TtBook b, TtLesson l, TtViewKind kind, {String? stream}) {
  final subjects = [for (final s in l.subjects) b.subjectName(s)];
  final teachers = [for (final t in l.teachers) shortName(b.teacherName(t))];
  final classes = [for (final s in l.streams) b.streamLabel(s)];
  final week = l.week == 0 ? '' : (l.week == 1 ? 'Week A' : 'Week B');
  final title = l.isJoint ? (b.jointNames[l.joint] ?? '') : subjects.first;
  switch (kind) {
    case TtViewKind.teacher:
      return [
        title,
        if (l.isJoint) shortList(classes) else classes.join(', '),
        [if (l.room != null) l.room!, if (week.isNotEmpty) week].join(' · '),
      ];
    case TtViewKind.subject:
      return [
        shortList(classes, max: 4),
        shortList(teachers),
        [if (l.room != null) l.room!, if (week.isNotEmpty) week].join(' · '),
      ];
    case TtViewKind.classes:
      return [
        title,
        if (l.isJoint) shortList(subjects) else teachers.join(', '),
        [if (l.isJoint) shortList(teachers), if (l.room != null) l.room!, if (week.isNotEmpty) week].where((x) => x.isNotEmpty).join(' · '),
      ];
    case TtViewKind.full:
    case TtViewKind.grades:
      if (l.isJoint) {
        return [
          title,
          shortList(subjects),
          [shortList(teachers), if (week.isNotEmpty) week].where((x) => x.isNotEmpty).join(' · '),
        ];
      }
      return [
        title,
        teachers.join(', '),
        [if (l.room != null) l.room!, if (week.isNotEmpty) week].join(' · '),
      ];
  }
}

/// The colour a lesson's stronger line at the left edge has: its subject's (a joint lesson's own, or its first subject's).
Color lessonEdge(TtBook b, TtLesson l) {
  final c = l.joint != null ? (b.colours.joint[l.joint] ?? b.colours.subject[l.subjects.first]) : b.colours.subject[l.subjects.first];
  return swatch(c);
}

/// The soft colours of a lesson's fill, from the top left to the bottom right: its subject's (in the Subject view its class's), paler towards the
/// corner; a joint lesson runs from its own colour through those of all its subjects.
List<Color> lessonTints(TtBook b, TtLesson l, {TtViewKind kind = TtViewKind.full, double soft = 1}) {
  int? first(Iterable<int?> x) => x.whereType<int>().firstOrNull;
  final main = kind == TtViewKind.subject ? [for (final s in l.streams) b.streams[s]?.colour] : [for (final s in l.subjects) b.colours.subject[s]];
  if (l.isJoint) {
    final all = <int>[
      ?(b.colours.joint[l.joint]),
      for (final c in main)
        if (c != null) c,
    ];
    final uniq = all.toSet().toList();
    if (uniq.length > 1) return [for (final c in uniq.take(6)) swatchTint(c, 0.3 * soft)];
  }
  final c = first(main) ?? first([for (final t in l.teachers) b.colours.teacher[t]]);
  return [swatchTint(c, (l.isJoint ? 0.34 : 0.28) * soft), swatchTint(c, (l.isJoint ? 0.2 : 0.14) * soft)];
}

/// The soft fill of a lesson as a gradient.
Gradient lessonGradient(TtBook b, TtLesson l, {TtViewKind kind = TtViewKind.full}) => LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: lessonTints(b, l, kind: kind));

// ---------------------------------------------------------------------------------------------------------------------------------
// Sizes

const _ink = Color(0xFF14172B);
const _band = Color(0xFFEDEFF5);
const _gradeBand = Color(0xFFF5F6FA);
const _rule = Color(0xFFD4D8E3);
const _hair = Color(0xFFECEEF3);
const _quiet = Color(0xFFF4F5F8);
const _away = Color(0xFFEAECF1);

/// Every size of a grid, worked out from the width and the height it has: the same numbers draw the screen and size a box that holds the whole grid.
class TtMetrics {
  TtMetrics._({
    required this.k,
    required this.nameW,
    required this.colW,
    required this.colX,
    required this.totalW,
    required this.headH,
    required this.dayH,
    required this.gradeH,
    required this.rowH,
    required this.scrolls,
    required this.lessonW,
    required this.font,
  });

  /// How much text sizes enlarge things (the text size of the system, up to a limit).
  final double k;
  final double nameW;
  final List<double> colW;
  final List<double> colX;
  final double totalW;
  final double headH, dayH, gradeH, rowH;

  /// True when the columns would be too narrow to read, so the grid scrolls sideways.
  final bool scrolls;
  final double lessonW;

  /// The size of the subject's name in a box.
  final double font;

  double extent(TtLine l) => switch (l.kind) {
    TtLineKind.day => dayH,
    TtLineKind.grade => gradeH,
    TtLineKind.row => rowH,
  };

  double bodyHeight(TtLayout lay) => lay.lines.fold<double>(0, (a, l) => a + extent(l));

  /// The width of a time column and of a break at the normal size of the table on a wide screen.
  static const normalLesson = 132.0, normalBreak = 38.0;

  /// The least width of a time column that can still be read.
  static double minLesson({required bool phone, required double k}) => (phone ? 96.0 : 74.0) * k;

  static double autoName(TtLayout lay, double scale) {
    var w = 0.0;
    final seen = <String>{};
    for (final r in lay.rows) {
      for (final t in r.labels) {
        if (t.isEmpty || !seen.add(t)) continue;
        final p = TextPainter(
          text: TextSpan(text: t, style: Ex.text(size: 12.5, weight: FontWeight.w700)),
          textDirection: TextDirection.ltr,
          textScaler: TextScaler.linear(scale),
          maxLines: 1,
        )..layout();
        w = math.max(w, p.width);
      }
    }
    return (w + 22).clamp(58.0, 150.0);
  }

  static TtMetrics compute({
    required TtLayout layout,
    required double width,
    double? height,
    required double textScale,
    required bool phone,
    TtArrange arrange = TtArrange.auto,

    /// Wide screens: the table at its normal size, columns and rows as they are meant to be (not stretched to the width), to be shrunk as a whole
    /// by [fit]; [width] and [height] are then not used.
    bool natural = false,

    /// The least height of the head, in the units of the normal size (so that its words stay readable when the table is drawn small).
    double headMin = 0,

    /// The least width of the names at the left, in the same units.
    double nameMin = 0,
  }) {
    final k = math.min(math.max(1.0, textScale), 1.6);
    final tall = math.min(math.max(1.0, textScale), 1.9);
    final slim = math.min(math.max(1.0, textScale), 1.7);
    final autoNameW = autoName(layout, math.max(1.0, textScale));
    final nameW = (arrange.nameW ?? autoNameW).clamp(44.0, 300.0);
    final cols = layout.cols;
    if (natural) {
      final keys = [for (final c in cols) TtArrange.colKey(c)];
      final lessonN = normalLesson * k, breakN = normalBreak * k;
      final colW = [for (var i = 0; i < cols.length; i++) (arrange.cols[keys[i]]?.clamp(24.0, 600.0)) ?? (cols[i].lesson ? lessonN : breakN)];
      final colX = <double>[];
      var x = 0.0;
      for (final w in colW) {
        colX.add(x);
        x += w;
      }
      final rowH = (arrange.rowH ?? (58.0 * tall)).clamp(28.0, 400.0);
      return TtMetrics._(
        k: k,
        nameW: math.max(nameW, nameMin).clamp(44.0, 400.0),
        colW: colW,
        colX: colX,
        totalW: math.max(x, 1),
        headH: math.max(58.0 * slim, headMin),
        dayH: 32.0 * slim,
        gradeH: 26.0 * slim,
        rowH: rowH,
        scrolls: false,
        lessonW: lessonN,
        font: (lessonN / 9.6).clamp(9.5, 15.0),
      );
    }
    final avail = math.max(40.0, width - nameW);
    final keys = [for (final c in cols) TtArrange.colKey(c)];
    final custom = <int, double>{
      for (var i = 0; i < cols.length; i++)
        if (arrange.cols[keys[i]] != null) i: arrange.cols[keys[i]]!.clamp(24.0, 600.0),
    };
    final autoLessons = [for (var i = 0; i < cols.length; i++) if (!custom.containsKey(i) && cols[i].lesson) i];
    final autoBreaks = [for (var i = 0; i < cols.length; i++) if (!custom.containsKey(i) && !cols[i].lesson) i];
    final used = custom.values.fold<double>(0, (a, b) => a + b);
    final left = avail - used;
    final minL = minLesson(phone: phone, k: k);
    double lessonW, breakW;
    var scrolls = false;
    if (autoLessons.isEmpty) {
      lessonW = minL;
      breakW = autoBreaks.isEmpty ? 0 : (left / autoBreaks.length).clamp(26.0, 64.0);
    } else {
      final unit = left / (autoLessons.length + 0.34 * autoBreaks.length);
      breakW = (unit * 0.34).clamp(26.0, 56.0);
      lessonW = (left - breakW * autoBreaks.length) / autoLessons.length;
      if (lessonW < minL) {
        lessonW = minL;
        breakW = 28;
        scrolls = true;
      }
    }
    final colW = [for (var i = 0; i < cols.length; i++) custom[i] ?? (cols[i].lesson ? lessonW : breakW)];
    final total = colW.fold<double>(0, (a, b) => a + b);
    if (total > avail + 0.5) scrolls = true;
    final colX = <double>[];
    var x = 0.0;
    for (final w in colW) {
      colX.add(x);
      x += w;
    }
    // the grid fills the width: a rounding error is taken up by the last column
    final dayH = 32.0 * slim, gradeH = 26.0 * slim, headH = 58.0 * slim;
    final base = (phone ? 62.0 : 58.0) * tall;
    final lines = layout.lines;
    var rowH = arrange.rowH ?? base;
    if (arrange.rowH == null && height != null && height.isFinite) {
      final bands = lines.fold<double>(0, (a, l) => a + (l.kind == TtLineKind.day ? dayH : l.kind == TtLineKind.grade ? gradeH : 0));
      final n = lines.where((l) => l.kind == TtLineKind.row).length;
      if (n > 0) rowH = ((height - headH - bands) / n).clamp(base, base * 1.5);
    }
    rowH = rowH.clamp(28.0, 400.0);
    final font = (lessonW / 9.6).clamp(9.5, 15.0);
    return TtMetrics._(
      k: k,
      nameW: nameW,
      colW: colW,
      colX: colX,
      totalW: math.max(total, 1),
      headH: headH,
      dayH: dayH,
      gradeH: gradeH,
      rowH: rowH,
      scrolls: scrolls,
      lessonW: lessonW,
      font: font,
    );
  }
}

/// A phone (narrower than 600): the table keeps a readable size and scrolls. Wider (a tablet, a small window, a computer) the whole table shrinks to fit.
bool tableOnPhone(BuildContext context) => MediaQuery.sizeOf(context).width < 600;

/// How the whole table is made smaller to fit the room: the table at its normal size, and the one scale (columns, rows, gaps and text together) that
/// lets it fit the width AND the height. Never more than 1: with more room it keeps its normal size.
class TtFit {
  const TtFit({required this.m, required this.layout, required this.scale, required this.scrollsDown, required this.natW, required this.natH});
  final TtMetrics m;
  final TtLayout layout;
  final double scale;

  /// Only when a very large school would be too small to read if the height had to fit too: the width fits, and the rows scroll down.
  final bool scrollsDown;
  final double natW, natH;

  /// The size on the screen of what is shown (the table, or the room if it scrolls down).
  double get shownW => natW * scale;
  double get shownH => scrollsDown ? natH * scale : natH * scale;
}

/// The smallest the whole table gets for the sake of the height: where the rows would be lower than this (a row of about 17 pixels, in which a
/// short code of 10 pixels can still be read, and every label is kept at 8 pixels or more) the table is not made smaller for the height at all: it
/// fits the width (at its normal size if the width allows) and scrolls down, with the head and the day's band staying in place.
const smallestTable = 0.3;

TtFit fitTable({required TtLayout layout, required double width, required double height, required double textScale, TtArrange arrange = TtArrange.auto}) {
  var headMin = 0.0, nameMin = 0.0;
  late TtMetrics m;
  late double natW, natH, scale;
  // the head keeps about 34 pixels on the screen (a number and two times that can be read), which makes it taller than normal when drawn small
  for (var pass = 0; pass < 5; pass++) {
    m = TtMetrics.compute(layout: layout, width: width, textScale: textScale, phone: false, arrange: arrange, natural: true, headMin: headMin, nameMin: nameMin);
    natW = m.nameW + m.totalW;
    natH = m.headH + m.bodyHeight(layout);
    final sw = width.isFinite ? math.min(1.0, width / natW) : 1.0;
    final sh = height.isFinite ? height / natH : double.infinity;
    final both = math.min(sw, sh);
    // a little under the smallest still counts as fitting (a few rows more than the smallest size holds are not worth a scroll bar)
    scale = both >= smallestTable * 0.9 ? math.min(1.0, both) : sw;
    final want = scale < 1 ? 34.0 / scale : 0.0;
    // the names keep room for their words at 8.5 pixels on the screen
    final wantName = scale < 1 ? (TtMetrics.autoName(layout, math.max(1.0, textScale)) - 22) * 0.68 / scale + 12 / scale : 0.0;
    if ((want - headMin).abs() < 0.5 && (wantName - nameMin).abs() < 0.5) break;
    headMin = want;
    nameMin = arrange.nameW == null ? wantName : 0;
  }
  // whatever the last pass changed, the table as it now is must fit the width (and the height, where it is to)
  final sw = width.isFinite ? math.min(1.0, width / natW) : 1.0;
  final sh = height.isFinite ? height / natH : double.infinity;
  final both = math.min(sw, sh);
  scale = both >= smallestTable * 0.9 ? math.min(1.0, both) : sw;
  return TtFit(m: m, layout: layout, scale: scale, scrollsDown: height.isFinite && natH * scale > height + 0.5, natW: natW, natH: natH);
}

/// A grid of a few rows inside a page that scrolls by itself: as high as its rows.
class TtGridBox extends StatelessWidget {
  const TtGridBox({super.key, required this.book, required this.layout, required this.kind});
  final TtBook book;
  final TtLayout layout;
  final TtViewKind kind;

  @override
  Widget build(BuildContext context) {
    final scale = math.max(1.0, MediaQuery.textScalerOf(context).scale(1));
    return LayoutBuilder(
      builder: (context, box) {
        final wide = !tableOnPhone(context);
        final m = TtMetrics.compute(layout: layout, width: box.maxWidth, textScale: scale, phone: !wide);
        final fit = wide ? fitTable(layout: layout, width: box.maxWidth, height: double.infinity, textScale: scale) : null;
        return Container(
          height: fit != null ? fit.natH * fit.scale + 2 : m.headH + m.bodyHeight(layout) + 2,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: Ex.white,
            border: Border.all(color: kCardBorder),
            borderRadius: BorderRadius.circular(14),
          ),
          child: TtGrid(book: book, layout: layout, kind: kind, colour: true, onTap: (l) => showLesson(context, book, l)),
        );
      },
    );
  }
}

/// What moving a lesson needs from the page (tt_move.dart): whether a place is free and why not, and the move itself.
abstract class TtMover {
  /// May this person move this lesson at all (a lesson of a class they may not change cannot be picked up).
  bool mayMove(TtLesson lesson);

  /// Null when the lesson may go to this class (or day) and time; otherwise the reason, in plain words.
  String? why(TtLesson lesson, TtRow row, TtCol col, {TtLesson? onto});

  /// Puts the lesson there, or swaps it with [onto]. Gives the words to show when done, or null when nothing was done.
  Future<String?> move(TtLesson lesson, TtRow row, TtCol col, {TtLesson? onto});
}

class TtGrid extends StatefulWidget {
  const TtGrid({
    super.key,
    required this.book,
    required this.layout,
    required this.kind,
    required this.colour,
    this.onTap,
    this.arrange = TtArrange.auto,
    this.editing = false,
    this.onArrange,
    this.onArrangeStart,
    this.onArrangeEnd,
    this.mover,
    this.onHint,
  });
  final TtBook book;
  final TtLayout layout;
  final TtViewKind kind;

  /// Lessons in colour, or plain.
  final bool colour;
  final void Function(TtLesson lesson)? onTap;

  /// The person's own widths and heights (null values fit by themselves), and whether the lines can be dragged now.
  final TtArrange arrange;
  final bool editing;
  final ValueChanged<TtArrange>? onArrange;

  /// A drag of a line starts and ends (one drag is one step of Undo).
  final VoidCallback? onArrangeStart, onArrangeEnd;

  /// Set when this person may move lessons and Edit is on.
  final TtMover? mover;

  /// While a lesson is dragged, the words about the place under it (green or red), shown by the page.
  final ValueChanged<({bool ok, String text})?>? onHint;

  @override
  State<TtGrid> createState() => _TtGridState();
}

class _TtGridState extends State<TtGrid> {
  final _hBody = ScrollController(), _hHead = ScrollController(), _vBody = ScrollController(), _vLeft = ScrollController();
  final _offset = ValueNotifier<double>(0);
  TtLesson? _dragging;
  Timer? _scrollTimer;
  double _autoScroll = 0;

  @override
  void initState() {
    super.initState();
    _hBody.addListener(() {
      if (_hHead.hasClients && _hHead.offset != _hBody.offset) _hHead.jumpTo(_hBody.offset.clamp(0, _hHead.position.maxScrollExtent));
    });
    _vBody.addListener(() {
      if (_vLeft.hasClients && _vLeft.offset != _vBody.offset) _vLeft.jumpTo(_vBody.offset.clamp(0, _vLeft.position.maxScrollExtent));
      _offset.value = _vBody.offset;
    });
  }

  @override
  void dispose() {
    _scrollTimer?.cancel();
    _hBody.dispose();
    _hHead.dispose();
    _vBody.dispose();
    _vLeft.dispose();
    _offset.dispose();
    super.dispose();
  }

  late TtMetrics _m;

  /// How much smaller than its normal size the table is drawn now, and a text size that is never less than [eff] pixels on the screen.
  double _s = 1;
  double _fs(double natural, double eff) => math.max(natural, eff / _s);

  void _wheel(PointerSignalEvent e) {
    if (e is PointerScrollEvent && _vBody.hasClients) {
      _vBody.jumpTo((_vBody.offset + e.scrollDelta.dy).clamp(0, _vBody.position.maxScrollExtent));
    }
  }

  void _set(TtArrange a) {
    widget.onArrange?.call(a);
  }

  @override
  Widget build(BuildContext context) {
    final lay = widget.layout;
    final scale = math.max(1.0, MediaQuery.textScalerOf(context).scale(1));
    final phone = tableOnPhone(context);
    final scroll = const ScrollBehavior().copyWith(
      dragDevices: {PointerDeviceKind.touch, PointerDeviceKind.mouse, PointerDeviceKind.trackpad, PointerDeviceKind.stylus},
      scrollbars: false,
    );
    return LayoutBuilder(
      builder: (context, box) {
        // a wide screen: the table at its normal size, made smaller as one to fit the room (columns, rows, gaps and text together); a phone: as it is
        final fit = phone ? null : fitTable(layout: lay, width: box.maxWidth, height: box.hasBoundedHeight ? box.maxHeight : double.infinity, textScale: scale, arrange: widget.arrange);
        final m = _m = fit?.m ?? TtMetrics.compute(layout: lay, width: box.maxWidth, height: box.maxHeight, textScale: scale, phone: phone, arrange: widget.arrange);
        final lines = lay.lines;
        final editing = widget.editing && !phone;
        final shrink = _s = fit?.scale ?? 1.0;
        final codes = _codesFor(widget.book);
        final grid = ScrollConfiguration(
          behavior: scroll,
          child: Column(
            children: [
              SizedBox(
                height: m.headH,
                child: Stack(
                  children: [
                    Positioned.fill(
                      left: m.nameW,
                      child: SingleChildScrollView(
                        controller: _hHead,
                        scrollDirection: Axis.horizontal,
                        physics: const NeverScrollableScrollPhysics(),
                        child: SizedBox(
                          width: m.totalW,
                          height: m.headH,
                          child: Stack(
                            children: [
                              for (var i = 0; i < lay.cols.length; i++)
                                Positioned(left: m.colX[i], top: 0, width: m.colW[i], height: m.headH, child: _head(lay.cols[i], m.colW[i], m)),
                              if (editing)
                                for (var i = 0; i < lay.cols.length; i++)
                                  Positioned(left: m.colX[i] + m.colW[i] - 5, top: 0, width: 10, height: m.headH, child: _grip(Axis.horizontal, (d) => _dragCol(i, d))),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 0,
                      top: 0,
                      width: m.nameW,
                      height: m.headH,
                      child: Container(
                        decoration: const BoxDecoration(
                          color: Ex.white,
                          border: Border(right: BorderSide(color: _rule)),
                        ),
                      ),
                    ),
                    if (editing) Positioned(left: m.nameW - 5, top: 0, width: 10, height: m.headH, child: _grip(Axis.horizontal, _dragName)),
                  ],
                ),
              ),
              Expanded(
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned.fill(
                      left: m.nameW,
                      child: SingleChildScrollView(
                        controller: _hBody,
                        scrollDirection: Axis.horizontal,
                        physics: m.scrolls ? null : const NeverScrollableScrollPhysics(),
                        child: SizedBox(
                          width: m.totalW,
                          child: ListView.builder(
                            controller: _vBody,
                            physics: fit != null && !fit.scrollsDown ? const NeverScrollableScrollPhysics() : null,
                            itemCount: lines.length,
                            itemExtentBuilder: (i, _) => m.extent(lines[i]),
                            itemBuilder: (context, i) => _bodyLine(lines[i], m, shrink, codes),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 0,
                      top: 0,
                      bottom: 0,
                      width: m.nameW,
                      child: Listener(
                        onPointerSignal: _wheel,
                        child: ClipRect(
                          clipper: const _LeftClip(),
                          child: ListView.builder(
                            controller: _vLeft,
                            physics: const NeverScrollableScrollPhysics(),
                            clipBehavior: Clip.none,
                            itemCount: lines.length,
                            itemExtentBuilder: (i, _) => m.extent(lines[i]),
                            itemBuilder: (context, i) => _leftLine(lines[i], m, editing),
                          ),
                        ),
                      ),
                    ),
                    if (lay.banded) _pinned(lines, m),
                  ],
                ),
              ),
            ],
          ),
        );
        if (fit == null) return grid;
        // the room the table has, in the units of its normal size: the whole of it is drawn this much smaller
        final w = box.maxWidth / shrink;
        final h = (box.hasBoundedHeight ? box.maxHeight : fit.natH * shrink) / shrink;
        return SizedBox(
          width: box.maxWidth,
          height: box.hasBoundedHeight ? box.maxHeight : fit.natH * shrink,
          child: FittedBox(fit: BoxFit.contain, alignment: Alignment.topLeft, child: SizedBox(width: w, height: h, child: grid)),
        );
      },
    );
  }

  TtCodes? _codes;
  TtBook? _codesBook;
  TtCodes _codesFor(TtBook b) {
    if (_codesBook != b || _codes == null) {
      _codesBook = b;
      _codes = TtCodes.of(b);
    }
    return _codes!;
  }

  // ---- dragging the lines ----

  Widget _grip(Axis axis, void Function(double delta) onDrag) {
    final horizontal = axis == Axis.horizontal;
    return MouseRegion(
      cursor: horizontal ? SystemMouseCursors.resizeColumn : SystemMouseCursors.resizeRow,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onHorizontalDragStart: horizontal ? (_) => widget.onArrangeStart?.call() : null,
        onHorizontalDragUpdate: horizontal ? (d) => onDrag(d.delta.dx) : null,
        onHorizontalDragEnd: horizontal ? (_) => widget.onArrangeEnd?.call() : null,
        onHorizontalDragCancel: horizontal ? () => widget.onArrangeEnd?.call() : null,
        onVerticalDragStart: horizontal ? null : (_) => widget.onArrangeStart?.call(),
        onVerticalDragUpdate: horizontal ? null : (d) => onDrag(d.delta.dy),
        onVerticalDragEnd: horizontal ? null : (_) => widget.onArrangeEnd?.call(),
        onVerticalDragCancel: horizontal ? null : () => widget.onArrangeEnd?.call(),
        child: Center(
          child: Container(
            width: horizontal ? 2 : double.infinity,
            height: horizontal ? double.infinity : 2,
            margin: horizontal ? const EdgeInsets.symmetric(vertical: 6) : const EdgeInsets.symmetric(horizontal: 6),
            decoration: BoxDecoration(color: Ex.teal.withValues(alpha: 0.7), borderRadius: BorderRadius.circular(2)),
          ),
        ),
      ),
    );
  }

  void _dragCol(int i, double d) {
    final c = widget.layout.cols[i];
    final w = (_m.colW[i] + d).clamp(24.0, 600.0);
    final cols = {for (var j = 0; j < widget.layout.cols.length; j++) TtArrange.colKey(widget.layout.cols[j]): _m.colW[j], ...widget.arrange.cols};
    cols[TtArrange.colKey(c)] = w;
    _set(widget.arrange.with_(cols: cols));
  }

  void _dragName(double d) => _set(widget.arrange.with_(nameW: (_m.nameW + d).clamp(44.0, 300.0)));

  void _dragRow(double d) => _set(widget.arrange.with_(rowH: (_m.rowH + d).clamp(28.0, 400.0)));

  // ---- the head ----

  Widget _head(TtCol c, double w, TtMetrics m) {
    if (!c.lesson) {
      return ExHint(
        message: '${c.name ?? 'Break'} ${hm(c.starts)} to ${hm(c.ends)}',
        child: Container(
          color: _quiet,
          alignment: Alignment.center,
          child: RotatedBox(
            quarterTurns: 3,
            child: Text(c.name ?? 'Break', maxLines: 1, overflow: TextOverflow.clip, softWrap: false, style: Ex.text(size: _fs(10.5, 7.5), weight: FontWeight.w600, color: kMuted)),
          ),
        ),
      );
    }
    final one = w * _s >= 104 * m.k;
    final num = _fs(15, 9.5), t1 = _fs(11.5, 7.5), t2 = _fs(11, 7.5);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 4),
      alignment: Alignment.center,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (c.number.isNotEmpty) Text(c.number, key: const ValueKey('lesson-number'), style: Ex.text(size: num, weight: FontWeight.w800, height: 1.15)),
            if (one)
              Text('${hm(c.starts)} – ${hm(c.ends)}', style: Ex.text(size: t1, weight: FontWeight.w600, color: kBody, height: 1.25), maxLines: 1)
            else ...[
              Text(hm(c.starts), style: Ex.text(size: t1, weight: FontWeight.w700, color: kBody, height: 1.2), maxLines: 1),
              Text(hm(c.ends), style: Ex.text(size: t2, weight: FontWeight.w500, color: kMuted, height: 1.2), maxLines: 1),
            ],
          ],
        ),
      ),
    );
  }

  // ---- the names at the left ----

  Widget _leftLine(TtLine line, TtMetrics m, bool editing) {
    switch (line.kind) {
      case TtLineKind.day:
        return _bandLeft(line.text, m, day: true);
      case TtLineKind.grade:
        return _bandLeft(line.text, m, day: false);
      case TtLineKind.row:
        final r = line.row!;
        final name = r.labels.isEmpty ? '' : r.labels.last;
        return Container(
          decoration: const BoxDecoration(
            color: Ex.white,
            border: Border(
              right: BorderSide(color: _rule),
              bottom: BorderSide(color: _hair),
            ),
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 9),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: ExHint(
                      message: name,
                      child: _s >= 0.99
                          ? Text(name, maxLines: 2, overflow: TextOverflow.ellipsis, style: Ex.text(size: 12.5, weight: FontWeight.w700, color: widget.layout.banded ? kBody : Ex.ink, height: 1.15))
                          : SizedBox(
                              width: math.max(8, m.nameW - 18),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(name, maxLines: 1, softWrap: false, style: Ex.text(size: _fs(12.5, 8.5), weight: FontWeight.w700, color: widget.layout.banded ? kBody : Ex.ink, height: 1.15)),
                              ),
                            ),
                    ),
                  ),
                ),
              ),
              if (editing) Positioned(left: 0, right: 0, bottom: -4, height: 10, child: _grip(Axis.vertical, _dragRow)),
            ],
          ),
        );
    }
  }

  Widget _bandLeft(String text, TtMetrics m, {required bool day}) => Container(
    color: day ? _band : _gradeBand,
    alignment: Alignment.centerLeft,
    padding: const EdgeInsets.only(left: 9),
    // the words may run on past the names, over the rest of the band
    child: Text(
      text,
      maxLines: 1,
      softWrap: false,
      overflow: TextOverflow.visible,
      style: day ? Ex.text(size: math.min(_fs(13.5, 8.5), m.dayH * 0.78), weight: FontWeight.w800) : Ex.text(size: math.min(_fs(12, 7.5), m.gradeH * 0.78), weight: FontWeight.w700, color: kMuted),
    ),
  );

  /// The band of the day that is at the top while its classes scroll: it stays in view, and is pushed up by the next day's.
  Widget _pinned(List<TtLine> lines, TtMetrics m) {
    final tops = <double>[];
    var y = 0.0;
    for (final l in lines) {
      tops.add(y);
      y += m.extent(l);
    }
    return Positioned(
      left: 0,
      right: 0,
      top: 0,
      height: m.dayH,
      child: ValueListenableBuilder<double>(
        valueListenable: _offset,
        builder: (context, off, _) {
          var at = -1;
          for (var i = 0; i < lines.length; i++) {
            if (lines[i].kind == TtLineKind.day && tops[i] <= off + 0.5) at = i;
          }
          if (at < 0 || off <= tops[at] + 0.5) return const SizedBox.shrink();
          var next = -1;
          for (var i = at + 1; i < lines.length; i++) {
            if (lines[i].kind == TtLineKind.day) {
              next = i;
              break;
            }
          }
          final push = next < 0 ? 0.0 : math.min(0.0, tops[next] - off - m.dayH);
          return Transform.translate(
            offset: Offset(0, push),
            child: ClipRect(
              child: SizedBox(
                height: m.dayH,
                child: DecoratedBox(
                  decoration: const BoxDecoration(
                    color: _band,
                    border: Border(bottom: BorderSide(color: _rule)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.only(left: 9),
                    child: Align(alignment: Alignment.centerLeft, child: Text(lines[at].text, key: const ValueKey('pinned-day'), style: Ex.text(size: math.min(_fs(13.5, 8.5), m.dayH * 0.78), weight: FontWeight.w800))),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ---- the lessons ----

  Widget _bodyLine(TtLine line, TtMetrics m, double shrink, TtCodes codes) {
    switch (line.kind) {
      case TtLineKind.day:
        return Container(color: _band);
      case TtLineKind.grade:
        return Container(color: _gradeBand);
      case TtLineKind.row:
        return _row(line.row!, m, shrink, codes);
    }
  }

  Widget _row(TtRow r, TtMetrics m, double shrink, TtCodes codes) {
    final cols = widget.layout.cols;
    final mover = widget.mover;
    // lessons side by side when two weeks share a time: each in its own lane
    final lanes = <int>[];
    final laneEnd = <int>[];
    final sorted = [...r.lessons]..sort((a, b) => a.starts.compareTo(b.starts));
    for (final l in sorted) {
      var lane = laneEnd.indexWhere((e) => e <= l.starts);
      if (lane < 0) {
        laneEnd.add(l.ends);
        lane = laneEnd.length - 1;
      } else {
        laneEnd[lane] = l.ends;
      }
      lanes.add(lane);
    }
    final n = math.max(1, laneEnd.length);
    return Container(
      decoration: const BoxDecoration(
        color: Ex.white,
        border: Border(bottom: BorderSide(color: _hair)),
      ),
      child: Stack(
        children: [
          for (var i = 0; i < cols.length; i++)
            Positioned(
              left: m.colX[i],
              top: 0,
              width: m.colW[i],
              height: m.rowH,
              child: _slot(cols[i], r, mover),
            ),
          for (var i = 0; i < sorted.length; i++) ..._cell(sorted[i], lanes[i], n, m, cols, r, shrink, codes),
        ],
      ),
    );
  }

  /// The empty place of a time in a row: quiet where the class has no lessons (a break, other bell times); with a mover, where a lesson can be dropped.
  Widget _slot(TtCol c, TtRow r, TtMover? mover) {
    final away = c.lesson && r.has != null && !r.has!.contains((c.starts, c.ends));
    final base = ColoredBox(color: !c.lesson ? _quiet : (away ? _away : Ex.white));
    if (mover == null || !c.lesson || away || r.stream == null) return base;
    return DragTarget<TtLesson>(
      onWillAcceptWithDetails: (d) => _judge(d.data, r, c, null),
      onLeave: (_) => widget.onHint?.call(null),
      onAcceptWithDetails: (d) => _drop(d.data, r, c, null),
      builder: (context, cand, rej) {
        final over = cand.isNotEmpty || rej.isNotEmpty;
        if (!over) return base;
        final ok = cand.isNotEmpty;
        return ColoredBox(color: (ok ? Ex.teal : Ex.red).withValues(alpha: 0.22), child: const SizedBox.expand());
      },
    );
  }

  bool _judge(TtLesson l, TtRow r, TtCol c, TtLesson? onto) {
    final why = widget.mover!.why(l, r, c, onto: onto);
    widget.onHint?.call(why == null ? (ok: true, text: onto == null ? 'Free: drop it here.' : 'Drop it here to swap the two lessons.') : (ok: false, text: why));
    return why == null;
  }

  Future<void> _drop(TtLesson l, TtRow r, TtCol c, TtLesson? onto) async {
    widget.onHint?.call(null);
    final said = await widget.mover!.move(l, r, c, onto: onto);
    if (said != null) done(said);
  }

  Iterable<Widget> _cell(TtLesson l, int lane, int lanes, TtMetrics m, List<TtCol> cols, TtRow row, double shrink, TtCodes codes) {
    final span = columnsOf(cols, l);
    if (span == null) return const [];
    final first = span.$1, last = span.$2;
    final h = m.rowH / lanes;
    final x = m.colX[first] + 2, w = m.colX[last] + m.colW[last] - m.colX[first] - 4;
    final box = _LessonBox(
      book: widget.book,
      lesson: l,
      kind: widget.kind,
      colour: widget.colour,
      width: w,
      height: h - 4,
      font: m.font,
      lanes: lanes,
      shrink: shrink,
      codes: codes,
      onTap: widget.onTap == null ? null : () => widget.onTap!(l),
    );
    final mover = widget.mover;
    Widget child = box;
    if (mover != null && mover.mayMove(l)) {
      child = DragTarget<TtLesson>(
        onWillAcceptWithDetails: (d) => d.data != l && _judge(d.data, row, cols[first], l),
        onLeave: (_) => widget.onHint?.call(null),
        onAcceptWithDetails: (d) => _drop(d.data, row, cols[first], l),
        builder: (context, cand, rej) => Stack(
          fit: StackFit.expand,
          children: [
            Draggable<TtLesson>(
              data: l,
              maxSimultaneousDrags: 1,
              onDragStarted: () => _dragging = l,
              onDragEnd: (_) {
                _dragging = null;
                _scrollTimer?.cancel();
                widget.onHint?.call(null);
              },
              onDragUpdate: (d) => _edgeScroll(d.globalPosition),
              feedback: Material(
                color: Colors.transparent,
                child: Opacity(
                  opacity: 0.9,
                  child: SizedBox(
                    width: math.max(w, 90),
                    height: h - 4,
                    child: _LessonBox(book: widget.book, lesson: l, kind: widget.kind, colour: widget.colour, width: math.max(w, 90), height: h - 4, font: m.font, lanes: lanes, lifted: true),
                  ),
                ),
              ),
              childWhenDragging: Opacity(opacity: 0.35, child: box),
              child: box,
            ),
            if (cand.isNotEmpty || rej.isNotEmpty)
              IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: (cand.isNotEmpty ? Ex.teal : Ex.red).withValues(alpha: 0.28),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: cand.isNotEmpty ? Ex.tealInk : Ex.redInk, width: 2),
                  ),
                ),
              ),
          ],
        ),
      );
    }
    return [Positioned(left: x, top: lane * h + 2, width: w, height: h - 4, child: child)];
  }

  /// While a lesson is dragged near the top or bottom of the grid, the rows move.
  void _edgeScroll(Offset global) {
    final ro = context.findRenderObject();
    if (ro is! RenderBox || !_vBody.hasClients) return;
    final p = ro.globalToLocal(global);
    final dy = p.dy - _m.headH;
    final h = ro.size.height - _m.headH;
    _autoScroll = dy < 56 ? -(56 - dy) / 4 : (dy > h - 56 ? (dy - (h - 56)) / 4 : 0);
    if (_autoScroll == 0) {
      _scrollTimer?.cancel();
      _scrollTimer = null;
      return;
    }
    _scrollTimer ??= Timer.periodic(const Duration(milliseconds: 16), (_) {
      if (_dragging == null || _autoScroll == 0 || !_vBody.hasClients) return;
      _vBody.jumpTo((_vBody.offset + _autoScroll).clamp(0, _vBody.position.maxScrollExtent));
    });
  }
}

class _LeftClip extends CustomClipper<Rect> {
  const _LeftClip();
  // clipped above and below, free to the right: the words of a band run on over the lessons' side
  @override
  Rect getClip(Size size) => Rect.fromLTRB(0, 0, size.width + 600, size.height);
  @override
  bool shouldReclip(_LeftClip old) => false;
}

/// One lesson: a softly coloured box with a stronger line of the subject's colour at the left edge, the subject in bold and the teacher under it.
class _LessonBox extends StatelessWidget {
  const _LessonBox({
    required this.book,
    required this.lesson,
    required this.kind,
    required this.colour,
    required this.width,
    required this.height,
    required this.font,
    required this.lanes,
    this.shrink = 1,
    this.codes,
    this.onTap,
    this.lifted = false,
  });

  /// How much smaller than its normal size the whole table is drawn now: when the text would get small, the box says less (short codes, then no teacher).
  final double shrink;
  final TtCodes? codes;
  final TtBook book;
  final TtLesson lesson;
  final TtViewKind kind;
  final bool colour;
  final double width, height, font;
  final int lanes;
  final VoidCallback? onTap;
  final bool lifted;

  @override
  Widget build(BuildContext context) {
    final l = lesson, b = book;
    final all = cellLines(b, l, kind);
    // the text on the screen is font x shrink: below about 9 pixels the names give way to short codes (as large as the box lets them be), below
    // about 6.5 the teacher goes too; hovering or tapping always gives the whole lesson
    final onScreen = font * shrink;
    final stage = codes == null || onScreen >= 9.0 ? 0 : (onScreen >= 6.6 ? 1 : 2);
    final lines = stage == 0 ? all : _codeLines(b, codes!, l, kind, stage);
    // the plain look is soft too: a very light neutral fill, thin pale lines, a quiet accent for a joint lesson
    final edge = colour ? lessonEdge(b, l) : (l.isJoint ? const Color(0xFF7C85B8) : const Color(0xFFB4BBE0));
    final stripe = l.isJoint ? 5.0 : 3.5;
    final room = height;
    final titleSize = stage == 0 ? font : math.min(math.max(font, (stage == 1 ? 11.0 : 10.5) / shrink), height * (stage == 1 ? 0.44 : 0.6)), subSize = stage == 0 ? font * 0.9 : titleSize * 0.62, thirdSize = font * 0.82;
    final canTwo = room - 6 >= titleSize * 1.15 * 2 + subSize * 1.15;
    final canThird = lanes == 1 && room - 6 >= titleSize * 1.15 + subSize * 1.15 + thirdSize * 1.15;
    final full = [for (final x in all) if (x.isNotEmpty) x].join('\n');
    // the same corners in both looks; the fill is painted as ink so a tap shows on it
    final radius = BorderRadius.circular(9);
    final fill = colour
        ? BoxDecoration(gradient: lessonGradient(b, l, kind: kind), borderRadius: radius)
        : BoxDecoration(color: l.isJoint ? const Color(0xFFEBEEF8) : const Color(0xFFF4F5FA), border: Border.all(color: l.isJoint ? const Color(0xFFB4BBE0) : const Color(0xFFE2E5EE)), borderRadius: radius);
    final inner = Stack(
      children: [
        Positioned(left: 0, top: 0, bottom: 0, width: stripe, child: ColoredBox(color: edge)),
        Positioned.fill(
          left: stripe + 5,
          right: 4,
          top: 3,
          bottom: 3,
          child: ClipRect(
            child: OverflowBox(
              alignment: Alignment.centerLeft,
              minHeight: 0,
              maxHeight: double.infinity,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // one long word shrinks to fit; several words may take two lines
                  lines[0].contains(' ')
                      ? Text(lines[0], style: Ex.text(size: titleSize, weight: FontWeight.w700, color: _ink, height: 1.15), maxLines: canTwo ? 2 : 1, overflow: TextOverflow.ellipsis)
                      : SizedBox(
                          width: math.max(10, width - stripe - 10),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(lines[0], style: Ex.text(size: titleSize, weight: FontWeight.w700, color: _ink, height: 1.15), maxLines: 1),
                          ),
                        ),
                  if (lines.length > 1 && lines[1].isNotEmpty)
                    Text(lines[1], style: Ex.text(size: subSize, color: const Color(0xFF454A66), height: 1.15), maxLines: 1, overflow: TextOverflow.ellipsis),
                  if (canThird && lines.length > 2 && lines[2].isNotEmpty)
                    Text(lines[2], style: Ex.text(size: thirdSize, color: const Color(0xFF5B6075), height: 1.15), maxLines: 1, overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
          ),
        ),
      ],
    );
    final shaped = Container(
      foregroundDecoration: lifted ? BoxDecoration(borderRadius: radius, border: Border.all(color: Ex.tealInk, width: 2)) : null,
      child: Ink(decoration: fill, child: ClipRRect(borderRadius: radius, child: inner)),
    );
    return Semantics(
      button: true,
      label: all.where((x) => x.isNotEmpty).join(', '),
      child: ExHint(
        message: full,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: radius,
            onTap: onTap,
            child: shaped,
          ),
        ),
      ),
    );
  }
}

/// What a small box says: the short codes, the title and then the second line (the teacher's codes, or the classes'), by view.
List<String> _codeLines(TtBook b, TtCodes c, TtLesson l, TtViewKind kind, int stage) {
  String join(Iterable<String> x) => x.join('/');
  // a joint lesson of many subjects says the first and how many more: all of them would be too small to read in a small box
  final codes = c.subjects(l.subjects);
  final subjects = codes.length > 2 && l.span < 2 ? '${codes.first}+${codes.length - 1}' : join(codes), teachers = join(c.teachers(l.teachers)), classes = join(c.streams(l.streams));
  switch (kind) {
    case TtViewKind.teacher:
      return [subjects, stage == 1 ? classes : '', ''];
    case TtViewKind.subject:
      return [classes, stage == 1 ? teachers : '', ''];
    case TtViewKind.classes:
    case TtViewKind.full:
    case TtViewKind.grades:
      return [subjects, stage == 1 ? teachers : '', ''];
  }
}

/// Everything about one lesson (what a cell only has room to hint at).
void showLesson(BuildContext context, TtBook b, TtLesson l) {
  final days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
  openSheet<void>(
    context,
    title: l.isJoint ? (b.jointNames[l.joint] ?? 'Joint lesson') : b.subjectName(l.subjects.first),
    builder: (c) => Padding(
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${days[l.day - 1]} · ${hm(l.starts)} to ${hm(l.ends)}${l.week == 0 ? '' : (l.week == 1 ? ' · Week A' : ' · Week B')}${l.room == null ? '' : ' · ${l.room}'}',
            style: Ex.text(size: 14.5, weight: FontWeight.w700),
          ),
          const SizedBox(height: 14),
          if (l.isJoint) const Note('One lesson for all these classes and teachers, at the same time.', tint: Tint.muted),
          _list('Subjects', [for (final s in l.subjects) b.subjectName(s)], [for (final s in l.subjects) b.colours.subject[s]]),
          _list('Teachers', [for (final t in l.teachers) b.teacherName(t)], [for (final t in l.teachers) b.colours.teacher[t]]),
          _list('Classes', [for (final s in l.streams) b.streamLabel(s)], [for (final s in l.streams) b.streams[s]?.colour]),
        ],
      ),
    ),
  );
}

Widget _list(String title, List<String> names, List<int?> colours) => Padding(
  padding: const EdgeInsets.only(top: 14),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: Ex.text(size: 12.5, weight: FontWeight.w800, color: kMuted),
      ),
      const SizedBox(height: 6),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (var i = 0; i < names.length; i++)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: swatchTint(colours[i], 0.3),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: swatchTint(colours[i], 0.7)),
              ),
              child: Text(
                names[i],
                style: Ex.text(size: 14, weight: FontWeight.w600, color: const Color(0xFF14172B)),
              ),
            ),
        ],
      ),
    ],
  ),
);
