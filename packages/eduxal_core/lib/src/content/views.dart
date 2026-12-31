// Lessons and questions on screen (phone, tablet, desktop), shared by the customer app and Console
// (content format agreed Dec 22 2026):
// restricted Markdown with LaTeX ($…$), lesson blocks, question parts with marks, options and
// answer spaces drawn from the same geometry the paper uses (space_geom.dart), scaled to fit.

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_math_fork/flutter_math.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import '../theme.dart';
import '../widgets/controls.dart';
import 'model.dart';
import 'rich.dart';
import 'space_geom.dart';

/// Fetches a lesson's image or video bytes (cached by the app); null when not available.
typedef MediaLoader = Future<Uint8List?> Function(String lesson, String media);

/// Builds a lesson video (apps play it their own way); without one the poster shows.
typedef VideoBuilder = Widget Function(BuildContext context, String lesson, Media video, Media? poster);

/// The lesson's title for the videos below it: a video without its own cover shows it on the drawn thumbnail.
class VideoTitle extends InheritedWidget {
  const VideoTitle({super.key, required this.title, required super.child});
  final String title;
  static String? of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<VideoTitle>()?.title;
  @override
  bool updateShouldNotify(VideoTitle old) => old.title != title;
}

// the apps' shared look: cards, hairlines and tints
const _border = Color(0xFFEAECF0);
const _muted = Color(0xFF5B6075);
const _body = Color(0xFF3D4366);
const _tealBg = Color(0xFFE0F5F1), _tealFg = Color(0xFF00695C);
const _amberBg = Color(0xFFFFF4E0), _amberFg = Color(0xFF8A5300);

/// Marks a block, stem or part that changed from the version being compared with.
Widget changedMark(Widget child, {bool on = true}) => !on
    ? child
    : Container(
        padding: const EdgeInsets.only(left: 10),
        decoration: const BoxDecoration(
          border: Border(left: BorderSide(color: Color(0xFFE8A33D), width: 3)),
        ),
        child: child,
      );

class _Chip extends StatelessWidget {
  const _Chip(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(color: const Color(0xFFF2F1EC), borderRadius: BorderRadius.circular(Rad.badge)),
    child: Text(
      text,
      style: Ex.text(size: 12, weight: FontWeight.w600, color: _muted),
    ),
  );
}

// ---------- rich text ----------

List<InlineSpan> _spans(List<Inline> xs, TextStyle base) => [
  for (final x in xs)
    switch (x) {
      Words w => TextSpan(
        text: w.text,
        style: base.copyWith(fontWeight: w.bold ? FontWeight.w700 : null, fontStyle: w.italic ? FontStyle.italic : null),
      ),
      Maths m => WidgetSpan(
        alignment: PlaceholderAlignment.middle,
        child: Math.tex(
          m.tex,
          mathStyle: m.display ? MathStyle.display : MathStyle.text,
          textStyle: base.copyWith(fontSize: (base.fontSize ?? 15) * 1.08),
          onErrorFallback: (e) => Text(
            m.tex,
            style: base.copyWith(fontFamily: 'monospace', color: _muted),
          ),
        ),
      ),
    },
];

/// The first line of some wording with its maths drawn, cut with an ellipsis: for list rows.
class RichLine extends StatelessWidget {
  const RichLine(this.src, {super.key, this.style, this.maxLines = 1});
  final String src;
  final TextStyle? style;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    final base = style ?? Ex.text(size: 14, color: Ex.ink);
    final spans = <InlineSpan>[];
    for (final p in parseRich(src)) {
      if (spans.isNotEmpty) spans.add(TextSpan(text: ' ', style: base));
      switch (p) {
        case TextPara t:
          spans.addAll(_spans(t.inlines, base));
        case MathPara m:
          spans.addAll(_spans([Maths(m.tex)], base));
        case ListPara l:
          for (final it in l.items) {
            spans.addAll(_spans(it, base));
            spans.add(TextSpan(text: ' ', style: base));
          }
        case TablePara _:
          break;
      }
    }
    return Text.rich(
      TextSpan(children: spans),
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
    );
  }
}

/// Restricted Markdown with maths, laid out for the screen.
class RichView extends StatelessWidget {
  const RichView(this.src, {super.key, this.style, this.gap = 10});
  final String src;
  final TextStyle? style;
  final double gap;

  @override
  Widget build(BuildContext context) {
    final base = style ?? Ex.text(size: 15.5, color: Ex.ink, height: 1.5);
    final paras = parseRich(src);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, p) in paras.indexed)
          Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0 : gap),
            child: switch (p) {
              TextPara t => Text.rich(TextSpan(children: _spans(t.inlines, base))),
              MathPara m => SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Math.tex(
                    m.tex,
                    mathStyle: MathStyle.display,
                    textStyle: base.copyWith(fontSize: (base.fontSize ?? 15) * 1.1),
                  ),
                ),
              ),
              ListPara l => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final (k, it) in l.items.indexed)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: 26,
                            child: Text(
                              l.ordered ? '${l.start + k}.' : '•',
                              style: base.copyWith(color: _muted, fontWeight: FontWeight.w600),
                            ),
                          ),
                          Expanded(child: Text.rich(TextSpan(children: _spans(it, base)))),
                        ],
                      ),
                    ),
                ],
              ),
              TablePara t => SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: _border),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Table(
                    defaultColumnWidth: const IntrinsicColumnWidth(),
                    border: const TableBorder(
                      horizontalInside: BorderSide(color: _border),
                      verticalInside: BorderSide(color: _border),
                    ),
                    children: [
                      TableRow(
                        decoration: const BoxDecoration(color: Color(0xFFF3F5F8)),
                        children: [for (final c in t.head) _cell(c, base.copyWith(fontWeight: FontWeight.w700))],
                      ),
                      for (final r in t.rows) TableRow(children: [for (var k = 0; k < t.head.length; k++) _cell(k < r.length ? r[k] : const [], base)]),
                    ],
                  ),
                ),
              ),
            },
          ),
      ],
    );
  }

  Widget _cell(List<Inline> xs, TextStyle st) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
    child: Text.rich(TextSpan(children: _spans(xs, st))),
  );
}

// ---------- media ----------

/// A lesson's image (PNG, JPEG, WebP, GIF or SVG), cached for offline use.
class ContentImage extends StatelessWidget {
  const ContentImage({super.key, required this.load, required this.lesson, required this.media, this.maxHeight = 360, this.zoom = true});
  final MediaLoader load;
  final String lesson;
  final Media media;
  final double maxHeight;

  /// Tap opens it full screen to zoom (off for video posters).
  final bool zoom;

  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List?>(
    future: load(lesson, media.id),
    builder: (context, snap) {
      final ratio = (media.width != null && media.height != null && media.height! > 0) ? media.width! / media.height! : 16 / 9;
      final b = snap.data;
      Widget child;
      if (b == null) {
        child = Container(
          color: const Color(0xFFF1F3F6),
          alignment: Alignment.center,
          child: snap.connectionState == ConnectionState.done
              ? Text('Image not on this device yet', style: Ex.text(size: 13, color: _muted))
              : const SizedBox(width: 18, height: 18, child: ExSpinner(strokeWidth: 2)),
        );
      } else {
        child = media.isSvg ? SvgPicture.memory(b, fit: BoxFit.contain) : Image.memory(b, fit: BoxFit.contain);
      }
      Widget shown = ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: AspectRatio(aspectRatio: ratio, child: child),
      );
      if (zoom && b != null) {
        shown = MouseRegion(
          cursor: SystemMouseCursors.zoomIn,
          child: GestureDetector(onTap: () => _openZoom(context, b), child: shown),
        );
      }
      return Semantics(image: true, label: media.alt, button: zoom && b != null, child: shown);
    },
  );
  void _openZoom(BuildContext context, Uint8List b) => Navigator.of(context, rootNavigator: true).push(
    PageRouteBuilder<void>(
      opaque: true,
      transitionDuration: const Duration(milliseconds: 160),
      transitionsBuilder: (_, a, _, child) => FadeTransition(opacity: a, child: child),
      pageBuilder: (context, _, _) => Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: Stack(
            children: [
              Positioned.fill(
                child: InteractiveViewer(
                  maxScale: 5,
                  child: Center(child: media.isSvg ? SvgPicture.memory(b, fit: BoxFit.contain) : Image.memory(b, fit: BoxFit.contain)),
                ),
              ),
              Positioned(
                left: 8,
                top: 8,
                child: IconButton(
                  tooltip: 'Close',
                  style: IconButton.styleFrom(backgroundColor: Colors.black45, foregroundColor: Colors.white),
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: const Icon(LucideIcons.x),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

// ---------- lesson ----------

/// A whole lesson: objectives, then its blocks in order. Reading width is capped on wide screens.
class LessonView extends StatelessWidget {
  const LessonView({super.key, required this.lesson, required this.id, required this.load, this.video, this.changed = const {}, this.openSource});
  final Lesson lesson;
  final String id;
  final MediaLoader load;
  final VideoBuilder? video;

  /// Given, files taken from the web show "Source: credit, licence, link" under them (for reviewers; Console).
  final void Function(String url)? openSource;

  /// Indexes of blocks that changed (compare view); they get a side mark.
  final Set<int> changed;

  Widget _source(Media? m) {
    final src = m?.source;
    final open = openSource;
    if (src == null || open == null) return const SizedBox.shrink();
    final host = Uri.tryParse(src.url)?.host.replaceFirst(RegExp(r'^www\.'), '') ?? src.url;
    final lead = [src.credit, src.licence].whereType<String>().join(', ');
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
      child: Semantics(
        link: true,
        label: 'Source: ${lead.isEmpty ? '' : '$lead, '}$host',
        child: InkWell(
          onTap: () => open(src.url),
          child: Text.rich(
            TextSpan(
              style: Ex.text(size: 12.5, color: _muted),
              children: [
                const TextSpan(text: 'Source: '),
                if (lead.isNotEmpty) TextSpan(text: '$lead, '),
                TextSpan(
                  text: host,
                  style: const TextStyle(color: Ex.tealInk, decoration: TextDecoration.underline),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    Widget card(Widget child) => Container(
      margin: const EdgeInsets.only(top: 14),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Ex.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _border),
      ),
      child: child,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (lesson.objectives.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 6),
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            decoration: BoxDecoration(color: _tealBg, borderRadius: BorderRadius.circular(18)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'YOU WILL LEARN TO',
                  style: Ex.text(size: 12, weight: FontWeight.w700, color: _tealFg).copyWith(letterSpacing: 0.6),
                ),
                for (final o in lesson.objectives)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 3),
                          child: Icon(LucideIcons.circleCheck, size: 17, color: _tealFg),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: RichView(o, style: Ex.text(size: 15, color: Ex.ink, height: 1.45)),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        for (final (bi, b) in lesson.blocks.indexed)
          changedMark(on: changed.contains(bi), switch (b.type) {
            'heading' => Padding(
              padding: EdgeInsets.only(top: b.level <= 1 ? 26 : 20),
              child: Text(
                b.text,
                style: Ex.heading(size: b.level <= 1 ? 21 : 17.5, weight: FontWeight.w700),
              ),
            ),
            'text' => Padding(padding: const EdgeInsets.only(top: 12), child: RichView(b.text)),
            'image' when lesson.media[b.media] != null => card(
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: ContentImage(load: load, lesson: id, media: lesson.media[b.media]!),
                  ),
                  if ((b.caption ?? '').isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                      child: Text(b.caption!, style: Ex.text(size: 13, color: _muted)),
                    ),
                  _source(lesson.media[b.media]),
                ],
              ),
            ),
            'video' when lesson.media[b.media] != null => card(
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  video != null
                      ? VideoTitle(title: lesson.title, child: video!(context, id, lesson.media[b.media]!, lesson.media[lesson.media[b.media]!.poster]))
                      : (lesson.media[lesson.media[b.media]!.poster] != null
                          ? ContentImage(load: load, lesson: id, media: lesson.media[lesson.media[b.media]!.poster]!)
                          : const AspectRatio(
                              aspectRatio: 16 / 9,
                              child: ColoredBox(
                                color: Ex.ink,
                                child: Center(child: Icon(LucideIcons.play, color: Colors.white)),
                              ),
                            )),
                  if ((b.caption ?? '').isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                      child: Text(b.caption!, style: Ex.text(size: 13, color: _muted)),
                    ),
                  if ((b.caption ?? '').isEmpty && lesson.media[b.media]!.source != null && openSource != null) const SizedBox(height: 10),
                  _source(lesson.media[b.media]),
                ],
              ),
            ),
            'example' => card(
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(width: 4, color: Ex.ink),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              (b.title ?? '').isEmpty ? 'Example' : b.title!,
                              style: Ex.text(size: 13.5, weight: FontWeight.w700, color: _muted),
                            ),
                            const SizedBox(height: 6),
                            RichView(b.text),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            'note' => Container(
              margin: const EdgeInsets.only(top: 14),
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              decoration: BoxDecoration(color: _amberBg, borderRadius: BorderRadius.circular(14)),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Icon(LucideIcons.lightbulb, size: 18, color: _amberFg),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: RichView(b.text, style: Ex.text(size: 15, color: Ex.ink, height: 1.5)),
                  ),
                ],
              ),
            ),
            _ => const SizedBox.shrink(),
          }),
      ],
    );
  }
}

// ---------- questions ----------

/// One question as the student sees it (and, with [answers], the model answer and rubric for the
/// teacher). Answer spaces keep their paper shape, scaled to the width.
class QuestionView extends StatelessWidget {
  const QuestionView({
    super.key,
    required this.q,
    required this.lesson,
    required this.load,
    this.number,
    this.answers = false,
    this.spaces = true,
    this.stemChanged = false,
    this.changedParts = const {},
    this.picks,
    this.onPick,
  });
  final Question q;
  final String? lesson;

  /// The option chosen in each part (null = none), when someone answers or answered on screen.
  final List<int?>? picks;

  /// Makes the options tappable.
  final void Function(int part, int option)? onPick;
  final MediaLoader load;

  /// Compare view: the stem changed, and which parts (by index) changed.
  final bool stemChanged;
  final Set<int> changedParts;
  final int? number;
  final bool answers;
  final bool spaces;

  @override
  Widget build(BuildContext context) {
    Widget figures(List<String> ids) => Column(
      children: [
        for (final f in ids)
          if (q.media[f] != null && lesson != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Align(
                alignment: Alignment.centerLeft,
                child: ContentImage(load: load, lesson: lesson!, media: q.media[f]!, maxHeight: 200),
              ),
            ),
      ],
    );
    final single = q.parts.length == 1 && q.parts.first.label == null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        changedMark(
          on: stemChanged,
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (number != null)
                SizedBox(
                  width: 30,
                  child: Text('$number.', style: Ex.text(size: 16, weight: FontWeight.w700, height: 1.45)),
                ),
              Expanded(child: RichView(q.stem)),
              if (single) _Marks(q.marks),
            ],
          ),
        ),
        figures(q.figures),
        for (final (pi, p) in q.parts.indexed)
          Padding(
            padding: EdgeInsets.only(top: 14, left: number != null ? 30 : 0),
            child: changedMark(
              on: changedParts.contains(pi),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (p.text.isNotEmpty || p.label != null)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (p.label != null)
                          SizedBox(
                            width: 30,
                            child: Text('(${p.label})', style: Ex.text(size: 15.5, weight: FontWeight.w600, height: 1.5)),
                          ),
                        Expanded(child: RichView(p.text)),
                        if (!single) _Marks(p.marks),
                      ],
                    ),
                  figures(p.figures),
                  if (p.options.isNotEmpty)
                    for (final (i, o) in p.options.indexed)
                      _Option(
                        letter(i),
                        o,
                        // right (once answers show), chosen, or chosen and wrong
                        fill: answers && p.answer == i
                            ? Ex.teal
                            : (picks?.elementAtOrNull(pi) ?? -1) != i
                            ? null
                            : answers
                            ? Ex.redInk
                            : Ex.ink,
                        chosen: picks?.elementAtOrNull(pi) == i,
                        onTap: onPick == null ? null : () => onPick!(pi, i),
                      ),
                  if (spaces)
                    for (final sp in p.spaces)
                      if (sp.kind != 'choice' && sp.kind != 'none')
                        Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: SpaceView(space: sp),
                        ),
                  if (answers && (p.answer != null || p.rubric.isNotEmpty)) _AnswerBox(p),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _Option extends StatelessWidget {
  const _Option(this.letter, this.text, {this.fill, required this.chosen, this.onTap});
  final String letter;
  final String text;
  final Color? fill;
  final bool chosen;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final row = Row(
      children: [
        Container(
          width: 26,
          height: 26,
          alignment: Alignment.center,
          decoration: BoxDecoration(shape: BoxShape.circle, color: fill, border: Border.all(color: fill ?? const Color(0xFF9AA1AE), width: 1.4)),
          child: Text(letter, style: Ex.text(size: 12, weight: FontWeight.w700, color: fill == null ? _muted : Ex.white)),
        ),
        const SizedBox(width: 12),
        Expanded(child: RichView(text)),
      ],
    );
    if (onTap == null) return Padding(padding: const EdgeInsets.only(top: 8), child: row);
    // a whole row to tap, not just the letter
    return Semantics(
      button: true,
      selected: chosen,
      child: Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Material(
          color: chosen ? const Color(0xFFEEF0F6) : Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: chosen ? Ex.ink : const Color(0xFFDDE0E8), width: chosen ? 1.6 : 1),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: onTap,
            child: Padding(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13), child: IgnorePointer(child: row)),
          ),
        ),
      ),
    );
  }
}

class _Marks extends StatelessWidget {
  const _Marks(this.marks);
  final int marks;
  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.only(left: 10, top: 2), child: _Chip(marks == 1 ? '1 mark' : '$marks marks'));
}

class _AnswerBox extends StatelessWidget {
  const _AnswerBox(this.p);
  final Part p;
  @override
  Widget build(BuildContext context) {
    final st = Ex.text(size: 14, color: Ex.ink, height: 1.45);
    final ans = p.answer is int && p.options.isNotEmpty ? '${letter(p.answer as int)}: ${p.options[p.answer as int]}' : '${p.answer ?? ''}';
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      decoration: BoxDecoration(color: _tealBg, borderRadius: BorderRadius.circular(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (ans.isNotEmpty) RichView('**Answer:** $ans', style: st),
          for (final r in p.rubric)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: RichView(
                '**${r.marks}** · ${r.point}${r.accept.isEmpty ? '' : ' · also accept ${r.accept.join(', ')}'}',
                style: st.copyWith(color: _body),
              ),
            ),
        ],
      ),
    );
  }
}

/// One answer space drawn from the paper geometry, scaled to the width keeping its shape.
class SpaceView extends StatelessWidget {
  const SpaceView({super.key, required this.space});
  final Space space;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      const paperWidth = 180.0; // mm: A4 less margins, minus the question indent
      final scale = math.min(box.maxWidth / paperWidth, 3.6);
      final shape = spaceShape(space, paperWidth);
      return SizedBox(
        width: paperWidth * scale,
        height: shape.height * scale,
        child: CustomPaint(painter: _PrimPainter(shape.prims, scale)),
      );
    },
  );
}

class _PrimPainter extends CustomPainter {
  _PrimPainter(this.prims, this.k);
  final List<Prim> prims;
  final double k;

  Color _c(double tone) => Color.lerp(Ex.ink, Colors.white, tone)!;

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in prims) {
      switch (p) {
        case PLine l:
          canvas.drawLine(
            Offset(l.x1 * k, l.y1 * k),
            Offset(l.x2 * k, l.y2 * k),
            Paint()
              ..color = _c(l.tone)
              ..strokeWidth = math.max(0.6, l.weight * k),
          );
        case PRect r:
          canvas.drawRRect(
            RRect.fromRectAndRadius(Rect.fromLTWH(r.x * k, r.y * k, r.w * k, r.h * k), Radius.circular(r.radius * k)),
            Paint()
              ..style = PaintingStyle.stroke
              ..color = _c(r.tone)
              ..strokeWidth = math.max(0.8, r.weight * k),
          );
        case PCircle c:
          canvas.drawCircle(
            Offset(c.x * k, c.y * k),
            c.r * k,
            Paint()
              ..color = _c(c.tone)
              ..style = c.weight >= c.r ? PaintingStyle.fill : PaintingStyle.stroke
              ..strokeWidth = math.max(0.8, c.weight * k),
          );
        case PText t:
          // pt to mm: 1 pt = 0.3528 mm
          final tp = TextPainter(
            text: TextSpan(
              text: t.text,
              style: Ex.text(size: math.max(10.5, t.size * 0.3528 * k), weight: t.bold ? FontWeight.w700 : FontWeight.w500, color: const Color(0xFF3A4152)),
            ),
            textDirection: TextDirection.ltr,
            maxLines: 1,
            ellipsis: '…',
          )..layout(maxWidth: t.width == null ? double.infinity : t.width! * k);
          final x = t.centre ? t.x * k - tp.width / 2 : (t.right ? t.x * k - tp.width : t.x * k);
          tp.paint(canvas, Offset(x, t.y * k));
      }
    }
  }

  @override
  bool shouldRepaint(_PrimPainter old) => old.prims != prims || old.k != k;
}
