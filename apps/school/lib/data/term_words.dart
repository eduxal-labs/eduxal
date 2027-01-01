// How a term is named on screen: by its number in roman numerals, with the word Term before it (Term I, Term II, Term III). A term has a number and no
// name of its own; the year it belongs to says which one it is.

const _romans = [(10, 'X'), (9, 'IX'), (5, 'V'), (4, 'IV'), (1, 'I')];

/// 1 to I, 4 to IV, 6 to VI. Numbers below 1 give the number itself.
String roman(int n) {
  if (n < 1) return '$n';
  var rest = n;
  final out = StringBuffer();
  for (final (v, s) in _romans) {
    while (rest >= v) {
      out.write(s);
      rest -= v;
    }
  }
  return out.toString();
}

/// Term I, Term II, Term III.
String termWord(int number) => 'Term ${roman(number)}';

/// Term II 2027, or Term II 2026-2027: the term with the year it belongs to. Without a year name, just the term.
String termTitle(int number, String yearName) => yearName.trim().isEmpty ? termWord(number) : '${termWord(number)} $yearName';
