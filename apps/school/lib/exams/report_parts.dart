// What a report card says about its type: the name of the type, and for a consolidated exam or a year average the parts of each subject's mark (each exam, its mark and its
// weight), for a supplementary exam the first mark, the second and the one that counts. Read from the marks of the exam, which a family sees once its report is published.

import '../data/db.dart';
import 'types_data.dart';

/// How one subject's mark was reached, as lines of words.
class CardPart {
  const CardPart(this.subject, this.lines);
  final String subject;
  final List<String> lines;
}

/// The type of the exam a report card is of, in words ("Consolidated exam"), or null for a written test and a term report.
String? cardTypeName(int type) => type == typeWritten ? null : typeName(type);

/// One line about the whole card for the types that are worked out: what it is made of.
String? cardIntro(Db db, {required String exam, required int type}) {
  if (type == typeWritten) return null;
  final parts = <String, int>{};
  for (final m in marksOf(db, exam).values) {
    for (final p in m.parts) {
      parts.putIfAbsent(p.source, () => p.weight);
    }
  }
  if (isBlendType(type) && parts.isNotEmpty) {
    return 'Made of ${[for (final e in parts.entries) '${examNameOf(db, e.key)} (${weightText(e.value)}%)'].join(', ')}.';
  }
  if (type == typeSupplementary) return 'A second chance. The first mark stays on record; the mark that counts is shown last.';
  return null;
}

/// The parts of each subject of a report card (only the subjects that have a mark of this exam for the student).
List<CardPart> cardParts(Db db, {required String exam, required String student, required int type, required List<(String id, String name)> subjects}) {
  if (type == typeWritten || !db.hasTable('exam_marks')) return const [];
  final marks = marksOf(db, exam);
  final out = <CardPart>[];
  for (final (id, name) in subjects) {
    final m = marks['$student|$id'];
    if (m == null) continue;
    if (type == typeSupplementary) {
      out.add(CardPart(name, [
        'First mark: ${markText(m.first)}',
        if (m.second != null) 'Second mark: ${markText(m.second)}',
        'Counts: ${markText(m.mark)}',
      ]));
      continue;
    }
    if (m.parts.isEmpty) continue;
    out.add(CardPart(name, [
      for (final p in m.parts) '${examNameOf(db, p.source)}${p.via == null ? '' : ' (after its second chance)'}: ${p.mark == null ? 'no mark' : markText(p.mark)} × ${weightText(p.weight)}%',
      if (m.scaled) 'A mark was missing, so the others were scaled up.',
    ]));
  }
  return out;
}
