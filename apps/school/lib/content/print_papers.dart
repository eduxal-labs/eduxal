// "Create and print": chooses every student's questions (compose.dart, pinned by pins.dart), builds their papers and
// the marking scheme as PDFs (paper_pdf.dart) and asks where to save them, ready to print. [space] false makes the
// compact kind: only the questions, close together, for an exercise book.

import 'dart:io';
import 'dart:typed_data';

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:file_picker/file_picker.dart';

import '../screens/classes_data.dart' show longDay;
import '../ui/kit.dart' show done;
import '../ui/scope.dart';
import 'compose.dart';
import 'paper_pdf.dart';
import 'pins.dart';
import 'store.dart';
import 'unreviewed.dart';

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
  required int marks,
  int? minutes,
  bool gaps = true,
  String? due,
  bool unreviewed = false,
  bool space = true,
}) => printWork(
  s,
  WorkSpec(item: item, title: title, homework: false, subject: subject, subjectName: subjectName, stream: stream, streamName: streamName, topics: topics, lesson: lesson, marks: marks, minutes: minutes),
  gaps: gaps,
  due: due,
  unreviewed: unreviewed,
  space: space,
);

/// Papers of a piece of work as a PDF to save: for [only] these students or the whole class. The marking scheme comes with the whole class's.
Future<void> printWork(SchoolCtx s, WorkSpec w, {Set<String>? only, bool gaps = true, String? due, bool unreviewed = false, bool space = true}) async {
  final store = contentStoreFor(s.id);
  try {
    if (classPicks(s.db, w.stream, w.streamName, item: w.item).isEmpty) {
      toast('There are no students in ${w.streamName} yet.', bad: true);
      return;
    }
    toast('Making the papers…');
    final papers = await papersFor(s, w, only: only, gaps: gaps, unreviewed: unreviewed, strict: false);
    if (unreviewed) await pinUnreviewed(s, papers);
    if (papers.every((p) => p.questions.isEmpty)) {
      toast('No published questions for this yet. The papers can be printed once the curriculum has some.', bad: true);
      return;
    }
    final info = PaperInfo(school: s.name, title: w.title, subject: w.subjectName, item: w.item, minutes: w.minutes, due: due ?? (w.due == null ? null : longDay(w.due!)));
    final pdf = await buildPapers(info, papers, store, space: space);
    final one = papers.length == 1 ? papers.first.name : w.streamName;
    final name = '${w.title} $one${space ? '' : ' compact'}'.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-');
    if (!await _save('Save the papers for $one', '$name.pdf', pdf)) return;
    if (only == null) {
      final scheme = await buildScheme(info, papers, store);
      await _save('Save the marking scheme', '$name-marking-scheme.pdf', scheme);
    }
    done(space ? 'Papers saved. Print them on A4 at 100% (actual size) so the answer spaces and QR codes come out right.' : 'Papers saved. They have no answer spaces: the answers go in an exercise book.');
  } on ContentMissing {
    toast(notOnDevice, bad: true);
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
