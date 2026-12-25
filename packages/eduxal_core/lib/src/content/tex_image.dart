// Renders LaTeX to a PNG off screen (flutter_math), for the paper PDF: the pdf package has no
// maths layout, so formulas go in as crisp images at print resolution with their baseline kept.

import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_math_fork/flutter_math.dart';

class TexImage {
  TexImage(this.png, this.width, this.height, this.baseline);
  final Uint8List png;

  /// Size and baseline from the top, in points at the requested font size.
  final double width;
  final double height;
  final double baseline;
}

final _cache = <String, Future<TexImage?>>{};

/// [size] is the font size in points; the image is drawn at [dpi] for print.
Future<TexImage?> texImage(String tex, {double size = 11, bool display = false, double dpi = 300}) =>
    _cache.putIfAbsent('$display|$size|$tex', () => _render(tex, size, display, dpi));

Future<TexImage?> _render(String tex, double size, bool display, double dpi) async {
  final ratio = dpi / 72; // logical units are points here
  final boundary = RenderRepaintBoundary();
  final view = ui.PlatformDispatcher.instance.implicitView ?? ui.PlatformDispatcher.instance.views.first;
  final root = RenderView(
    view: view,
    configuration: ViewConfiguration(logicalConstraints: BoxConstraints.loose(const Size(2000, 800)), devicePixelRatio: 1),
    child: RenderPositionedBox(alignment: Alignment.topLeft, child: boundary),
  );
  final pipeline = PipelineOwner()..rootNode = root;
  root.prepareInitialFrame();
  final build = BuildOwner(focusManager: FocusManager());
  var failed = false;
  final probe = _BaselineBox();
  final element = RenderObjectToWidgetAdapter<RenderBox>(
    container: boundary,
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: MediaQuery(
        data: const MediaQueryData(),
        child: _Probe(
          probe,
          Math.tex(
            tex,
            mathStyle: display ? MathStyle.display : MathStyle.text,
            textStyle: TextStyle(fontSize: size, color: const Color(0xFF000000)),
            onErrorFallback: (e) {
              failed = true;
              return Text(
                tex,
                style: TextStyle(fontSize: size, color: const Color(0xFF000000)),
              );
            },
          ),
        ),
      ),
    ),
  ).attachToRenderTree(build);
  try {
    build.buildScope(element);
    build.finalizeTree();
    pipeline.flushLayout();
    pipeline.flushCompositingBits();
    pipeline.flushPaint();
    final sz = boundary.size;
    if (sz.isEmpty) return null;
    final base = probe.baseline ?? sz.height * 0.75;
    final img = await boundary.toImage(pixelRatio: ratio);
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    img.dispose();
    if (data == null) return null;
    if (failed) debugPrint('tex fell back to text: $tex');
    return TexImage(data.buffer.asUint8List(), sz.width, sz.height, base);
  } finally {
    build.finalizeTree();
  }
}

// Reads the formula's baseline while laying it out (only a parent may ask a child for it).
class _BaselineBox extends RenderProxyBox {
  double? baseline;
  @override
  void performLayout() {
    super.performLayout();
    baseline = child?.getDistanceToBaseline(TextBaseline.alphabetic, onlyReal: true);
  }
}

class _Probe extends SingleChildRenderObjectWidget {
  const _Probe(this.box, Widget child) : super(child: child);
  final _BaselineBox box;
  @override
  RenderObject createRenderObject(BuildContext context) => box;
}
