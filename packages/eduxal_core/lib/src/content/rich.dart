// Restricted Markdown (content format, Dec 22 2026): bold, italic, bullet and numbered lists, simple
// pipe tables, and LaTeX maths between $…$ ($$…$$ for a display line). No HTML, no headings, no
// links. Parsed once into a small tree that both the screen (rich_view.dart) and the paper PDF
// (paper_pdf.dart) lay out, so the two always agree.

/// A run of inline content.
sealed class Inline {
  const Inline();
}

class Words extends Inline {
  const Words(this.text, {this.bold = false, this.italic = false});
  final String text;
  final bool bold;
  final bool italic;
}

class Maths extends Inline {
  const Maths(this.tex, {this.display = false});
  final String tex;
  final bool display;
}

sealed class Para {
  const Para();
}

class TextPara extends Para {
  const TextPara(this.inlines);
  final List<Inline> inlines;
}

class ListPara extends Para {
  const ListPara(this.items, {this.ordered = false, this.start = 1});
  final List<List<Inline>> items;
  final bool ordered;
  final int start;
}

class TablePara extends Para {
  const TablePara(this.head, this.rows);
  final List<List<Inline>> head;
  final List<List<List<Inline>>> rows;
}

/// A display maths line on its own.
class MathPara extends Para {
  const MathPara(this.tex);
  final String tex;
}

final _bullet = RegExp(r'^\s*[-*+]\s+');
final _number = RegExp(r'^\s*(\d+)[.)]\s+');
final _rule = RegExp(r'^\s*\|?\s*:?-{2,}:?\s*(\|\s*:?-{2,}:?\s*)*\|?\s*$');

List<Para> parseRich(String src) {
  final out = <Para>[];
  final lines = src.replaceAll('\r\n', '\n').split('\n');
  var i = 0;
  while (i < lines.length) {
    final l = lines[i];
    if (l.trim().isEmpty) {
      i++;
      continue;
    }
    // display maths: $$ … $$ (one or more lines)
    if (l.trim().startsWith(r'$$')) {
      final buf = StringBuffer(l.trim().substring(2));
      var closed = buf.toString().endsWith(r'$$') && buf.length >= 2;
      i++;
      while (!closed && i < lines.length) {
        buf.write('\n${lines[i]}');
        closed = lines[i].trim().endsWith(r'$$');
        i++;
      }
      var tex = buf.toString().trim();
      if (tex.endsWith(r'$$')) tex = tex.substring(0, tex.length - 2);
      out.add(MathPara(tex.trim()));
      continue;
    }
    // table: a header row, a --- rule, then rows
    if (l.contains('|') && i + 1 < lines.length && _rule.hasMatch(lines[i + 1])) {
      final head = _cells(l);
      i += 2;
      final rows = <List<List<Inline>>>[];
      while (i < lines.length && lines[i].contains('|') && lines[i].trim().isNotEmpty) {
        rows.add(_cells(lines[i]));
        i++;
      }
      out.add(TablePara(head, rows));
      continue;
    }
    final b = _bullet.firstMatch(l), n = _number.firstMatch(l);
    if (b != null || n != null) {
      final ordered = n != null;
      final start = ordered ? int.parse(n.group(1)!) : 1;
      final items = <List<Inline>>[];
      while (i < lines.length) {
        final m = ordered ? _number.firstMatch(lines[i]) : _bullet.firstMatch(lines[i]);
        if (m == null) {
          // a continuation line belongs to the item above
          if (lines[i].trim().isNotEmpty && lines[i].startsWith(' ') && items.isNotEmpty) {
            items.last = [...items.last, const Words(' '), ...parseInline(lines[i].trim())];
            i++;
            continue;
          }
          break;
        }
        items.add(parseInline(lines[i].substring(m.end)));
        i++;
      }
      out.add(ListPara(items, ordered: ordered, start: start));
      continue;
    }
    // a paragraph runs until a blank line or another kind of block
    final buf = <String>[l.trim()];
    i++;
    while (i < lines.length &&
        lines[i].trim().isNotEmpty &&
        _bullet.firstMatch(lines[i]) == null &&
        _number.firstMatch(lines[i]) == null &&
        !lines[i].trim().startsWith(r'$$') &&
        !(lines[i].contains('|') && i + 1 < lines.length && _rule.hasMatch(lines[i + 1]))) {
      buf.add(lines[i].trim());
      i++;
    }
    out.add(TextPara(parseInline(buf.join(' '))));
  }
  return out;
}

List<List<Inline>> _cells(String row) {
  var r = row.trim();
  if (r.startsWith('|')) r = r.substring(1);
  if (r.endsWith('|') && !r.endsWith(r'\|')) r = r.substring(0, r.length - 1);
  return [for (final c in r.split(RegExp(r'(?<!\\)\|'))) parseInline(c.trim().replaceAll(r'\|', '|'))];
}

/// Inline runs: **bold**, *italic* or _italic_, $maths$, with \* \_ \$ escapes.
List<Inline> parseInline(String s) {
  final out = <Inline>[];
  final buf = StringBuffer();
  var bold = false, italic = false;
  void flush() {
    if (buf.isEmpty) return;
    out.add(Words(buf.toString(), bold: bold, italic: italic));
    buf.clear();
  }

  var i = 0;
  while (i < s.length) {
    final c = s[i];
    if (c == r'\' && i + 1 < s.length && r'*_$\|'.contains(s[i + 1])) {
      buf.write(s[i + 1]);
      i += 2;
      continue;
    }
    if (c == r'$') {
      final display = s.startsWith(r'$$', i);
      final open = display ? 2 : 1;
      var j = i + open;
      while (j < s.length) {
        if (s[j] == r'\') {
          j += 2;
          continue;
        }
        if (s.startsWith(display ? r'$$' : r'$', j)) break;
        j++;
      }
      if (j < s.length) {
        flush();
        out.add(Maths(s.substring(i + open, j).trim(), display: display));
        i = j + open;
        continue;
      }
    }
    if (c == '*' && s.startsWith('**', i)) {
      flush();
      bold = !bold;
      i += 2;
      continue;
    }
    if ((c == '*' || c == '_') && _flank(s, i)) {
      flush();
      italic = !italic;
      i++;
      continue;
    }
    buf.write(c);
    i++;
  }
  flush();
  return out;
}

// an emphasis mark only when it opens before a word or closes after one (so "2 * 3" and
// snake_case stay text)
bool _flank(String s, int i) {
  final before = i == 0 ? ' ' : s[i - 1];
  final after = i + 1 >= s.length ? ' ' : s[i + 1];
  final word = RegExp(r'[A-Za-z0-9]');
  if (s[i] == '_' && word.hasMatch(before) && word.hasMatch(after)) return false;
  if (before.trim().isEmpty || !word.hasMatch(before) && before != ')' && before != r'$') return after.trim().isNotEmpty; // opening
  return !word.hasMatch(after); // closing
}

/// The plain words, for search and short titles.
String plainOf(List<Inline> xs) => xs
    .map(
      (x) => switch (x) {
        Words w => w.text,
        Maths m => m.tex,
      },
    )
    .join();
