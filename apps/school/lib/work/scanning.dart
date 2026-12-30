// Scanning papers, from the work page (one scan icon at its top; none on student rows). Phones: the system document scanner at once (it finds the
// page, takes the photo, crops and straightens it), many pages in one go, any students, any order. Wide screens: choose photos or PDFs, or drop
// them on the page; straightening and cropping of photos happens at the school. Files are kept on this device first and upload by themselves
// when online (classes_scan.dart); the codes on the pages say whose they are and which page, so they sort themselves. A page scanned twice
// replaces the first, never doubles. What the school could not place is sorted out here, one page at a time.

import 'dart:async';
import 'dart:io';

import 'package:cunning_document_scanner/cunning_document_scanner.dart';
import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:file_picker/file_picker.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart' show MissingPluginException;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:protobuf/protobuf.dart' show GeneratedMessage;

import '../data/answers.dart';
import '../data/db.dart' show Rec;
import '../data/ids.dart';
import '../env.dart';
import '../proto/actions.pb.dart';
import '../screens/classes_data.dart';
import '../screens/classes_scan.dart';
import '../screens/classes_ui.dart';
import '../ui/kit.dart';
import '../ui/photo.dart' show ScanView;
import '../ui/scope.dart';

/// A phone with a document scanner in it (and not the demo, where nothing uploads).
bool get hasDocumentScanner => !kIsWeb && (Platform.isAndroid || Platform.isIOS) && !demoMode;

typedef Picked = ({String path, String name, int size, String ext});

/// The scan icon: the document scanner at once on a phone, a file chooser elsewhere. Pages of any students, in any order.
Future<void> startScan(BuildContext context, SchoolCtx s, Work w) => hasDocumentScanner ? scanWithCamera(context, s, w.id) : chooseScans(context, s, w.id);

/// Choose photos or PDFs (a sheet-fed scanner saves PDFs; the whole class may be in one).
Future<void> chooseScans(BuildContext context, SchoolCtx s, String item, {Sheet? replace}) async {
  try {
    final r = await FilePicker.platform.pickFiles(dialogTitle: 'Choose scanned pages', allowMultiple: replace == null, type: FileType.custom, allowedExtensions: scanTypes);
    if (r == null || r.files.isEmpty) return;
    await keepScans(s, item, [
      for (final f in r.files)
        if (f.path != null) (path: f.path!, name: f.name, size: f.size, ext: f.extension?.toLowerCase() ?? ''),
    ], replace: replace);
    if (context.mounted) _told(context, s, r.files.length);
  } catch (e) {
    toast('Could not open the files: $e', bad: true);
  }
}

/// The system document scanner: finds the page, takes the photo by itself when it is flat and sharp, and straightens it. Many pages in one go.
Future<void> scanWithCamera(BuildContext context, SchoolCtx s, String item, {Sheet? replace}) async {
  try {
    final r = await CunningDocumentScanner.scanDocuments(noOfPages: replace == null ? 100 : 1);
    if (r == null || r.images.isEmpty) return;
    final files = <Picked>[];
    for (final path in r.images) {
      final ext = p.extension(path).replaceFirst('.', '').toLowerCase();
      files.add((path: path, name: 'Scan ${files.length + 1}.$ext', size: await File(path).length(), ext: ext));
    }
    await keepScans(s, item, files, replace: replace);
    unawaited(CunningDocumentScanner.cleanCache().then((_) {}, onError: (_) {}));
    if (context.mounted) _told(context, s, files.length);
  } on CunningDocumentScannerException catch (e) {
    toast(e.code == 'permission_denied' ? 'Eduxal needs the camera to scan. Allow it in your phone settings, or choose photos instead.' : 'The scanner did not open: ${e.message}', bad: true);
  } on MissingPluginException {
    if (context.mounted) await chooseScans(context, s, item, replace: replace);
  } catch (e) {
    toast('The scanner did not open: $e', bad: true);
  }
}

void _told(BuildContext context, SchoolCtx s, int n) => toast(
  s.sync.online && !demoMode ? '${plural(n, 'page')} uploading. Marking starts when a paper is complete.' : '${plural(n, 'page')} kept on this device. They upload by themselves when you are online.',
);

/// Keeps scanned files on this device, to upload by themselves.
Future<void> keepScans(SchoolCtx s, String item, List<Picked> files, {Sheet? replace}) async {
  if (files.isEmpty) return;
  final base = await getApplicationSupportDirectory();
  final dir = Directory(p.join(base.path, 'eduxal', 'scans', s.id, item));
  await dir.create(recursive: true);
  final list = sheetsFor(s, item);
  if (replace != null) {
    list.removeWhere((x) => x.scan == replace.scan);
    await _delete(replace);
  }
  var added = 0;
  for (final f in files) {
    final now = DateTime.now().millisecondsSinceEpoch;
    final dest = p.join(dir.path, '${now}_${added}_${f.name}');
    await File(f.path).copy(dest);
    final problem = !scanTypes.contains(f.ext)
        ? 'Not a photo or PDF · scan again'
        : f.size < 20 * 1024
        ? 'Too small to read · scan again'
        : f.size > maxScanBytes
        ? 'Larger than 15 MB · scan it again smaller'
        : null;
    list.add(Sheet(dest, f.name, f.size, now, problem));
    added++;
  }
  saveSheets(s, item, list);
  ScanUploads.now(s.sync);
}

Future<void> _delete(Sheet x) async {
  try {
    final f = File(x.file);
    if (await f.exists()) await f.delete();
  } catch (_) {}
}

/// Takes a scan that has not uploaded out of the queue (after asking).
Future<void> removeScan(BuildContext context, SchoolCtx s, String item, Sheet x) async {
  final ok = await confirm(context, title: 'Remove this scan?', body: '${x.name} is deleted from this device and is not uploaded.', yes: 'Remove', danger: true);
  if (!ok) return;
  saveSheets(s, item, sheetsFor(s, item)..removeWhere((y) => y.scan == x.scan));
  await _delete(x);
}

/// Tries a scan that failed again.
void retryScan(SchoolCtx s, String item, Sheet x) {
  if (!demoMode && !s.sync.online) return toast('It uploads by itself when you are online.');
  changeSheet(s.sync, item, x.scan, (y) => y.copy(up: SheetUp.waiting, error: null));
  ScanUploads.now(s.sync);
}

/// What can be done with a scan on this device.
Future<void> scanOptions(BuildContext context, SchoolCtx s, Work w, Sheet x) async {
  final pick = await pickOne<String>(context, title: x.name, options: [('retake', 'Scan it again', 'Replaces this one'), ('remove', 'Remove', null)]);
  if (pick == null || !context.mounted) return;
  if (pick == 'retake') return hasDocumentScanner ? scanWithCamera(context, s, w.id, replace: x) : chooseScans(context, s, w.id, replace: x);
  if (pick == 'remove') await removeScan(context, s, w.id, x);
}

/// A page the school could not place: look at it, and say what to do. [work] is the work it was uploaded for.
Future<void> sortOut(BuildContext context, SchoolCtx s, Work w, Rec sheet, {required void Function() openScores}) async {
  final id = hexOf(sheet['id']);
  final code = sheet['problem'] as int?;
  final canPlace = sheet['cuts'] != null && const {SheetProblem.noCode, SheetProblem.otherStudent, SheetProblem.unknown}.contains(code);
  final pick = await openSheet<String>(
    context,
    title: 'Scanned page',
    builder: (c) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(SheetProblem.words(code), style: Ex.text(size: 14.5, color: kBody, height: 1.45)),
        const SizedBox(height: 12),
        if (code != SheetProblem.unreadable) ScanView(scan: id, height: 300, title: 'Scanned page'),
        const SizedBox(height: 12),
        if (canPlace) OptionTile(title: 'Say whose it is', meta: 'Its answers are then marked', on: false, onTap: () => Navigator.of(c).pop('place')),
        if (code == SheetProblem.markingFailed) OptionTile(title: 'Mark it again', on: false, onTap: () => Navigator.of(c).pop('again')),
        if (code == SheetProblem.questionMissing) OptionTile(title: 'Enter the score by hand', meta: 'Out of ${w.marks}', on: false, onTap: () => Navigator.of(c).pop('score')),
        if (!const {SheetProblem.markingFailed, SheetProblem.notYours, SheetProblem.duplicate, SheetProblem.otherWork, SheetProblem.compact, SheetProblem.oldPaper}.contains(code))
          OptionTile(
            title: 'Scan it again',
            meta: code == SheetProblem.questionMissing ? 'The new scan replaces this page' : 'Throws this one away',
            on: false,
            onTap: () => Navigator.of(c).pop('rescan'),
          ),
        OptionTile(title: 'Throw it away', on: false, onTap: () => Navigator.of(c).pop('discard')),
      ],
    ),
  );
  if (pick == null || !context.mounted) return;
  void act(String key, GeneratedMessage args, String what, Map<String, Object?>? now) =>
      s.sync.act('results', key, args, what: what, local: (l) => now == null ? l.remove('sheets', {'id': bytesOf(id)}) : patch(l, s.db, 'sheets', {'id': bytesOf(id)}, now));
  switch (pick) {
    case 'place':
      await _place(context, s, w, sheet);
    case 'again':
      act('remark', ResultsRemark(sheet: bytesOf(id)), 'Mark a scanned page of ${w.title} again', {'status': SheetIs.read, 'problem': null});
    case 'score':
      openScores();
    case 'rescan':
      // a page of a known student is replaced by the new scan itself
      if (code != SheetProblem.questionMissing) act('discard', ResultsDiscard(sheet: bytesOf(id)), 'Threw away a scanned page of ${w.title}', null);
      if (context.mounted) await startScan(context, s, w);
    case 'discard':
      act('discard', ResultsDiscard(sheet: bytesOf(id)), 'Threw away a scanned page of ${w.title}', null);
  }
}

/// Whose page it is, and which page of their paper.
Future<void> _place(BuildContext context, SchoolCtx s, Work w, Rec sheet) async {
  final kids = pupils(s.db, s.access, w.stream, allocation: w.allocation, item: w.id);
  final item = bytesOf(w.id);
  final has = {for (final r in s.db.select('SELECT DISTINCT student FROM sheets WHERE item = ? AND student IS NOT NULL', [item])) hexOf(r['student'])};
  final student = await pickOne<String>(
    context,
    title: 'Whose page is this?',
    options: [
      for (final k in kids.where((k) => !has.contains(k.id))) (k.id, k.name, 'Admission ${k.number}'),
      for (final k in kids.where((k) => has.contains(k.id))) (k.id, k.name, 'Admission ${k.number} · has pages already'),
    ],
  );
  if (student == null || !context.mounted) return;
  final have = s.db.select('SELECT page, pages FROM sheets WHERE item = ? AND student = ?', [item, bytesOf(student)]);
  final pages = {for (final r in have) r['page'] as int?};
  final of = [for (final r in have) (r['pages'] as int?) ?? 0].fold(0, (a, b) => a > b ? a : b);
  var page = sheet['page'] as int?;
  page ??= await pickOne<int>(
    context,
    title: 'Which page is it?',
    options: [for (var i = 1; i <= (of > 0 ? of : 10); i++) (i, 'Page $i', pages.contains(i) ? 'Replaces the one already scanned' : null)],
  );
  if (page == null) return;
  final name = kids.firstWhere((k) => k.id == student).name;
  final chosen = page;
  s.sync.act(
    'results',
    'place',
    ResultsPlace(sheet: sheet['id'] as List<int>, student: bytesOf(student), page: Int64(chosen)),
    what: 'Said page $chosen of ${w.title} is $name\'s',
    local: (l) => patch(l, s.db, 'sheets', {'id': sheet['id']}, {'student': bytesOf(student), 'page': chosen, 'status': SheetIs.read, 'problem': null}),
  );
}

/// Marks every paper that is complete, now. The others wait, and their rows say what is missing.
void markPapers(SchoolCtx s, Work w, {required int going, required int waiting}) {
  s.sync.act('results', 'mark', ResultsMark(item: bytesOf(w.id)), what: 'Marked the papers of ${w.title}');
  toast(
    [
      if (going > 0) '${plural(going, 'paper')} going to be marked.',
      if (waiting > 0) '${plural(waiting, 'paper')} ${waiting == 1 ? 'is' : 'are'} waiting for pages.',
      if (going == 0 && waiting == 0) 'No papers are scanned yet.',
    ].join(' '),
  );
}
