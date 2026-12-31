// The timetable grid: the times along the top as a row, the days (and classes) down the left, lessons in the cells. The head row and the
// columns on the left stay where they are while the lessons scroll under them, up and down and sideways, and it stays smooth with
// 30 classes and six days: rows are built as they come into view and have a fixed height.

import 'dart:math' as math;

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:material_ui/material_ui.dart' hide Icons;

import '../screens/office_a_common.dart' show hm;
import '../ui/kit.dart';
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

/// The soft gradient of a lesson: the colours of its teacher, subject and class; a joint lesson gets a richer one of all of them.
Gradient lessonGradient(TtBook b, TtLesson l) {
  final colours = <int>[];
  void add(int? c) {
    if (c != null && !colours.contains(c)) colours.add(c);
  }

  for (final t in l.teachers) {
    add(b.colours.teacher[t]);
  }
  for (final s in l.subjects) {
    add(b.colours.subject[s]);
  }
  for (final s in l.streams) {
    add(b.streams[s]?.colour);
  }
  if (l.joint != null) add(b.colours.joint[l.joint]);
  final amount = l.isJoint ? 0.5 : 0.3;
  final tints = [for (final c in colours.take(9)) swatchTint(c, amount)];
  if (tints.length == 1) tints.add(tints.first);
  return LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: tints);
}

double _rowHeight(double scale) => 66.0 * math.min(scale, 1.9);
double _headHeight(double scale) => 56.0 * math.min(scale, 1.7);

/// A grid of a few rows inside a page that scrolls by itself: as high as its rows.
class TtGridBox extends StatelessWidget {
  const TtGridBox({super.key, required this.book, required this.layout, required this.kind});
  final TtBook book;
  final TtLayout layout;
  final TtViewKind kind;

  @override
  Widget build(BuildContext context) {
    final scale = math.max(1.0, MediaQuery.textScalerOf(context).scale(1));
    return Container(
      height: _headHeight(scale) + _rowHeight(scale) * layout.rows.length + 2,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Ex.white,
        border: Border.all(color: kCardBorder),
        borderRadius: BorderRadius.circular(14),
      ),
      child: TtGrid(book: book, layout: layout, kind: kind, colour: true, onTap: (l) => showLesson(context, book, l)),
    );
  }
}

class TtGrid extends StatefulWidget {
  const TtGrid({super.key, required this.book, required this.layout, required this.kind, required this.colour, this.onTap});
  final TtBook book;
  final TtLayout layout;
  final TtViewKind kind;

  /// Lessons in colour, or plain.
  final bool colour;
  final void Function(TtLesson lesson)? onTap;

  @override
  State<TtGrid> createState() => _TtGridState();
}

class _TtGridState extends State<TtGrid> {
  final _hBody = ScrollController(), _hHead = ScrollController(), _vBody = ScrollController(), _vLeft = ScrollController();

  @override
  void initState() {
    super.initState();
    _hBody.addListener(() {
      if (_hHead.hasClients && _hHead.offset != _hBody.offset) _hHead.jumpTo(_hBody.offset.clamp(0, _hHead.position.maxScrollExtent));
    });
    _vBody.addListener(() {
      if (_vLeft.hasClients && _vLeft.offset != _vBody.offset) _vLeft.jumpTo(_vBody.offset.clamp(0, _vLeft.position.maxScrollExtent));
    });
  }

  @override
  void dispose() {
    _hBody.dispose();
    _hHead.dispose();
    _vBody.dispose();
    _vLeft.dispose();
    super.dispose();
  }

  // The plain look (no colours) is soft: thin pale lines, a very light neutral fill for a lesson, a quiet accent for a joint one.
  Color get _line => widget.colour ? const Color(0xFFE3E5EB) : const Color(0xFFEAECF1);
  Color get _day => widget.colour ? const Color(0xFFB9BDCB) : const Color(0xFFD3D6E0);

  @override
  Widget build(BuildContext context) {
    final lay = widget.layout;
    final wide = isWide(context);
    final scale = math.max(1.0, MediaQuery.textScalerOf(context).scale(1));
    final colW = (wide ? 138.0 : 112.0) * math.min(scale, 1.6), rowH = _rowHeight(scale), headH = _headHeight(scale);
    final scaledLeft = [for (final w in lay.leftWidths) (w * math.min(scale, 1.5)).roundToDouble()];
    // a line on the right of the columns takes one pixel of the width
    final leftW = scaledLeft.fold<double>(0, (a, b) => a + b) + 1;
    final totalW = lay.cols.length * colW;
    final rows = lay.rows;
    final scroll = const ScrollBehavior().copyWith(
      dragDevices: {PointerDeviceKind.touch, PointerDeviceKind.mouse, PointerDeviceKind.trackpad, PointerDeviceKind.stylus},
    );
    return ScrollConfiguration(
      behavior: scroll,
      child: Column(
        children: [
          SizedBox(
            height: headH,
            child: Row(
              children: [
                Container(
                  width: leftW,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F2F6),
                    border: Border(
                      bottom: BorderSide(color: _line),
                      right: BorderSide(color: _line),
                    ),
                  ),
                  child: Row(
                    children: [
                      for (var i = 0; i < lay.leftTitles.length; i++)
                        SizedBox(
                          width: scaledLeft[i],
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                lay.leftTitles[i],
                                style: Ex.text(size: 12, weight: FontWeight.w800, color: kMuted),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    controller: _hHead,
                    scrollDirection: Axis.horizontal,
                    physics: const NeverScrollableScrollPhysics(),
                    child: SizedBox(
                      width: math.max(totalW, 1),
                      height: headH,
                      child: Row(children: [for (final c in lay.cols) _head(c, colW, headH)]),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Row(
              children: [
                SizedBox(
                  width: leftW,
                  child: ListView.builder(
                    controller: _vLeft,
                    physics: const NeverScrollableScrollPhysics(),
                    itemExtent: rowH,
                    itemCount: rows.length,
                    itemBuilder: (context, i) => _left(rows[i], scaledLeft, rowH),
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    controller: _hBody,
                    scrollDirection: Axis.horizontal,
                    child: SizedBox(
                      width: math.max(totalW, 1),
                      child: ListView.builder(
                        controller: _vBody,
                        itemExtent: rowH,
                        itemCount: rows.length,
                        itemBuilder: (context, i) => _row(rows[i], colW, rowH),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _head(TtCol c, double w, double h) => Container(
    width: w,
    height: h,
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
    decoration: BoxDecoration(
      color: widget.colour ? (c.lesson ? const Color(0xFFF1F2F6) : const Color(0xFFE9EAEE)) : (c.lesson ? const Color(0xFFF5F6F9) : const Color(0xFFEEF0F4)),
      border: Border(
        bottom: BorderSide(color: _line),
        right: BorderSide(color: _line),
      ),
    ),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(hm(c.starts), style: Ex.text(size: 14, weight: FontWeight.w800), maxLines: 1),
          Text(
            hm(c.ends),
            style: Ex.text(size: 13, weight: FontWeight.w800, color: kBody),
            maxLines: 1,
          ),
          if (!c.lesson && c.name != null) Text(c.name!, style: Ex.text(size: 11, color: kMuted), maxLines: 1),
        ],
      ),
    ),
  );

  Widget _left(TtRow r, List<double> widths, double h) {
    return Container(
      height: h,
      decoration: BoxDecoration(
        color: Ex.white,
        border: Border(
          bottom: BorderSide(color: _line),
          right: BorderSide(color: _line),
          top: r.firstOfDay ? BorderSide(color: _day, width: 1.5) : BorderSide.none,
        ),
      ),
      child: Row(
        children: [
          for (var i = 0; i < r.labels.length; i++)
            SizedBox(
              width: widths[i],
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  // one word (a day) shrinks to fit rather than break in the middle
                  child: _fitWord(
                    r.labels[i],
                    Text(
                      r.labels[i],
                      // the day and the class are bold; the grade is the lighter word between them
                      style: Ex.text(
                        size: 13.5,
                        weight: i == 1 && r.labels.length == 3 ? FontWeight.w600 : FontWeight.w800,
                        color: i == 1 && r.labels.length == 3 ? kMuted : Ex.ink,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _row(TtRow r, double colW, double rowH) {
    final cols = widget.layout.cols;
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
      decoration: BoxDecoration(
        border: Border(top: r.firstOfDay ? BorderSide(color: _day, width: 1.5) : BorderSide.none),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: Row(
              children: [
                for (final c in cols)
                  Container(
                    width: colW,
                    decoration: BoxDecoration(
                      color: (r.has != null && !r.has!.contains((c.starts, c.ends)))
                          ? (widget.colour ? const Color(0xFFE9EBF0) : const Color(0xFFEEF0F4))
                          : (c.lesson ? Ex.white : (widget.colour ? const Color(0xFFF1F2F5) : const Color(0xFFF3F4F8))),
                      border: Border(
                        bottom: BorderSide(color: _line),
                        right: BorderSide(color: _line),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          for (var i = 0; i < sorted.length; i++) ..._cell(sorted[i], lanes[i], n, colW, rowH, cols, r),
        ],
      ),
    );
  }

  Iterable<Widget> _cell(TtLesson l, int lane, int lanes, double colW, double rowH, List<TtCol> cols, TtRow row) {
    final span = columnsOf(cols, l);
    if (span == null) return const [];
    final first = span.$1, last = span.$2;
    final b = widget.book, h = rowH / lanes;
    final lines = cellLines(b, l, widget.kind);
    final decoration = widget.colour
        ? BoxDecoration(
            gradient: lessonGradient(b, l),
            borderRadius: BorderRadius.circular(9),
            border: Border.all(color: Colors.white.withValues(alpha: 0.8)),
          )
        : BoxDecoration(
            color: l.isJoint ? const Color(0xFFEBEEF8) : const Color(0xFFF4F5FA),
            borderRadius: BorderRadius.circular(9),
            border: Border.all(color: l.isJoint ? const Color(0xFFB4BBE0) : const Color(0xFFE2E5EE)),
          );
    final bold = l.isJoint ? FontWeight.w800 : FontWeight.w700;
    return [
      Positioned(
        left: first * colW + 2,
        top: lane * h + 2,
        width: (last - first + 1) * colW - 4,
        height: h - 4,
        child: Semantics(
          button: true,
          label: lines.where((x) => x.isNotEmpty).join(', '),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: BorderRadius.circular(9),
              onTap: widget.onTap == null ? null : () => widget.onTap!(l),
              child: Ink(
                decoration: decoration,
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                child: ClipRect(
                  child: OverflowBox(
                    alignment: Alignment.centerLeft,
                    minHeight: 0,
                    maxHeight: double.infinity,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          lines[0],
                          style: Ex.text(size: 12.5, weight: bold, color: const Color(0xFF14172B), height: 1.15),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (lines.length > 1 && lines[1].isNotEmpty)
                          Text(
                            lines[1],
                            style: Ex.text(size: 11.5, color: const Color(0xFF30344C), height: 1.15),
                            maxLines: lanes > 1 ? 1 : 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        if (lines.length > 2 && lines[2].isNotEmpty && lanes == 1)
                          Text(
                            lines[2],
                            style: Ex.text(size: 11, color: const Color(0xFF454A66), height: 1.15),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ];
  }
}

Widget _fitWord(String word, Widget text) => word.contains(' ') ? text : FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: text);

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
