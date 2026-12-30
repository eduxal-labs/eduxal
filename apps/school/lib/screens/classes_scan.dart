// Scanning papers for an assessment or homework. Phone: the system document scanner (auto
// capture, edge finding, straightening) and picking photos or a PDF. Desktop: choosing files (photos,
// PDFs from a sheet-fed scanner). Pages can be of any students, in any order: the codes printed on them
// say whose they are. Files are kept on this device first (under the app's folder, listed in the user
// file), then upload by themselves when online: PUT /schools/{id}/files/scans/{scan}?item={item} with a
// 12-byte id made here. The school reads and marks them; its rows in `sheets` then say how each page
// went, and the ones that need a person (unreadable, whose is it) are listed first.

import 'dart:async';
import 'dart:io';

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:file_picker/file_picker.dart';
import 'package:cunning_document_scanner/cunning_document_scanner.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart' show MissingPluginException;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:path/path.dart' as p;
import 'package:protobuf/protobuf.dart' show GeneratedMessage;
import 'package:path_provider/path_provider.dart';
import 'package:eduxal_school/ui/icons.dart';

import '../api.dart';
import '../content/compose.dart' show Pinned;
import '../content/paper_state.dart';
import '../content/pins.dart';
import '../content/print_papers.dart';
import '../data/answers.dart';
import '../data/db.dart' show Rec, Watch;
import '../data/ids.dart';
import '../env.dart';
import '../proto/actions.pb.dart';
import '../sync/school.dart';
import '../testing/answer_tools.dart';
import '../ui/kit.dart';
import '../ui/photo.dart' show ScanView;
import '../ui/scope.dart';
import 'classes.dart' show openReview, openScores;
import 'classes_data.dart';
import 'classes_papers.dart';
import 'classes_ui.dart';

/// Where a sheet is on its way to the school.
enum SheetUp {
  /// Kept here; uploads when online.
  waiting,
  uploading,

  /// The last try failed; [Sheet.error] says why. Retried unless [Sheet.final_].
  failed,
}

/// One scanned file kept on this device until the school has it.
class Sheet {
  Sheet(this.file, this.name, this.bytes, this.added, this.problem, {String? scan, this.up = SheetUp.waiting, this.error, this.final_ = false, this.tries = 0})
    : scan = scan ?? hexOf(newId());
  final String file;
  final String name;
  final int bytes;
  final int added;

  /// Why it cannot be read (retake it), or null.
  final String? problem;

  /// The 12-byte id (hex) the file is uploaded under, made on this device.
  final String scan;

  final SheetUp up;
  final String? error;

  /// The school refused the file itself (type, size, permission): retrying will not help.
  final bool final_;
  final int tries;

  bool get ready => problem == null;

  Sheet copy({SheetUp? up, Object? error = _same, bool? final_, int? tries}) => Sheet(
    file,
    name,
    bytes,
    added,
    problem,
    scan: scan,
    up: up ?? this.up,
    error: error == _same ? this.error : error as String?,
    final_: final_ ?? this.final_,
    tries: tries ?? this.tries,
  );

  factory Sheet.fromJson(Map j) => Sheet(
    j['file'] as String,
    j['name'] as String,
    j['bytes'] as int,
    j['added'] as int,
    j['problem'] as String?,
    scan: j['scan'] as String?,
    up: SheetUp.values.asNameMap()[j['up']] ?? SheetUp.waiting,
    error: j['error'] as String?,
    final_: j['final'] == true,
    tries: (j['tries'] as int?) ?? 0,
  );
  Map<String, Object?> toJson() => {
    'file': file,
    'name': name,
    'bytes': bytes,
    'added': added,
    'problem': problem,
    'scan': scan,
    'up': up.name,
    'error': error,
    'final': final_,
    'tries': tries,
  };
}

const _same = Object();

String _key(String school) => 'scans:$school';

/// Sheets on this device for one piece of work.
List<Sheet> sheetsFor(SchoolCtx s, String item) => _sheets(s.sync, item);

List<Sheet> _sheets(SchoolSync sync, String item) {
  final all = sync.store.getJson(_key(sync.id)) ?? const {};
  return [for (final j in (all[item] as List?) ?? const []) Sheet.fromJson(j as Map)];
}

void _saveSheets(SchoolCtx s, String item, List<Sheet> list) => _save(s.sync, item, list);

void _save(SchoolSync sync, String item, List<Sheet> list) {
  final all = {...?sync.store.getJson(_key(sync.id))};
  if (list.isEmpty) {
    all.remove(item);
  } else {
    all[item] = [for (final x in list) x.toJson()];
  }
  sync.store.putJson(_key(sync.id), all);
}

/// Changes one sheet (by its scan id), reading the list fresh so edits made meanwhile stay.
void _change(SchoolSync sync, String item, String scan, Sheet Function(Sheet) f) {
  final list = _sheets(sync, item);
  final i = list.indexWhere((x) => x.scan == scan);
  if (i < 0) return;
  list[i] = f(list[i]);
  _save(sync, item, list);
}

String _mime(String name) => switch (p.extension(name).toLowerCase()) {
  '.png' => 'image/png',
  '.webp' => 'image/webp',
  '.heic' => 'image/heic',
  '.pdf' => 'application/pdf',
  _ => 'image/jpeg',
};

const _maxBytes = 15 * 1024 * 1024;

/// Uploads the sheets waiting on this device, one school at a time, whenever the school is
/// online; failed tries come back after a minute. Started by the school's shell.
class ScanUploads {
  ScanUploads._(this.sync);
  final SchoolSync sync;
  static final _all = <String, ScanUploads>{};

  static void watch(SchoolSync sync) {
    final had = _all[sync.id];
    if (had != null && identical(had.sync, sync)) return had.kick();
    had?.sync.removeListener(had.kick);
    final u = _all[sync.id] = ScanUploads._(sync);
    sync.addListener(u.kick);
    u.kick();
  }

  /// Tries again now (the scan page's Retry).
  static void now(SchoolSync sync) => _all[sync.id]?.kick();

  bool _busy = false;
  Timer? _retry;

  bool _due(Sheet x) => x.ready && (x.up == SheetUp.waiting || x.up == SheetUp.uploading || (x.up == SheetUp.failed && !x.final_));

  void kick() {
    if (_busy || demoMode || !sync.online) return;
    final all = sync.store.getJson(_key(sync.id)) ?? const {};
    final any = all.values.any((l) => ((l as List?) ?? const []).any((j) => _due(Sheet.fromJson(j as Map))));
    if (any) _run();
  }

  Future<void> _run() async {
    _busy = true;
    var again = false;
    try {
      final all = sync.store.getJson(_key(sync.id)) ?? const {};
      for (final item in all.keys.toList()) {
        for (final x in _sheets(sync, item).where(_due)) {
          if (!sync.online) return;
          // the teacher may have removed or changed it since the list was read
          final now = _sheets(sync, item).where((y) => y.scan == x.scan).firstOrNull;
          if (now == null || !_due(now)) continue;
          _change(sync, item, x.scan, (y) => y.copy(up: SheetUp.uploading, error: null));
          try {
            final f = File(x.file);
            final bytes = await f.readAsBytes();
            if (bytes.length > _maxBytes) {
              _change(sync, item, x.scan, (y) => y.copy(up: SheetUp.failed, error: 'Larger than 15 MB · scan it again smaller', final_: true));
              continue;
            }
            await api.putScan(sync.id, x.scan, bytes, _mime(x.name), item: item);
            _save(sync, item, _sheets(sync, item)..removeWhere((y) => y.scan == x.scan)); // the school's own row takes over
            try {
              await f.delete();
            } catch (_) {}
          } on ApiError catch (e) {
            final (why, last) = switch (e.status) {
              403 => ('You cannot upload scans for this class', true),
              413 => ('Larger than 15 MB · scan it again smaller', true),
              415 => ('Not a photo or PDF the school takes · scan again', true),
              _ => ('The school did not take it (${e.status}) · tries again', false),
            };
            _change(sync, item, x.scan, (y) => y.copy(up: SheetUp.failed, error: why, final_: last, tries: y.tries + 1));
            again |= !last;
          } on FileSystemException {
            _change(sync, item, x.scan, (y) => y.copy(up: SheetUp.failed, error: 'The file is gone from this device · scan again', final_: true));
          } catch (_) {
            _change(sync, item, x.scan, (y) => y.copy(up: SheetUp.failed, error: 'No connection to the school · tries again', tries: y.tries + 1));
            again = true;
          }
        }
      }
    } finally {
      _busy = false;
      if (again) {
        _retry?.cancel();
        _retry = Timer(const Duration(minutes: 1), kick);
      }
    }
  }
}

/// Rebuilds with the number of sheets still to upload per piece of work (Classes page).
class ScanCounts extends StatelessWidget {
  const ScanCounts({super.key, required this.school, required this.builder});
  final String school;
  final Widget Function(BuildContext context, Map<String, int> counts) builder;
  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return Watch<Map<String, int>>(
      db: s.sync.store.db,
      tables: const {'kv'},
      query: (_) {
        final all = s.sync.store.getJson(_key(school)) ?? const {};
        return {
          for (final e in all.entries)
            e.key: [
              for (final j in (e.value as List?) ?? const [])
                if (Sheet.fromJson(j as Map).ready) j,
            ].length,
        };
      },
      builder: builder,
    );
  }
}

const _types = ['jpg', 'jpeg', 'png', 'heic', 'webp', 'pdf'];

class ScanPage extends StatefulWidget {
  const ScanPage({super.key, required this.item});
  final String item;
  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> {
  bool _busy = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    ScanUploads.watch(School.of(context).sync);
  }

  Future<void> _pick({Sheet? replace}) async {
    setState(() => _busy = true);
    try {
      final r = await FilePicker.platform.pickFiles(dialogTitle: 'Choose scanned sheets', allowMultiple: replace == null, type: FileType.custom, allowedExtensions: _types);
      if (r == null || r.files.isEmpty) return;
      await _keep([
        for (final f in r.files)
          if (f.path != null) (path: f.path!, name: f.name, size: f.size, ext: f.extension?.toLowerCase() ?? ''),
      ], replace: replace);
    } catch (e) {
      toast('Could not open the files: $e', bad: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  // Phones: the system document scanner (ML Kit on Android, VisionKit on iOS) finds the page,
  // takes the photo by itself when it is flat and sharp, and straightens it.
  Future<void> _scan({Sheet? replace}) async {
    setState(() => _busy = true);
    try {
      final r = await CunningDocumentScanner.scanDocuments(noOfPages: replace == null ? 100 : 1);
      if (r == null || r.images.isEmpty) return;
      final files = <({String path, String name, int size, String ext})>[];
      for (final path in r.images) {
        final ext = p.extension(path).replaceFirst('.', '').toLowerCase();
        files.add((path: path, name: 'Scan ${files.length + 1}.$ext', size: await File(path).length(), ext: ext));
      }
      await _keep(files, replace: replace);
      unawaited(CunningDocumentScanner.cleanCache().then((_) {}, onError: (_) {}));
    } on CunningDocumentScannerException catch (e) {
      toast(
        e.code == 'permission_denied' ? 'Eduxal needs the camera to scan. Allow it in your phone settings, or pick photos instead.' : 'The scanner did not open: ${e.message}',
        bad: true,
      );
    } on MissingPluginException {
      await _pick(replace: replace);
    } catch (e) {
      toast('The scanner did not open: $e', bad: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  bool get _hasScanner => !kIsWeb && (Platform.isAndroid || Platform.isIOS) && !demoMode;

  Future<void> _keep(List<({String path, String name, int size, String ext})> files, {Sheet? replace}) async {
    if (files.isEmpty) return;
    final s = School.of(context);
    final base = await getApplicationSupportDirectory();
    final dir = Directory(p.join(base.path, 'eduxal', 'scans', s.id, widget.item));
    await dir.create(recursive: true);
    final list = sheetsFor(s, widget.item);
    if (replace != null) {
      list.removeWhere((x) => x.scan == replace.scan);
      await _delete(replace);
    }
    var added = 0;
    for (final f in files) {
      final now = DateTime.now().millisecondsSinceEpoch;
      final dest = p.join(dir.path, '${now}_${added}_${f.name}');
      await File(f.path).copy(dest);
      final problem = !_types.contains(f.ext)
          ? 'Not a photo or PDF · scan again'
          : f.size < 20 * 1024
          ? 'Too small to read · scan again'
          : f.size > _maxBytes
          ? 'Larger than 15 MB · scan it again smaller'
          : null;
      list.add(Sheet(dest, f.name, f.size, now, problem));
      added++;
    }
    _saveSheets(s, widget.item, list);
    ScanUploads.now(s.sync);
  }

  Future<void> _delete(Sheet x) async {
    try {
      final f = File(x.file);
      if (await f.exists()) await f.delete();
    } catch (_) {}
  }

  Future<void> _remove(Sheet x) async {
    final ok = await confirm(context, title: 'Remove this scan?', body: '${x.name} is deleted from this device and is not uploaded.', yes: 'Remove', danger: true);
    if (!ok || !mounted) return;
    final s = School.of(context);
    _saveSheets(s, widget.item, sheetsFor(s, widget.item)..removeWhere((y) => y.scan == x.scan));
    await _delete(x);
  }

  void _retry(Sheet x) {
    final s = School.of(context);
    if (!demoMode && !s.sync.online) return toast('It uploads by itself when you are online.');
    _change(s.sync, widget.item, x.scan, (y) => y.copy(up: SheetUp.waiting, error: null));
    ScanUploads.now(s.sync);
  }

  Future<void> _options(Sheet x) async {
    final pick = await pickOne<String>(context, title: x.name, options: [('retake', 'Scan it again', 'Replaces this one'), ('remove', 'Remove', null)]);
    if (!mounted) return;
    if (pick == 'retake') await (_hasScanner ? _scan(replace: x) : _pick(replace: x));
    if (pick == 'remove') await _remove(x);
  }

  // ---------- pages at the school that need a person ----------

  /// Looks at a page and says what to do with it.
  Future<void> _sort(Rec sheet, Work w) async {
    final s = School.of(context);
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
          if (!const {SheetProblem.markingFailed, SheetProblem.notYours, SheetProblem.duplicate, SheetProblem.otherWork, SheetProblem.compact}.contains(code))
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
    if (pick == null || !mounted) return;
    void act(String key, GeneratedMessage args, String what, Map<String, Object?>? now) =>
        s.sync.act('results', key, args, what: what, local: (l) => now == null ? l.remove('sheets', {'id': bytesOf(id)}) : patch(l, s.db, 'sheets', {'id': bytesOf(id)}, now));
    switch (pick) {
      case 'place':
        await _place(sheet, w);
      case 'again':
        act('remark', ResultsRemark(sheet: bytesOf(id)), 'Mark a scanned page of ${w.title} again', {'status': SheetIs.read, 'problem': null});
      case 'score':
        openScores(context, widget.item);
      case 'rescan':
        // a page of a known student is replaced by the new scan itself
        if (code != SheetProblem.questionMissing) act('discard', ResultsDiscard(sheet: bytesOf(id)), 'Threw away a scanned page of ${w.title}', null);
        await (_hasScanner ? _scan() : _pick());
      case 'discard':
        act('discard', ResultsDiscard(sheet: bytesOf(id)), 'Threw away a scanned page of ${w.title}', null);
    }
  }

  /// Whose page it is, and which page of their paper.
  Future<void> _place(Rec sheet, Work w) async {
    final s = School.of(context);
    final kids = pupils(s.db, s.access, w.stream, allocation: w.allocation, item: w.id);
    final done = {
      for (final r in s.db.select('SELECT DISTINCT student FROM sheets WHERE item = ? AND student IS NOT NULL', [bytesOf(widget.item)])) hexOf(r['student']),
    };
    final student = await pickOne<String>(
      context,
      title: 'Whose page is this?',
      options: [
        for (final k in kids.where((k) => !done.contains(k.id))) (k.id, k.name, 'Admission ${k.number}'),
        for (final k in kids.where((k) => done.contains(k.id))) (k.id, k.name, 'Admission ${k.number} · has pages already'),
      ],
    );
    if (student == null || !mounted) return;
    final have = s.db.select('SELECT page, pages FROM sheets WHERE item = ? AND student = ?', [bytesOf(widget.item), bytesOf(student)]);
    final pages = {for (final r in have) r['page'] as int?};
    final of = [for (final r in have) (r['pages'] as int?) ?? 0].fold(0, (a, b) => a > b ? a : b);
    var page = sheet['page'] as int?;
    page ??= await pickOne<int>(
      context,
      title: 'Which page is it?',
      options: [for (var i = 1; i <= (of > 0 ? of : 10); i++) (i, 'Page $i', pages.contains(i) ? 'Replaces the one already scanned' : null)],
    );
    if (page == null || !mounted) return;
    final name = kids.firstWhere((k) => k.id == student).name;
    s.sync.act(
      'results',
      'place',
      ResultsPlace(sheet: sheet['id'] as List<int>, student: bytesOf(student), page: Int64(page)),
      what: 'Said page $page of ${w.title} is $name\'s',
      local: (l) {
        patch(l, s.db, 'sheets', {'id': sheet['id']}, {'student': bytesOf(student), 'page': page, 'status': SheetIs.read, 'problem': null});
      },
    );
  }

  void _finish(List<Sheet> list) {
    final s = School.of(context);
    final waiting = list.where((x) => x.ready).length;
    if (waiting > 0) {
      toast(
        s.sync.online && !demoMode
            ? '${plural(waiting, 'scan')} uploading. Marking starts when they arrive.'
            : '${plural(waiting, 'scan')} saved on this device. They upload by themselves when you are online.',
      );
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return ListenableBuilder(
      listenable: s.sync,
      builder: (context, _) => Watch<List<Sheet>>(
        db: s.sync.store.db,
        tables: const {'kv'},
        query: (_) => sheetsFor(s, widget.item),
        builder: (context, list) => SchoolWatch<(Work?, List<Rec>, Map<String, int>)>(
          tables: classTables,
          query: (db, s) {
            final item = bytesOf(widget.item);
            return (
              workById(db, s.access, widget.item),
              db.select('SELECT h.*, st.name FROM sheets h LEFT JOIN students st ON st.id = h.student WHERE h.item = ? ORDER BY st.name, h.page, h.created', [item]),
              {
                for (final r in db.select('SELECT student, count(*) AS n FROM answers WHERE item = ? AND unsure IS NOT NULL GROUP BY student', [item]))
                  hexOf(r['student']): r['n'] as int,
              },
            );
          },
          builder: (context, v) {
            final (w, sheets, unsure) = v;
            final wide = isWide(context);
            final size = w == null ? 0 : streamSize(s.db, w.stream, allocation: w.allocation);
            final kids = {
              for (final h in sheets)
                if (h['student'] != null) hexOf(h['student']),
            }.length;
            final reading = sheets.where((h) => h['status'] == SheetIs.reading).length;
            final online = s.sync.online && !demoMode;
            final lists = _lists(list, sheets, unsure, w, online, wide);
            final note = Padding(
              padding: const EdgeInsets.only(top: 16),
              child: demoMode
                  ? const Note('This is the demo, so nothing uploads: scans stay on this device.', tint: Tint.muted)
                  : online
                  ? const Note(
                      'Each scan uploads by itself. The codes on the pages say whose they are, then every answer is marked and you check the unsure ones.',
                      tint: Tint.muted,
                    )
                  : const Note('You are offline. Scans stay on this device and upload by themselves when you are back online.', tint: Tint.amber),
            );
            final title = 'Scan ${w?.title ?? 'papers'}';
            final sub = [if (w != null) w.streamName, '$kids of $size students', if (reading > 0) 'reading ${plural(reading, 'scan')}'].join(' · ');
            final action = list.isEmpty ? null : 'Finish';
            return DrillPage(
              title: title,
              subtitle: sub,
              action: action,
              onAction: () => _finish(list),
              rail: wide ? [Narrow(lists), note] : const [],
              children: wide
                  ? [const SizedBox(height: 16), _drop(), AnswerTools(items: {widget.item})]
                  : [
                      AnswerTools(items: {widget.item}),
                      _camera(kids, size),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                        onPressed: _busy ? null : _pick,
                        icon: const Icon(Icons.photo_library_outlined),
                        label: const Text('Choose'),
                      ),
                      lists,
                      note,
                    ],
            );
          },
        ),
      ),
    );
  }

  Widget _camera(int good, int size) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Container(
          height: 380,
          color: const Color(0xFF1C2030),
          child: Stack(
            children: [
              Center(
                child: Transform.rotate(
                  angle: -0.05,
                  child: Container(
                    width: 220,
                    height: 270,
                    decoration: BoxDecoration(
                      border: Border.all(color: const Color(0xFF00BFA5), width: 3),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 12,
                left: 12,
                right: 12,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(color: const Color(0xFF00BFA5), borderRadius: BorderRadius.circular(999)),
                    child: Text(
                      _hasScanner ? 'Tap to scan · it takes the photo by itself' : 'Pick photos of the pages',
                      style: Ex.text(size: 13, weight: FontWeight.w700, color: const Color(0xFF062B26)),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  color: const Color(0xB80A0C14),
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 84,
                        child: Text(
                          '$good of $size',
                          style: Ex.text(size: 13, weight: FontWeight.w600, color: Colors.white),
                        ),
                      ),
                      const Spacer(),
                      Tooltip(
                        message: _hasScanner ? 'Scan pages' : 'Pick photos',
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: _busy ? null : (_hasScanner ? _scan : _pick),
                          child: Container(
                            width: 60,
                            height: 60,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white24,
                              border: Border.all(color: Colors.white, width: 4),
                            ),
                          ),
                        ),
                      ),
                      const Spacer(),
                      SizedBox(
                        width: 84,
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: _busy ? null : _pick,
                            style: TextButton.styleFrom(foregroundColor: Colors.white),
                            child: const Text('Files'),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 10),
      Text(
        _hasScanner
            ? 'Hold the phone over each page, with its codes showing: Eduxal finds the page, takes the photo when it is flat and sharp, and straightens it. Scan as many as you like in one go, in any order.'
            : 'Take a photo of each page and pick them here, in any order.',
        style: Ex.text(size: 13.5, color: kMuted, height: 1.45),
      ),
    ],
  );

  Widget _drop() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 44),
    decoration: BoxDecoration(
      color: Ex.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: const Color(0xFFB9BDCF), width: 2),
    ),
    child: Column(
      children: [
        const Icon(Icons.upload_file_outlined, size: 36, color: kMuted),
        const SizedBox(height: 10),
        Text('Choose photos or a PDF', style: Ex.heading(size: 20, weight: FontWeight.w800)),
        const SizedBox(height: 8),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Text(
            'Any pages of any students, in any order, even the whole class in one PDF. The codes on the pages say whose they are.',
            textAlign: TextAlign.center,
            style: Ex.text(size: 14.5, color: kMuted, height: 1.5),
          ),
        ),
        const SizedBox(height: 18),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          alignment: WrapAlignment.center,
          children: [FilledButton.icon(onPressed: _busy ? null : _pick, icon: const Icon(Icons.folder_open_outlined, size: 18), label: const Text('Choose'))],
        ),
        const SizedBox(height: 16),
        Text(
          'Using a scanner? Save the scans as photos or PDFs and choose them here. On a phone, Eduxal scans with the camera.',
          textAlign: TextAlign.center,
          style: Ex.text(size: 13, color: kMuted),
        ),
      ],
    ),
  );

  Widget _lists(List<Sheet> list, List<Rec> sheets, Map<String, int> unsure, Work? w, bool online, bool wide) {
    Item local(Sheet x) {
      final info = _size(x.bytes);
      if (x.problem != null || (x.up == SheetUp.failed && x.final_)) {
        return Item(
          icon: Icons.error_outline,
          tint: Tint.red,
          title: x.name,
          meta: x.problem ?? x.error ?? 'The school did not take it',
          trailing: IconButton(
            tooltip: 'Retake',
            onPressed: () => _hasScanner ? _scan(replace: x) : _pick(replace: x),
            icon: const Icon(Icons.photo_camera_outlined, size: 20),
          ),
          onTap: () => _options(x),
        );
      }
      return switch (x.up) {
        SheetUp.uploading => Item(icon: Icons.cloud_upload_outlined, title: x.name, meta: info, right: 'Uploading', onTap: () => _options(x)),
        SheetUp.failed => Item(
          icon: Icons.sync_problem_outlined,
          tint: Tint.amber,
          title: x.name,
          meta: x.error ?? 'Upload failed · tries again',
          trailing: IconButton(tooltip: 'Retry', onPressed: () => _retry(x), icon: const Icon(Icons.refresh, size: 20)),
          onTap: () => _options(x),
        ),
        SheetUp.waiting => Item(
          icon: Icons.hourglass_empty,
          tint: Tint.muted,
          title: x.name,
          meta: online ? info : '$info · uploads when online',
          right: 'Waiting',
          onTap: () => _options(x),
        ),
      };
    }

    bool stuck(Sheet x) => x.problem != null || (x.up == SheetUp.failed && x.final_);
    final problems = sheets.where((h) => h['status'] == SheetIs.problem).toList();
    final papers = <String, List<Rec>>{};
    for (final h in sheets) {
      if (h['student'] != null && h['status'] != SheetIs.reading) (papers[hexOf(h['student'])] ??= []).add(h);
    }
    final reading = sheets.where((h) => h['status'] == SheetIs.reading).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Group(
          title: 'To sort out',
          top: wide ? 0 : 22,
          children: [
            for (final x in list.where(stuck)) local(x),
            if (w != null)
              for (final h in problems)
                Item(
                  icon: Icons.document_scanner_outlined,
                  tint: Tint.amber,
                  title: h['name'] == null ? 'Scanned page' : '${h['name']} · page ${h['page']}',
                  meta: SheetProblem.words(h['problem'] as int?),
                  onTap: () => _sort(h, w),
                ),
          ],
        ),
        Group(
          title: 'On this device',
          top: wide && problems.isEmpty && !list.any(stuck) ? 0 : 22,
          children: [for (final x in list.where((x) => !stuck(x)).toList().reversed) local(x)],
        ),
        Group(
          title: 'Papers',
          children: [
            if (reading > 0)
              Item(icon: Icons.document_scanner_outlined, tint: Tint.muted, title: 'Reading ${plural(reading, 'scan')}', meta: 'They move to their students by themselves'),
            if (w != null) ..._students(w, papers, unsure),
            if (w == null) for (final p in papers.entries) _paper(p.key, p.value, unsure[p.key] ?? 0, null, null),
          ],
        ),
      ],
    );
  }

  /// Every student of the class, with where their paper is: not scanned, pages missing (and a way to scan them), being marked, marked.
  List<Widget> _students(Work w, Map<String, List<Rec>> papers, Map<String, int> unsure) {
    final s = School.of(context);
    final kids = pupils(s.db, s.access, w.stream, allocation: w.allocation, item: w.id);
    final pins = pinsOf(s.db, widget.item);
    final ids = {for (final k in kids) k.id};
    return [
      if (mayOpenPapers(s, widget.item))
        Item(
          key: const Key('classPdf'),
          icon: Icons.print_outlined,
          title: 'Papers as PDF',
          meta: 'For the whole class',
          action: 'PDF',
          onAction: () => _classPdf(w),
        ),
      if (papers.isNotEmpty)
        Item(
          key: const Key('markPapers'),
          icon: Icons.fact_check_outlined,
          title: 'Mark the papers',
          meta: 'Complete papers are marked. A paper with a page missing waits.',
          action: 'Mark',
          primary: true,
          onAction: () => _mark(w, papers),
        ),
      for (final k in kids) _paper(k.id, papers[k.id] ?? const [], unsure[k.id] ?? 0, k.name, pins[k.id]),
      for (final e in papers.entries)
        if (!ids.contains(e.key)) _paper(e.key, e.value, unsure[e.key] ?? 0, null, pins[e.key]),
    ];
  }

  Future<void> _classPdf(Work w) async {
    final s = School.of(context);
    final spec = workSpec(s, widget.item);
    if (spec == null) return;
    final space = await askSpace(context, title: 'PDF of the papers');
    if (space == null) return;
    await printWork(s, spec, space: space);
  }

  /// Marks every paper that is complete, now. The others wait, and their rows say what is missing.
  void _mark(Work w, Map<String, List<Rec>> papers) {
    final s = School.of(context);
    final pins = pinsOf(s.db, widget.item);
    var going = 0, waiting = 0;
    for (final e in papers.entries) {
      final st = paperState([for (final h in e.value) {...h}], pin: pins[e.key]);
      if (st.complete) {
        going++;
      } else {
        waiting++;
      }
    }
    s.sync.act('results', 'mark', ResultsMark(item: bytesOf(widget.item)), what: 'Marked the papers of ${w.title}');
    toast(
      [
        if (going > 0) '${plural(going, 'paper')} going to be marked.',
        if (waiting > 0) '${plural(waiting, 'paper')} ${waiting == 1 ? 'is' : 'are'} waiting for pages.',
        if (going == 0 && waiting == 0) 'No papers are scanned yet.',
      ].join(' '),
    );
  }

  /// One student's paper: whether it is here, what is missing, and how far its marking is.
  Item _paper(String student, List<Rec> pages, int unsure, String? name, List<Pinned>? pin) {
    final state = paperState([for (final h in pages) {...h}], pin: pin);
    final message = state.message;
    final marked = pages.isNotEmpty && pages.every((h) => h['status'] == SheetIs.marked) && message == null;
    final (right, tint) = unsure > 0
        ? ('$unsure to review', Tint.amber)
        : marked
        ? ('Marked', Tint.teal)
        : message != null
        ? ('Waiting', Tint.amber)
        : pages.any((h) => h['status'] == SheetIs.problem)
        ? ('Needs you', Tint.amber)
        : pages.isEmpty
        ? ('', Tint.muted)
        : ('Marking', Tint.muted);
    final of = state.of;
    final meta = message ?? (pages.isEmpty ? 'Not scanned yet' : of > 0 ? 'Page${pages.length == 1 ? '' : 's'} ${[for (final h in pages) h['page']].join(', ')} of $of' : plural(pages.length, 'page'));
    return Item(
      key: Key('student-$student'),
      icon: Icons.description_outlined,
      tint: tint,
      title: name ?? (pages.isEmpty ? 'A student' : (pages.first['name'] as String?) ?? 'A student who left the class'),
      meta: meta,
      right: right.isEmpty ? null : right,
      rightTint: tint,
      action: name == null ? null : 'Questions',
      onAction: name == null ? null : () => openQuestions(context, widget.item, student),
      trailing: message == null
          ? null
          : IconButton(key: Key('scan-missing-$student'), tooltip: 'Scan the missing page', onPressed: _busy ? null : (_hasScanner ? _scan : _pick), icon: const Icon(Icons.photo_camera_outlined, size: 20)),
      onTap: pages.isEmpty ? null : () => openReview(context, widget.item, student: student),
    );
  }

  String _size(int b) => b >= 1024 * 1024 ? '${(b / 1024 / 1024).toStringAsFixed(1)} MB' : '${(b / 1024).round()} KB';
}

/// Development: scans in every state (unreadable, waiting, failed, whose-is-it, half a paper, marked)
/// so the list can be checked without files.
void sampleSheets(SchoolCtx s, String item) {
  if (sheetsFor(s, item).isNotEmpty) return;
  final w = workById(s.db, s.access, item);
  final kids = w == null ? const <Pupil>[] : pupils(s.db, s.access, w.stream, allocation: w.allocation, item: w.id);
  final now = DateTime.now().millisecondsSinceEpoch;
  _saveSheets(s, item, [
    Sheet('/nowhere/2.jpg', 'IMG_2202.jpg', 12000, now - 50000, 'Too small to read · scan again'),
    Sheet('/nowhere/3.pdf', 'Scan 14 Jan.pdf', 3200000, now - 40000, null),
    Sheet('/nowhere/4.jpg', 'IMG_2204.jpg', 1520000, now - 30000, null, up: SheetUp.failed, error: 'No connection to the school · tries again', tries: 2),
  ]);
  void sheet(int? kid, int? page, int status, {int? problem, bool cuts = true}) => _row(s, {
    'id': newId(),
    'scan': newId(),
    'item': bytesOf(item),
    'student': kid == null || kid >= kids.length ? null : bytesOf(kids[kid].id),
    'page': page,
    'pages': page == null ? null : 2,
    'cuts': cuts ? '[[null,null]]' : null,
    'status': status,
    'problem': problem,
    'staff': newId(),
    'created': now,
    'updated': now,
  });
  sheet(null, null, SheetIs.problem, problem: SheetProblem.noCode);
  sheet(null, null, SheetIs.problem, problem: SheetProblem.unreadable, cuts: false);
  sheet(null, null, SheetIs.reading, cuts: false);
  sheet(0, 1, SheetIs.marked);
  sheet(0, 2, SheetIs.marked);
  sheet(1, 1, SheetIs.read);
  sheet(1, 2, SheetIs.read);
  sheet(2, 2, SheetIs.read);
}

void _row(SchoolCtx s, Map<String, Object?> row) {
  final keys = row.keys.toList();
  s.db.execute('INSERT INTO sheets (${keys.map((k) => '"$k"').join(', ')}) VALUES (${List.filled(keys.length, '?').join(', ')})', row.values.toList());
}
