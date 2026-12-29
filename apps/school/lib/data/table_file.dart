// Reads a list out of a file a school already has: CSV (also TSV and text), JSON, Excel (.xlsx) and Word (.docx, its largest
// table). Everything becomes rows of text; the first row that looks like headings names the columns. What the columns mean is
// decided on the page (student_import.dart). Pure Dart: nothing leaves the device.

import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:xml/xml.dart';

/// Why a file could not be read, said to the person.
class TableFileError implements Exception {
  TableFileError(this.message);
  final String message;
  @override
  String toString() => message;
}

/// The extensions the picker offers.
const tableFileTypes = ['csv', 'tsv', 'txt', 'json', 'xlsx', 'docx'];
const _maxBytes = 10 * 1024 * 1024;
const _maxInside = 80 * 1024 * 1024;

class TableFile {
  TableFile._(this._rows, this._lines);

  /// From the headings on: titles above them are left out. Every row has [width] cells.
  final List<List<String>> _rows;

  /// The line of the file each row was on, counted from 1.
  final List<int> _lines;

  /// Whether the first row holds the names of the columns (the person can say it does not).
  bool headed = true;

  int get width => _rows.first.length;
  List<String> get columns => [
    for (var i = 0; i < width; i++) headed && _rows.first[i].isNotEmpty ? _rows.first[i] : 'Column ${i + 1}',
  ];
  List<List<String>> get rows => headed ? _rows.sublist(1) : _rows;
  int lineOf(int row) => _lines[headed ? row + 1 : row];

  /// The first value under a column, to recognise it by.
  String sample(int column) => rows.map((r) => r[column]).firstWhere((v) => v.isNotEmpty, orElse: () => '');

  static TableFile read(Uint8List bytes, String name) {
    if (bytes.isEmpty) throw TableFileError('This file is empty.');
    if (bytes.length > _maxBytes) throw TableFileError('This file is larger than 10 MB. Keep only the list of students in it.');
    final ext = name.contains('.') ? name.split('.').last.toLowerCase() : '';
    if (_starts(bytes, const [0xD0, 0xCF, 0x11, 0xE0])) {
      throw TableFileError('This is an old Excel or Word file, or one with a password. Open it, choose Save As, and save it as .xlsx, .docx or .csv.');
    }
    if (_starts(bytes, utf8.encode('%PDF'))) throw TableFileError('A PDF cannot be read here. Use a CSV, Excel, Word or JSON file.');
    final List<List<String>> raw;
    try {
      if (_starts(bytes, const [0x50, 0x4B])) {
        raw = _zipped(bytes);
      } else {
        final text = _text(bytes);
        final start = text.trimLeft();
        raw = ext == 'json' || ((start.startsWith('[') || start.startsWith('{')) && ext != 'csv') ? _json(start) : _separated(text);
      }
    } on TableFileError {
      rethrow;
    } catch (_) {
      throw TableFileError('This file could not be read. It may be damaged. Save it again as .xlsx, .docx or .csv.');
    }
    return _shape(raw);
  }

  static TableFile _shape(List<List<String>> raw) {
    final rows = <List<String>>[], lines = <int>[];
    for (final (i, r) in raw.indexed) {
      final cells = [for (final c in r) c.replaceAll(RegExp(r'[\s ​﻿]+'), ' ').trim()];
      if (cells.every((c) => c.isEmpty)) continue;
      rows.add(cells);
      lines.add(i + 1);
    }
    if (rows.isEmpty) throw TableFileError('No list was found in this file.');
    int filled(List<String> r) => r.where((c) => c.isNotEmpty).length;
    // A title such as "GRADE 7 CLASS LIST" has fewer cells than the headings under it.
    final top = rows.take(20).map(filled).reduce((a, b) => a > b ? a : b);
    var at = rows.indexWhere((r) => filled(r) >= (top * 0.6).ceil());
    if (at < 0) at = 0;
    final kept = rows.sublist(at);
    final width = kept.map((r) => r.lastIndexWhere((c) => c.isNotEmpty) + 1).reduce((a, b) => a > b ? a : b);
    return TableFile._([
      for (final r in kept) [for (var i = 0; i < width; i++) i < r.length ? r[i] : ''],
    ], lines.sublist(at));
  }
}

bool _starts(List<int> b, List<int> m) {
  if (b.length < m.length) return false;
  for (var i = 0; i < m.length; i++) {
    if (b[i] != m[i]) return false;
  }
  return true;
}

String _text(Uint8List b) {
  if (_starts(b, const [0xFF, 0xFE]) || _starts(b, const [0xFE, 0xFF])) {
    final little = b[0] == 0xFF;
    return String.fromCharCodes([for (var i = 2; i + 1 < b.length; i += 2) little ? b[i] | b[i + 1] << 8 : b[i] << 8 | b[i + 1]]);
  }
  final from = _starts(b, const [0xEF, 0xBB, 0xBF]) ? b.sublist(3) : b;
  if (from.contains(0)) throw TableFileError('This kind of file cannot be read here. Use a CSV, Excel, Word or JSON file.');
  try {
    return utf8.decode(from);
  } on FormatException {
    return latin1.decode(from);
  }
}

// ---- CSV ----

List<List<String>> _separated(String text) {
  var t = text;
  String? sep;
  final told = RegExp(r'^sep=(.)\r?\n').firstMatch(t);
  if (told != null) {
    sep = told[1];
    t = t.substring(told.end);
  }
  if (sep == null) {
    var best = 0;
    for (final s in [',', ';', '\t', '|']) {
      final n = _split(t, s, 20).fold(0, (n, r) => n + r.length - 1);
      if (n > best) (best, sep) = (n, s);
    }
  }
  return _split(t, sep ?? ',');
}

List<List<String>> _split(String t, String sep, [int? most]) {
  final rows = <List<String>>[];
  var row = <String>[], cell = StringBuffer(), quoted = false;
  void endCell() {
    row.add('$cell');
    cell = StringBuffer();
  }

  void endRow() {
    endCell();
    rows.add(row);
    row = [];
  }

  for (var i = 0; i < t.length; i++) {
    final c = t[i];
    if (quoted) {
      if (c != '"') {
        cell.write(c);
      } else if (i + 1 < t.length && t[i + 1] == '"') {
        cell.write('"');
        i++;
      } else {
        quoted = false;
      }
    } else if (c == '"' && '$cell'.trim().isEmpty) {
      cell = StringBuffer();
      quoted = true;
    } else if (c == sep) {
      endCell();
    } else if (c == '\n' || c == '\r') {
      if (c == '\r' && i + 1 < t.length && t[i + 1] == '\n') i++;
      endRow();
      if (most != null && rows.length >= most) return rows;
    } else {
      cell.write(c);
    }
  }
  if (cell.isNotEmpty || row.isNotEmpty) endRow();
  return rows;
}

// ---- JSON ----

List<List<String>> _json(String text) {
  final Object? j;
  try {
    j = jsonDecode(text);
  } on FormatException {
    throw TableFileError('This JSON file is not complete or not written correctly.');
  }
  final list = _listIn(j, 0);
  if (list == null || list.isEmpty) throw TableFileError('No list of students was found in this JSON file.');
  if (list.every((e) => e is List)) {
    return [
      for (final e in list) [for (final v in e as List) _plain(v)],
    ];
  }
  if (list.every((e) => e is! Map)) {
    return [
      const ['Name'],
      for (final v in list) [_plain(v)],
    ];
  }
  final flat = [
    for (final e in list)
      if (e is Map) _flat(e),
  ];
  final keys = <String>{for (final m in flat) ...m.keys}.toList();
  return [
    keys,
    for (final m in flat) [for (final k in keys) m[k] ?? ''],
  ];
}

/// The list itself, or the first list of records inside: {"students": [...]}.
List<Object?>? _listIn(Object? j, int depth) {
  if (j is List) return j;
  if (j is! Map || depth > 3) return null;
  for (final v in j.values) {
    if (v is List && v.any((e) => e is Map || e is List)) return v;
  }
  for (final v in j.values) {
    final found = v is Map ? _listIn(v, depth + 1) : null;
    if (found != null) return found;
  }
  return j.isNotEmpty && j.values.every((v) => v is Map) ? j.values.toList() : null;
}

/// {"guardian": {"phone": …}} becomes "guardian phone"; of a list of records the first is taken.
Map<String, String> _flat(Map m, [String under = '', int depth = 0]) {
  final out = <String, String>{};
  m.forEach((k, v) {
    final key = under.isEmpty ? '$k' : '$under $k';
    final inner = v is List && v.isNotEmpty && v.first is Map ? v.first : v;
    if (inner is Map && depth < 3) {
      out.addAll(_flat(inner, key, depth + 1));
    } else {
      out[key] = _plain(v);
    }
  });
  return out;
}

String _plain(Object? v) => switch (v) {
  null => '',
  final double d when d == d.truncateToDouble() && d.abs() < 1e15 => '${d.toInt()}',
  final List l => l.map(_plain).join(', '),
  _ => '$v',
};

// ---- Excel and Word ----

List<List<String>> _zipped(Uint8List bytes) {
  final zip = ZipDecoder().decodeBytes(bytes);
  if (zip.files.fold<int>(0, (n, f) => n + f.size) > _maxInside) {
    throw TableFileError('This file is too large to read here. Keep only the list of students in it.');
  }
  XmlDocument? open(String path) {
    final f = zip.findFile(path);
    return f == null ? null : XmlDocument.parse(utf8.decode(f.content as List<int>));
  }

  if (open('word/document.xml') case final doc?) return _word(doc);
  if (zip.findFile('xl/workbook.xml') != null) return _excel(open);
  throw TableFileError('This kind of file cannot be read here. Use a CSV, Excel (.xlsx), Word (.docx) or JSON file.');
}

Iterable<XmlElement> _all(XmlNode? n, String name) => n == null ? const [] : n.descendants.whereType<XmlElement>().where((e) => e.name.local == name);
Iterable<XmlElement> _kids(XmlNode n, String name) => n.children.whereType<XmlElement>().where((e) => e.name.local == name);
String? _attr(XmlElement e, String name) => e.attributes.where((a) => a.name.local == name).firstOrNull?.value;

List<List<String>> _excel(XmlDocument? Function(String) open) {
  final book = open('xl/workbook.xml')!;
  final targets = <String, String>{for (final r in _all(open('xl/_rels/workbook.xml.rels'), 'Relationship')) _attr(r, 'Id') ?? '': _attr(r, 'Target') ?? ''};
  final from1904 = _all(book, 'workbookPr').any((p) => const {'1', 'true'}.contains(_attr(p, 'date1904')));
  String words(XmlElement e) =>
      _all(e, 't').where((t) => !t.ancestors.whereType<XmlElement>().any((a) => a.name.local == 'rPh')).map((t) => t.innerText).join();
  final shared = [for (final si in _all(open('xl/sharedStrings.xml'), 'si')) words(si)];
  final dates = _dateStyles(open('xl/styles.xml'));

  int filled(List<List<String>> r) => r.where((x) => x.any((c) => c.trim().isNotEmpty)).length;
  List<List<String>> best = const [];
  for (final sheet in _all(book, 'sheet')) {
    final state = _attr(sheet, 'state');
    if (state == 'hidden' || state == 'veryHidden') continue;
    final target = targets[_attr(sheet, 'id')];
    if (target == null) continue;
    final doc = open(target.startsWith('/') ? target.substring(1) : 'xl/$target');
    if (doc == null) continue;
    final rows = <List<String>>[];
    for (final row in _all(doc, 'row')) {
      final at = int.tryParse(_attr(row, 'r') ?? '') ?? rows.length + 1;
      while (rows.length < at - 1 && rows.length < 20000) {
        rows.add([]);
      }
      final cells = <String>[];
      for (final c in _kids(row, 'c')) {
        final col = _column(_attr(c, 'r')) ?? cells.length;
        if (col > 500) break;
        while (cells.length < col) {
          cells.add('');
        }
        final v = _kids(c, 'v').firstOrNull?.innerText ?? '';
        cells.add(switch (_attr(c, 't')) {
          's' => shared.elementAtOrNull(int.tryParse(v) ?? shared.length) ?? '',
          'inlineStr' => words(c),
          'str' => v,
          'b' => v == '1' ? 'Yes' : 'No',
          'e' => '',
          'd' => v.split('T').first,
          _ => _number(v, dates.contains(int.tryParse(_attr(c, 's') ?? '0')), from1904),
        });
      }
      rows.add(cells);
    }
    // The first sheet with a list in it; a cover sheet with a line or two is passed over.
    if (filled(rows) > filled(best)) best = rows;
    if (filled(best) >= 3) break;
  }
  return best;
}

/// "C7" is column 2.
int? _column(String? ref) {
  if (ref == null) return null;
  var n = 0;
  for (final c in ref.codeUnits) {
    if (c < 65 || c > 90) break;
    n = n * 26 + c - 64;
  }
  return n == 0 ? null : n - 1;
}

/// The cell styles that show a number as a date.
Set<int> _dateStyles(XmlDocument? styles) {
  final own = <int>{};
  for (final f in _all(styles, 'numFmt')) {
    // Words in quotes, colours in brackets and escaped letters are not part of the date.
    final code = (_attr(f, 'formatCode') ?? '').replaceAll(RegExp(r'"[^"]*"|\[[^\]]*\]|\\.'), '');
    final id = int.tryParse(_attr(f, 'numFmtId') ?? '');
    if (id != null && RegExp('[dy]', caseSensitive: false).hasMatch(code)) own.add(id);
  }
  final out = <int>{};
  final xfs = _all(styles, 'cellXfs').firstOrNull;
  if (xfs == null) return out;
  for (final (i, xf) in _kids(xfs, 'xf').indexed) {
    final n = int.tryParse(_attr(xf, 'numFmtId') ?? '') ?? 0;
    if ((n >= 14 && n <= 17) || n == 22 || (n >= 27 && n <= 36) || (n >= 50 && n <= 58) || own.contains(n)) out.add(i);
  }
  return out;
}

String _number(String v, bool isDate, bool from1904) {
  final n = double.tryParse(v);
  if (n == null) return v;
  if (isDate && n >= 1 && n < 200000) return isoDay(DateTime.utc(1899, 12, 30 + n.floor() + (from1904 ? 1462 : 0)));
  // A phone number or a long id can be written as 2.54712345678E11.
  return n == n.truncateToDouble() && n.abs() < 1e15 ? '${n.toInt()}' : v;
}

/// 2014-03-12.
String isoDay(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

List<List<String>> _word(XmlDocument doc) {
  String words(XmlElement p) {
    final out = StringBuffer();
    for (final e in p.descendants.whereType<XmlElement>()) {
      switch (e.name.local) {
        case 't':
          out.write(e.innerText);
        case 'tab' when e.parentElement?.name.local == 'r':
          out.write('\t');
        case 'br':
          out.write(' ');
      }
    }
    return '$out';
  }

  List<List<String>> best = const [];
  for (final t in _all(doc, 'tbl')) {
    final rows = <List<String>>[];
    for (final tr in _kids(t, 'tr')) {
      final cells = <String>[];
      for (final tc in _kids(tr, 'tc')) {
        cells.add([for (final p in _all(tc, 'p')) words(p)].join(' ').replaceAll('\t', ' '));
        // A cell across several columns keeps the ones after it in place.
        final span = _all(tc, 'gridSpan').firstOrNull;
        final n = span == null ? 1 : int.tryParse(_attr(span, 'val') ?? '') ?? 1;
        for (var i = 1; i < n && i < 100; i++) {
          cells.add('');
        }
      }
      rows.add(cells);
    }
    if (rows.length > best.length) best = rows;
  }
  if (best.length > 1) return best;
  // No table: lines with tabs or commas between the parts, or one name a line.
  final lines = [for (final p in _all(doc, 'p')) words(p)].where((l) => l.trim().isNotEmpty).toList();
  if (lines.isEmpty) throw TableFileError('No table was found in this Word file.');
  return _separated(lines.map((l) => l.replaceAll('"', '')).join('\n'));
}
