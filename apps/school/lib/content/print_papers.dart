// "Create and print": chooses every student's questions (compose.dart), builds their papers and
// the marking scheme as PDFs (paper_pdf.dart) and asks where to save them, ready to print.

import 'dart:io';
import 'dart:typed_data';

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:file_picker/file_picker.dart';

import '../data/ids.dart';
import '../ui/kit.dart' show done;
import '../ui/scope.dart';
import 'compose.dart';
import 'paper_pdf.dart';
import 'own_questions.dart';
import 'unreviewed.dart';
import 'store.dart';

Future<void> printPapers(
  SchoolCtx s, {
  required String item,
  required String title,
  required String subject,
  required String subjectName,
  required String stream,
  required String streamName,
  required List<String> topics,
  String? lesson,
  required int count,
  bool gaps = true,
  String? due,
}) async {
  final store = contentStoreOf(s.id);
  try {
    final students = [
      for (final r in s.db.select(
        'SELECT st.id, st.name, st.number FROM placements p JOIN students st ON st.id = p.student WHERE p.stream = ? AND p."left" IS NULL ORDER BY st.name',
        [bytesOf(stream)],
      ))
        Pick(hexOf(r['id']), (r['name'] as String?) ?? '', '${r['number'] ?? ''}', streamName),
    ];
    if (students.isEmpty) {
      toast('There are no students in $streamName yet.', bad: true);
      return;
    }
    toast('Making ${students.length} papers…');
    final papers = await composePapers(db: s.db, store: store, item: item, subject: subject, topics: topics, lesson: lesson, students: students, count: count, gaps: gaps);
    // a paper that holds an unreviewed question tells the school which versions (a Test school only)
    await pinUnreviewed(s, papers);
    // and a school question that goes on a paper can no longer be deleted
    useOwn(s, [for (final p in papers) for (final q in p.questions) if (q.school) (id: q.id, version: q.version)]);
    if (papers.every((p) => p.questions.isEmpty)) {
      toast('No published questions for this yet. The papers can be printed once the curriculum has some.', bad: true);
      return;
    }
    final info = PaperInfo(school: s.name, title: title, subject: subjectName, item: item, due: due);
    final pdf = await buildPapers(info, papers, store);
    final name = '$title $streamName'.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-');
    if (!await _save('Save the papers for $streamName', '$name.pdf', pdf)) return;
    final scheme = await buildScheme(info, papers, store);
    await _save('Save the marking scheme', '$name-marking-scheme.pdf', scheme);
    done('Papers saved. Print them on A4 at 100% (actual size) so the answer spaces and QR codes come out right.');
  } catch (e) {
    toast('Could not make the papers: $e', bad: true);
  }
}

Future<bool> _save(String title, String file, Uint8List bytes) async {
  final path = await FilePicker.platform.saveFile(dialogTitle: title, fileName: file, type: FileType.custom, allowedExtensions: const ['pdf'], bytes: bytes);
  if (path == null) return false;
  final f = File(path);
  if (!await f.exists() || await f.length() == 0) await f.writeAsBytes(bytes);
  return true;
}
