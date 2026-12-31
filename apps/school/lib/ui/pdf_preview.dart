// The preview of a PDF, one page for the whole app: papers, timetables, lists. It shows the real pages of the file (drawn from the PDF itself, so
// what is seen is what is printed), all of them, with a zoom, the page number and, on wide screens, a list of small pages at the left. Print opens the
// system's print dialog; Save asks where to put the file. Pages are drawn only when they come into view and only a few are kept, so a class set of
// hundreds of pages stays light. Nothing is fetched while it runs: the `printing` package draws with the system's own PDF code on Android, iOS and
// macOS, and with PDFium that is built into the app on Windows and Linux.
//
//   await openPdfPreview(context, title: 'Timetable', file: 'timetable.pdf', make: () => makeTheBytes(), options: (c) => MyChoices());
//
// [options] is shown beside the pages (in a sheet on phones). When a choice changes, it calls `PdfPreviewScope.of(context).refresh()` and the PDF is
// made again; the old pages stay in view, quietly, until the new ones are ready.

import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:pdf/pdf.dart' show PdfPageFormat;
import 'package:printing/printing.dart' show Printing;

import '../screens/fin_pdf.dart' as fin show saveFile;
import 'kit.dart';
import 'scope.dart';

/// Draws one page (counted from 0) of the PDF at [dpi], or null where this device cannot. Replaced in tests.
typedef PdfPageImager = Future<ui.Image?> Function(Uint8List pdf, int page, double dpi);

/// Prints the PDF with the system's dialog; false where there is none.
typedef PdfPrinter = Future<bool> Function(Uint8List pdf, String name, PdfPageFormat format);

Future<ui.Image?> _drawPage(Uint8List pdf, int page, double dpi) async {
  final info = await Printing.info();
  if (!info.canRaster) return null;
  await for (final r in Printing.raster(pdf, pages: [page], dpi: dpi)) {
    return r.toImage();
  }
  return null;
}

Future<bool> _print(Uint8List pdf, String name, PdfPageFormat format) async {
  final info = await Printing.info();
  if (!info.canPrint) return false;
  await Printing.layoutPdf(onLayout: (_) async => pdf, name: name, format: format, dynamicLayout: false);
  return true;
}

@visibleForTesting
PdfPageImager pdfPageImager = _drawPage;
@visibleForTesting
PdfPrinter pdfPrinter = _print;

/// Saves the file (asks where). Replaced in tests.
@visibleForTesting
Future<void> Function(BuildContext context, String title, String file, Uint8List bytes) pdfSaver = (context, title, file, bytes) => fin.saveFile(context, title: title, name: file, bytes: bytes, said: 'Saved as a PDF.');

/// The pages of a PDF: how many, and the size of each in points. Read from the file's own page entries, without drawing anything.
({int count, List<(double, double)> sizes}) pdfPages(Uint8List pdf) {
  final text = String.fromCharCodes(pdf);
  final sizes = <(double, double)>[];
  var media = (595.28, 841.89);
  final box = RegExp(r'/MediaBox\s*\[\s*([-\d.]+)\s+([-\d.]+)\s+([-\d.]+)\s+([-\d.]+)\s*\]');
  for (final m in RegExp(r'/Type\s*/Page(?![A-Za-z])').allMatches(text)) {
    // the page's own dictionary ends at its closing; its MediaBox stands inside it
    final end = text.indexOf('endobj', m.end);
    final from = text.lastIndexOf('obj', m.start);
    final part = text.substring(math.max(0, from), end < 0 ? text.length : end);
    final b = box.firstMatch(part);
    if (b != null) {
      final w = double.parse(b[3]!) - double.parse(b[1]!), h = double.parse(b[4]!) - double.parse(b[2]!);
      if (w > 0 && h > 0) media = (w, h);
    }
    sizes.add(media);
  }
  return (count: sizes.length, sizes: sizes);
}

/// The pages of a file the page entries of which cannot be read as text (another maker than ours): counted by drawing each tiny.
Future<({int count, List<(double, double)> sizes})> pdfPagesByDrawing(Uint8List pdf) async {
  final sizes = <(double, double)>[];
  try {
    await for (final r in Printing.raster(pdf, dpi: 6)) {
      sizes.add((r.width * 72 / 6, r.height * 72 / 6));
    }
  } catch (_) {}
  return (count: sizes.length, sizes: sizes);
}

/// What a choice calls to have the PDF made again.
class PdfPreviewScope extends InheritedWidget {
  const PdfPreviewScope({super.key, required this.refresh, required super.child});
  final VoidCallback refresh;
  static PdfPreviewScope of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<PdfPreviewScope>()!;
  static PdfPreviewScope? maybeOf(BuildContext context) => context.dependOnInheritedWidgetOfExactType<PdfPreviewScope>();
  @override
  bool updateShouldNotify(PdfPreviewScope old) => false;
}

/// Opens the preview as a full page. [make] makes the PDF (again each time a choice changes), [file] is the name to save it under.
Future<void> openPdfPreview(
  BuildContext context, {
  required String title,
  required String file,
  required Future<Uint8List> Function() make,
  Widget Function(BuildContext)? options,
}) {
  final school = School.maybeOf(context);
  return Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(
      builder: (_) {
        final page = PdfPreviewPage(title: title, file: file, make: make, options: options);
        return school == null ? page : School(ctx: school, child: page);
      },
    ),
  );
}

class PdfPreviewPage extends StatefulWidget {
  const PdfPreviewPage({super.key, required this.title, required this.file, required this.make, this.options});
  final String title;
  final String file;
  final Future<Uint8List> Function() make;
  final Widget Function(BuildContext)? options;
  @override
  State<PdfPreviewPage> createState() => _PdfPreviewPageState();
}

/// Draws the pages that are asked for, nearest to the one in view first, one at a time, and keeps only a few.
class _Pages extends ChangeNotifier {
  _Pages(this.pdf);
  final Uint8List pdf;
  static const maxFull = 6, maxThumbs = 60;
  bool disposed = false;
  bool unavailable = false;
  int focus = 0;
  final _full = <int, (double, ui.Image)>{};
  final _thumbs = <int, (double, ui.Image)>{};
  final _want = <(int, bool), double>{};
  bool _busy = false;

  /// The latest picture of a page and the resolution it has (a clone to hold, or null).
  ui.Image? picture(int page, bool thumb) {
    final e = (thumb ? _thumbs : _full)[page];
    if (e == null) return null;
    // most recently used last
    final m = thumb ? _thumbs : _full;
    m.remove(page);
    m[page] = e;
    return e.$2.clone();
  }

  double? dpiOf(int page, bool thumb) => (thumb ? _thumbs : _full)[page]?.$1;

  void want(int page, bool thumb, double dpi) {
    final have = dpiOf(page, thumb);
    if (have != null && have >= dpi * 0.95) return;
    if (_want[(page, thumb)] == dpi) return;
    _want[(page, thumb)] = dpi;
    _pump();
  }

  void unwant(int page, bool thumb) => _want.remove((page, thumb));

  Future<void> _pump() async {
    if (_busy || disposed) return;
    _busy = true;
    try {
      while (!disposed && _want.isNotEmpty) {
        // the full page in view first, then the small ones, each nearest to the page in view
        final keys = _want.keys.toList()..sort((a, b) => ((a.$2 ? 1000000 : 0) + (a.$1 - focus).abs()).compareTo((b.$2 ? 1000000 : 0) + (b.$1 - focus).abs()));
        final k = keys.first;
        final dpi = _want.remove(k)!;
        ui.Image? img;
        try {
          img = await pdfPageImager(pdf, k.$1, dpi);
        } catch (_) {
          img = null;
        }
        if (disposed) {
          img?.dispose();
          return;
        }
        if (img == null) {
          unavailable = true;
          _want.clear();
          notifyListeners();
          return;
        }
        final m = k.$2 ? _thumbs : _full;
        m.remove(k.$1)?.$2.dispose();
        m[k.$1] = (dpi, img);
        final cap = k.$2 ? maxThumbs : maxFull;
        while (m.length > cap) {
          m.remove(m.keys.first)?.$2.dispose();
        }
        notifyListeners();
      }
    } finally {
      _busy = false;
    }
  }

  @override
  void dispose() {
    disposed = true;
    for (final e in [..._full.values, ..._thumbs.values]) {
      e.$2.dispose();
    }
    _full.clear();
    _thumbs.clear();
    super.dispose();
  }
}

class _PdfPreviewPageState extends State<PdfPreviewPage> {
  Uint8List? _bytes;
  _Pages? _pages;
  ({int count, List<(double, double)> sizes}) _info = (count: 0, sizes: const []);
  Object? _error;
  bool _making = true;
  int _gen = 0;
  Timer? _later;
  double _zoom = 1;
  int _page = 0;
  final _scroll = ScrollController();
  final _thumbScroll = ScrollController();
  double _viewW = 0, _viewH = 0;

  static const _gap = 14.0, _steps = [0.5, 0.75, 1.0, 1.25, 1.5, 2.0, 3.0];

  @override
  void initState() {
    super.initState();
    _make();
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _later?.cancel();
    _gen++;
    _scroll.dispose();
    _thumbScroll.dispose();
    _pages?.dispose();
    super.dispose();
  }

  void _refresh() {
    _later?.cancel();
    _later = Timer(const Duration(milliseconds: 250), _make);
  }

  Future<void> _make() async {
    final gen = ++_gen;
    setState(() {
      _making = true;
      _error = null;
    });
    try {
      final bytes = await widget.make();
      if (!mounted || gen != _gen) return;
      var info = pdfPages(bytes);
      if (info.count == 0) info = await pdfPagesByDrawing(bytes);
      if (info.count == 0) throw StateError('empty');
      if (!mounted || gen != _gen) return;
      final old = _pages;
      setState(() {
        _bytes = bytes;
        _info = info;
        _pages = _Pages(bytes);
        _page = math.min(_page, info.count - 1);
        _making = false;
      });
      // the old pictures go once nothing draws them
      WidgetsBinding.instance.addPostFrameCallback((_) => old?.dispose());
    } catch (e) {
      if (!mounted || gen != _gen) return;
      setState(() {
        _error = e;
        _making = false;
      });
    }
  }

  // ---- geometry: every page's height is known from its size, so the list needs no measuring ----

  double get _fitW => math.max(120, math.min(_viewW - 32, 1100));
  double get _pageW => _fitW * _zoom;
  double _heightOf(int i) => _pageW * _info.sizes[i].$2 / _info.sizes[i].$1;
  double _offsetOf(int i) {
    var y = _gap;
    for (var k = 0; k < i; k++) {
      y += _heightOf(k) + _gap;
    }
    return y - _gap;
  }

  int _pageAt(double offset) {
    var y = 0.0;
    for (var i = 0; i < _info.count; i++) {
      y += _heightOf(i) + _gap;
      if (offset < y) return i;
    }
    return math.max(0, _info.count - 1);
  }

  void _onScroll() {
    if (_info.count == 0 || !_scroll.hasClients) return;
    final p = _pageAt(_scroll.offset + _viewH * 0.35);
    _pages?.focus = p;
    if (p != _page) setState(() => _page = p);
  }

  void _go(int p) {
    p = p.clamp(0, math.max(0, _info.count - 1));
    setState(() => _page = p);
    if (_scroll.hasClients) _scroll.jumpTo(math.min(_offsetOf(p), _scroll.position.maxScrollExtent));
  }

  void _zoomTo(double z) {
    final keep = _page;
    setState(() => _zoom = z);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) _scroll.jumpTo(math.min(_offsetOf(keep), _scroll.position.maxScrollExtent));
    });
  }

  void _step(int d) {
    var i = _steps.indexWhere((s) => s >= _zoom - 0.001);
    if (i < 0) i = _steps.length - 1;
    final n = (i + d).clamp(0, _steps.length - 1);
    _zoomTo(_steps[n]);
  }

  // ---- actions ----

  Future<void> _printIt() async {
    final b = _bytes;
    if (b == null) return;
    final s = _info.sizes.isEmpty ? (595.28, 841.89) : _info.sizes.first;
    try {
      final ok = await pdfPrinter(b, widget.file, PdfPageFormat(s.$1, s.$2));
      if (!ok) toast('This device cannot print from here. Save the file and print it from there.', bad: true);
    } catch (e) {
      toast('Could not print. Save the file and print it from there.', bad: true);
    }
  }

  Future<void> _save() async {
    final b = _bytes;
    if (b == null) return;
    await pdfSaver(context, 'Save ${widget.title}', widget.file, b);
  }

  Widget _scoped(Widget child) => PdfPreviewScope(refresh: _refresh, child: child);

  Future<void> _openChoices() => openSheet<void>(context, title: 'Choices', builder: (c) => _scoped(widget.options!(c)));

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    final ready = _bytes != null && _pages != null;
    return Shortcuts(
      shortcuts: const {SingleActivator(LogicalKeyboardKey.escape): DismissIntent()},
      child: Scaffold(
        backgroundColor: kBg,
        body: SafeArea(
          child: Column(
            children: [
              _head(wide, ready),
              Expanded(
                child: _error != null && !ready
                    ? _message('The PDF could not be made.', retry: true)
                    : !ready
                    ? _wait()
                    : wide
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (_info.count > 1) SizedBox(width: 148, child: _thumbs()),
                          Expanded(child: _view()),
                          if (widget.options != null) _optionsPanel(),
                        ],
                      )
                    : _view(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _head(bool wide, bool ready) {
    final num = ready ? Text('${_page + 1} / ${_info.count}', key: const ValueKey('pdf-page'), style: Ex.text(size: 14, weight: FontWeight.w600)) : const SizedBox.shrink();
    final tools = <Widget>[
      if (ready) ...[
        _Sq(icon: LucideIcons.zoomOut, tip: 'Smaller', onTap: _zoom <= _steps.first ? null : () => _step(-1)),
        SizedBox(
          width: 52,
          child: ExHint(
            message: 'Fit the width',
            child: InkWell(
              onTap: () => _zoomTo(1),
              child: Center(child: Text('${(_zoom * 100).round()}%', key: const ValueKey('pdf-zoom'), style: Ex.text(size: 13.5, weight: FontWeight.w600))),
            ),
          ),
        ),
        _Sq(icon: LucideIcons.zoomIn, tip: 'Larger', onTap: _zoom >= _steps.last ? null : () => _step(1)),
      ],
      if (!wide && widget.options != null) _Sq(icon: LucideIcons.slidersHorizontal, tip: 'Choices', onTap: _openChoices, key: const ValueKey('pdf-choices')),
      _Sq(icon: LucideIcons.download, tip: 'Save', onTap: ready ? _save : null, key: const ValueKey('pdf-save')),
      _Sq(icon: LucideIcons.printer, tip: 'Print', onTap: ready ? _printIt : null, filled: true, key: const ValueKey('pdf-print')),
    ];
    final title = Row(
      children: [
        Flexible(
          child: Text(widget.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: Ex.heading(size: 17)),
        ),
        if (_making && ready) ...[const SizedBox(width: 12), const SizedBox(width: 16, height: 16, child: ExSpinner(strokeWidth: 2))],
      ],
    );
    return Container(
      color: kBg,
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      child: wide
          ? Row(
              children: [
                const BackSquare(),
                const SizedBox(width: 14),
                Expanded(child: title),
                num,
                const SizedBox(width: 18),
                for (final t in tools) ...[t, const SizedBox(width: 8)],
              ],
            )
          : Column(
              children: [
                Row(
                  children: [
                    const BackSquare(size: 44),
                    const SizedBox(width: 12),
                    Expanded(child: title),
                    _Sq(icon: LucideIcons.download, tip: 'Save', onTap: ready ? _save : null, key: const ValueKey('pdf-save')),
                    const SizedBox(width: 8),
                    _Sq(icon: LucideIcons.printer, tip: 'Print', onTap: ready ? _printIt : null, filled: true, key: const ValueKey('pdf-print')),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (ready)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _Sq(icon: LucideIcons.chevronLeft, tip: 'Previous page', onTap: _page > 0 ? () => _go(_page - 1) : null),
                          Padding(padding: const EdgeInsets.symmetric(horizontal: 10), child: num),
                          _Sq(icon: LucideIcons.chevronRight, tip: 'Next page', onTap: _page < _info.count - 1 ? () => _go(_page + 1) : null),
                        ],
                      ),
                    Row(mainAxisSize: MainAxisSize.min, children: [...tools.where((t) => t is _Sq ? t.tip != 'Save' && t.tip != 'Print' : true)]),
                  ],
                ),
              ],
            ),
    );
  }

  Widget _optionsPanel() => Container(
    width: 320,
    margin: const EdgeInsets.fromLTRB(0, 0, 12, 12),
    decoration: BoxDecoration(color: Ex.white, borderRadius: BorderRadius.circular(Rad.card), border: Border.all(color: kCardBorder)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(padding: const EdgeInsets.fromLTRB(18, 16, 18, 4), child: Text('Choices', style: Ex.heading(size: 16))),
        Expanded(
          child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(18, 8, 18, 18), child: _scoped(Builder(builder: widget.options!))),
        ),
      ],
    ),
  );

  Widget _wait() => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(width: 28, height: 28, child: ExSpinner(strokeWidth: 2.5, semanticsLabel: 'Making the pages')),
        const SizedBox(height: 12),
        Text('Making the pages', style: Ex.text(size: 14, color: kMuted)),
      ],
    ),
  );

  Widget _message(String text, {bool retry = false}) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(text, key: const ValueKey('pdf-message'), textAlign: TextAlign.center, style: Ex.text(size: 15, color: kMuted)),
          if (retry) ...[
            const SizedBox(height: 14),
            SizedBox(
              height: 44,
              child: OutlinedButton(onPressed: _make, child: const Text('Try again')),
            ),
          ],
        ],
      ),
    ),
  );

  Widget _view() => ListenableBuilder(
    listenable: _pages!,
    builder: (_, _) => _pages!.unavailable ? _message('The pages cannot be shown on this device. You can still save or print the file.') : _viewPages(),
  );

  Widget _viewPages() => LayoutBuilder(
    builder: (context, c) {
      _viewW = c.maxWidth;
      _viewH = c.maxHeight;
      final pages = _pages!;
      final w = _pageW;
      final total = _offsetOf(_info.count) + _gap;
      final list = ListView.builder(
        controller: _scroll,
        itemCount: _info.count,
        padding: const EdgeInsets.symmetric(vertical: _gap),
        scrollCacheExtent: ScrollCacheExtent.viewport(0.5),
        itemBuilder: (_, i) => Padding(
          padding: const EdgeInsets.only(bottom: _gap),
          child: Center(
            child: SizedBox(
              width: w,
              height: _heightOf(i),
              child: _PageTile(key: ValueKey('page-${pages.hashCode}-$i-${_info.count}'), pages: pages, index: i, width: w, ratio: _info.sizes[i].$1 / _info.sizes[i].$2, widthPt: _info.sizes[i].$1),
            ),
          ),
        ),
      );
      final fits = w + 32 <= c.maxWidth;
      assert(total >= 0);
      return Stack(
        children: [
          Positioned.fill(
            child: Opacity(
              opacity: _making ? 0.55 : 1,
              child: fits
                  ? list
                  : Scrollbar(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: SizedBox(width: w + 32, height: c.maxHeight, child: list),
                      ),
                    ),
            ),
          ),
          if (_error != null) Positioned(left: 0, right: 0, bottom: 12, child: Center(child: _Banner('The new pages could not be made. These are the last ones.', onRetry: _make))),
        ],
      );
    },
  );

  Widget _thumbs() => Container(
    color: Ex.paper2,
    child: ListView.builder(
      controller: _thumbScroll,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
      itemCount: _info.count,
      itemBuilder: (_, i) {
        final s = _info.sizes[i];
        final on = i == _page;
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Semantics(
            button: true,
            label: 'Page ${i + 1}',
            child: InkWell(
              key: ValueKey('thumb-$i'),
              onTap: () => _go(i),
              child: Column(
                children: [
                  Container(
                    decoration: BoxDecoration(border: Border.all(color: on ? Ex.teal : kCardBorder, width: on ? 2 : 1)),
                    child: AspectRatio(
                      aspectRatio: s.$1 / s.$2,
                      child: _PageTile(key: ValueKey('thumb-${_pages.hashCode}-$i'), pages: _pages!, index: i, width: 120, ratio: s.$1 / s.$2, widthPt: s.$1, thumb: true),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text('${i + 1}', style: Ex.text(size: 12, weight: on ? FontWeight.w700 : FontWeight.w500, color: on ? Ex.ink : kMuted)),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}

/// One page: a white sheet that shows the picture when it is drawn. Asks for it when it comes into view and lets go when it leaves.
class _PageTile extends StatefulWidget {
  const _PageTile({super.key, required this.pages, required this.index, required this.width, required this.ratio, required this.widthPt, this.thumb = false});
  final _Pages pages;
  final int index;
  final double width, ratio, widthPt;
  final bool thumb;
  @override
  State<_PageTile> createState() => _PageTileState();
}

class _PageTileState extends State<_PageTile> {
  ui.Image? _img;

  void _changed() {
    if (!mounted) return;
    final n = widget.pages.picture(widget.index, widget.thumb);
    if (n == null) return;
    final old = _img;
    setState(() => _img = n);
    old?.dispose();
  }

  void _ask() {
    final dpr = MediaQuery.maybeDevicePixelRatioOf(context) ?? 1;
    // enough dots for the screen, not more: a page is never drawn wider than 2400 dots
    final px = math.min(2400.0, widget.width * dpr);
    final raw = px / widget.widthPt * 72;
    final dpi = (raw / 12).ceil() * 12.0;
    widget.pages.want(widget.index, widget.thumb, math.max(12, dpi));
  }

  @override
  void initState() {
    super.initState();
    widget.pages.addListener(_changed);
    _img = widget.pages.picture(widget.index, widget.thumb);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _ask();
  }

  @override
  void didUpdateWidget(_PageTile old) {
    super.didUpdateWidget(old);
    if (old.width != widget.width) _ask();
  }

  @override
  void dispose() {
    widget.pages.removeListener(_changed);
    widget.pages.unwant(widget.index, widget.thumb);
    _img?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Page ${widget.index + 1}',
    image: true,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: Ex.white,
        border: widget.thumb ? null : Border.all(color: kCardBorder),
        boxShadow: widget.thumb ? null : const [BoxShadow(color: Color(0x14141A4A), blurRadius: 10, offset: Offset(0, 2))],
      ),
      child: _img == null ? const SizedBox.expand() : RawImage(image: _img, fit: BoxFit.fill, filterQuality: FilterQuality.medium),
    ),
  );
}

/// A square icon button of the page's bar (44 wide, as every touch target).
class _Sq extends StatelessWidget {
  const _Sq({super.key, required this.icon, required this.tip, required this.onTap, this.filled = false});
  final IconData icon;
  final String tip;
  final VoidCallback? onTap;
  final bool filled;
  @override
  Widget build(BuildContext context) {
    final on = onTap != null;
    final fg = filled ? Ex.white : (on ? Ex.ink : kMuted.withValues(alpha: 0.45));
    return Semantics(
      button: true,
      enabled: on,
      label: tip,
      child: SizedBox(
        width: 44,
        height: 44,
        child: Material(
          color: filled ? (on ? Ex.ink : Ex.ink.withValues(alpha: 0.4)) : Ex.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13), side: const BorderSide(color: kCardBorder)),
          child: InkWell(
            borderRadius: BorderRadius.circular(13),
            onTap: onTap,
            child: ExHint(
              message: tip,
              excludeFromSemantics: true,
              child: Icon(icon, size: 20, color: fg),
            ),
          ),
        ),
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner(this.text, {required this.onRetry});
  final String text;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(16, 6, 6, 6),
    decoration: BoxDecoration(color: Ex.redSoft, borderRadius: BorderRadius.circular(12)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(child: Text(text, style: Ex.text(size: 13.5, color: Ex.redInk))),
        TextButton(onPressed: onRetry, child: const Text('Try again')),
      ],
    ),
  );
}
