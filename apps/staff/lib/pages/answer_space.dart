// Answer spaces in words, for the question editor (they are drawn by eduxal_core's SpaceView).

import 'package:eduxal_core/eduxal_core.dart';

import 'content_doc.dart';

num _num(Object? v, num d) => v is num ? v : d;

/// A short description of a space, e.g. "4 lines", "Graph paper 12 × 10 cm".
String spaceSummary(Json s) {
  final k = s.s('kind') ?? 'lines';
  return switch (k) {
    'lines' => '${s.n('lines') ?? 4} lines',
    'answer' => [
      'Answer line',
      if ((s.s('before') ?? '').isNotEmpty || (s.s('after') ?? '').isNotEmpty) '"${s.s('before') ?? ''} ___ ${s.s('after') ?? ''}"'.replaceAll('  ', ' '),
    ].join(' '),
    'digits' => '${s.n('count') ?? 1} digit boxes',
    'grid' => '${s.n('rows') ?? 1} rows of squares',
    'graph' => 'Graph paper ${_fmt(_num(s['width'], 12))} × ${_fmt(_num(s['height'], 10))} cm',
    'box' => 'Box, ${s.n('height') ?? 6} lines high',
    'table' => 'Table, ${(s['columns'] as List?)?.length ?? 0} columns × ${s.n('rows') ?? 1} rows',
    'numberline' => 'Number line ${_fmt(_num(s['min'], 0))} to ${_fmt(_num(s['max'], 10))}',
    _ => spaceKind(k).$2,
  };
}

String _fmt(num v) => v == v.roundToDouble() ? '${v.toInt()}' : '$v';
