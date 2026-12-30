// "Create and print": chooses every student's questions (compose.dart, pinned by pins.dart), builds their papers and
// the marking scheme as PDFs (paper_pdf.dart) and asks where to save them, ready to print. [space] false makes the
// compact kind: only the questions, close together, for an exercise book.

import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show visibleForTesting;

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:file_picker/file_picker.dart';

import '../data/ids.dart';
import '../proto/actions.pb.dart';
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
///
/// Only ever called when someone asked for it: nothing is made, saved or printed by itself. [papers] false and [scheme] true makes just the
/// marking scheme (answers and rubric points, for the teacher); [scheme] defaults to on for the whole class.
Future<void> printWork(SchoolCtx s, WorkSpec w, {Set<String>? only, bool gaps = true, String? due, bool unreviewed = false, bool space = true, bool papers = true, bool? scheme}) async {
  final withScheme = scheme ?? only == null;
  final store = contentStoreFor(s.id);
  try {
    if (classPicks(s.db, w.stream, w.streamName).isEmpty) {
      toast('There are no students in ${w.streamName} yet.', bad: true);
      return;
    }
    toast('Making the papers…');
    final made = await papersFor(s, w, only: only, gaps: gaps, unreviewed: unreviewed, strict: false);
    if (unreviewed) await pinUnreviewed(s, made);
    if (made.every((p) => p.questions.isEmpty)) {
      toast('No published questions for this yet. The papers can be printed once the curriculum has some.', bad: true);
      return;
    }
    final info = PaperInfo(school: s.name, title: w.title, subject: w.subjectName, item: w.item, minutes: w.minutes, due: due ?? (w.due == null ? null : longDay(w.due!)));
    final one = made.length == 1 ? made.first.name : w.streamName;
    final name = '${w.title} $one${space ? '' : ' compact'}'.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-');
    if (papers) {
      final counts = <String, int>{};
      final pdf = await buildPapers(info, made, store, space: space, pagesOut: counts);
      // The school keeps how many pages each printed paper has, so a missing page is known before the first scan.
      if (space) tellPages(s, w, counts);
      if (!await saveFile('Save the papers for $one', '$name.pdf', pdf)) return;
    }
    if (withScheme) {
      final sheet = await buildScheme(info, made, store);
      if (!await saveFile('Save the marking scheme', '$name-marking-scheme.pdf', sheet)) return;
    }
    if (!papers) return done('Marking scheme saved.');
    done(space ? 'Papers saved. Print them on A4 at 100% (actual size) so the answer spaces and QR codes come out right.' : 'Papers saved. They have no answer spaces: the answers go in an exercise book.');
  } on ContentMissing {
    toast(notOnDevice, bad: true);
  } catch (e) {
    toast('Could not make the papers: $e', bad: true);
  }
}

/// Tells the school how many pages the papers just made have (when this person may, and the questions are accepted).
void tellPages(SchoolCtx s, WorkSpec w, Map<String, int> counts) {
  if (counts.isEmpty || !s.access.anywhere('results', 'pages')) return;
  final item = bytesOf(w.item);
  if (w.shared) {
    final list = w.list;
    if (list == null) return;
    final pages = counts.values.reduce(math.max);
    s.sync.act('results', 'list', ResultsList(item: item, list: list, pages: Int64(pages)), what: 'Kept the page count of ${w.title}', local: (l) => l.put(w.homework ? 'homeworks' : 'assessments', {'id': item, 'pages': pages}));
    return;
  }
  final have = {for (final r in s.db.select('SELECT student FROM picks WHERE item = ?', [item])) hexOf(r['student'])};
  final rows = [for (final e in counts.entries) if (have.contains(e.key)) e];
  if (rows.isEmpty) return;
  s.sync.act(
    'results',
    'pages',
    ResultsPages(item: item, pages: [for (final e in rows) ResultsPages_PagesItem(student: bytesOf(e.key), pages: Int64(e.value))]),
    what: 'Kept the page counts of ${w.title}',
    local: (l) {
      for (final e in rows) {
        l.put('picks', {'student': bytesOf(e.key), 'item': item, 'pages': e.value});
      }
    },
  );
}

/// Where a finished PDF goes: asks where to save it. Tests put their own here, to see that nothing is saved unless someone asked.
@visibleForTesting
Future<bool> Function(String title, String file, Uint8List bytes) saveFile = _save;

Future<bool> _save(String title, String file, Uint8List bytes) async {
  final path = await FilePicker.platform.saveFile(dialogTitle: title, fileName: file, type: FileType.custom, allowedExtensions: const ['pdf'], bytes: bytes);
  if (path == null) return false;
  final f = File(path);
  if (!await f.exists() || await f.length() == 0) await f.writeAsBytes(bytes);
  return true;
}
