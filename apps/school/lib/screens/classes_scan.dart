// Scanning papers for an assessment or homework. Phone: the system document scanner (auto
// capture, edge finding, straightening) and picking photos or a PDF. Desktop: choosing files (photos, a
// PDF from a sheet-fed scanner). Each sheet is one student's paper: the teacher says whose it is
// (results.scan names the student). Sheets are kept on this device first (files under the app's
// folder, listed in the user file), then upload by themselves when online: PUT
// /schools/{id}/files/scans/{scan} with a 12-byte id made here, then results.scan with that id, and
// AI marking starts. Failed uploads retry; sheets that cannot be read (not a photo or PDF, too
// small or over 15 MB) are listed first to retake.

import 'dart:async';
import 'dart:io';

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:file_picker/file_picker.dart';
import 'package:cunning_document_scanner/cunning_document_scanner.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart' show MissingPluginException;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:eduxal_school/ui/icons.dart';

import '../api.dart';
import '../data/db.dart' show Watch;
import '../data/ids.dart';
import '../env.dart';
import '../proto/actions.pb.dart';
import '../sync/school.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'classes_data.dart';
import 'classes_ui.dart';

/// Where a sheet is on its way to the school.
enum SheetUp {
  /// Kept here; uploads when online (and once it is known whose it is).
  waiting,
  uploading,

  /// Uploaded and results.scan sent: AI marking starts.
  uploaded,

  /// The last try failed; [Sheet.error] says why. Retried unless [Sheet.final_].
  failed,
}

/// One scanned sheet kept on this device.
class Sheet {
  Sheet(this.file, this.name, this.bytes, this.added, this.problem, {String? scan, this.student, this.up = SheetUp.waiting, this.error, this.final_ = false, this.tries = 0}) : scan = scan ?? hexOf(newId());
  final String file;
  final String name;
  final int bytes;
  final int added;

  /// Why it cannot be read (retake it), or null.
  final String? problem;

  /// The 12-byte id (hex) the file is uploaded under, made on this device.
  final String scan;

  /// Whose paper it is (hex), once the teacher says.
  final String? student;
  final SheetUp up;
  final String? error;

  /// The school refused the file itself (type, size, permission): retrying will not help.
  final bool final_;
  final int tries;

  bool get ready => problem == null && student != null;
  bool get pending => problem == null && up != SheetUp.uploaded;

  Sheet copy({Object? student = _same, SheetUp? up, Object? error = _same, bool? final_, int? tries}) => Sheet(
    file,
    name,
    bytes,
    added,
    problem,
    scan: scan,
    student: student == _same ? this.student : student as String?,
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
    student: j['student'] as String?,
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
    'student': student,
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
            await api.putScan(sync.id, x.scan, bytes, _mime(x.name));
            final name = (sync.db.value('SELECT name FROM students WHERE id = ?', [bytesOf(now.student!)]) as String?) ?? 'a student';
            sync.act('results', 'scan', ResultsScan(student: bytesOf(now.student!), item: bytesOf(item), scan: bytesOf(x.scan)), what: 'Upload $name\'s scanned sheet');
            _change(sync, item, x.scan, (y) => y.copy(up: SheetUp.uploaded, error: null));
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
                if (Sheet.fromJson(j as Map).pending) j,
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
      final r = await FilePicker.platform.pickFiles(
        dialogTitle: 'Choose scanned sheets',
        allowMultiple: replace == null,
        type: FileType.custom,
        allowedExtensions: _types,
      );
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
  // takes the photo by itself when it is flat and sharp, and straightens it. Each page it returns
  // is one student's sheet.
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
      toast(e.code == 'permission_denied' ? 'Eduxal needs the camera to scan. Allow it in your phone settings, or pick photos instead.' : 'The scanner did not open: ${e.message}', bad: true);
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
    Sheet? only;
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
      final x = Sheet(dest, f.name, f.size, now, problem, student: replace?.student);
      list.add(x);
      only = added == 0 ? x : null;
      added++;
    }
    _saveSheets(s, widget.item, list);
    ScanUploads.now(s.sync);
    if (added > 1) toast('${plural(added, 'sheet')} kept on this device. Say whose each one is and they upload by themselves.');
    // one new sheet: ask whose it is straight away
    if (only != null && only.problem == null && only.student == null && mounted) await _whose(only);
  }

  Future<void> _delete(Sheet x) async {
    try {
      final f = File(x.file);
      if (await f.exists()) await f.delete();
    } catch (_) {}
  }

  Future<void> _remove(Sheet x) async {
    final uploaded = x.up == SheetUp.uploaded;
    final ok = await confirm(
      context,
      title: uploaded ? 'Take this sheet off the list?' : 'Remove this sheet?',
      body: uploaded ? 'It is already at the school and stays there; this only clears it from this device.' : '${x.name} is deleted from this device and is not uploaded.',
      yes: 'Remove',
      danger: !uploaded,
    );
    if (!ok || !mounted) return;
    final s = School.of(context);
    _saveSheets(s, widget.item, sheetsFor(s, widget.item)..removeWhere((y) => y.scan == x.scan));
    await _delete(x);
  }

  /// Whose paper the sheet is: the class list, with who already has a sheet.
  Future<void> _whose(Sheet x) async {
    final s = School.of(context);
    final w = workById(s.db, s.access, widget.item);
    if (w == null) return;
    final taken = {for (final y in sheetsFor(s, widget.item)) if (y.student != null && y.scan != x.scan) y.student!};
    final done0 = {for (final r in s.db.select('SELECT student FROM results WHERE item = ? AND scan IS NOT NULL', [bytesOf(widget.item)])) hexOf(r['student'])};
    final kids = pupils(s.db, s.access, w.stream);
    final pick = await pickOne<String>(
      context,
      title: 'Whose sheet is this?',
      options: [
        for (final k in kids.where((k) => !taken.contains(k.id) && !done0.contains(k.id))) (k.id, k.name, 'Admission ${k.number}'),
        for (final k in kids.where((k) => taken.contains(k.id) || done0.contains(k.id))) (k.id, k.name, taken.contains(k.id) ? 'Has a sheet here already' : 'A scan is already at the school'),
      ],
    );
    if (pick == null || !mounted) return;
    _change(s.sync, widget.item, x.scan, (y) => y.copy(student: pick, up: SheetUp.waiting, error: null, final_: false));
    ScanUploads.now(s.sync);
  }

  void _retry(Sheet x) {
    final s = School.of(context);
    if (!demoMode && !s.sync.online) return toast('It uploads by itself when you are online.');
    _change(s.sync, widget.item, x.scan, (y) => y.copy(up: SheetUp.waiting, error: null));
    ScanUploads.now(s.sync);
  }

  Future<void> _options(Sheet x) async {
    final pick = await pickOne<String>(
      context,
      title: x.name,
      options: [
        if (x.problem == null && x.up != SheetUp.uploaded && x.up != SheetUp.uploading) ('whose', x.student == null ? 'Say whose it is' : 'Change whose it is', null),
        if (x.problem != null || x.up != SheetUp.uploaded) ('retake', 'Scan it again', 'Replaces this sheet'),
        ('remove', 'Remove', null),
      ],
    );
    if (!mounted) return;
    switch (pick) {
      case 'whose':
        await _whose(x);
      case 'retake':
        await _pick(replace: x);
      case 'remove':
        await _remove(x);
    }
  }

  void _finish(List<Sheet> list) {
    final s = School.of(context);
    final unnamed = list.where((x) => x.problem == null && x.student == null).length;
    final waiting = list.where((x) => x.ready && x.up != SheetUp.uploaded).length;
    if (unnamed > 0) {
      toast('${plural(unnamed, 'sheet')} still need a name before they upload. They stay on this device.');
    } else if (waiting > 0) {
      toast(s.sync.online && !demoMode ? '${plural(waiting, 'sheet')} uploading. AI marking starts when they arrive.' : '${plural(waiting, 'sheet')} saved on this device. They upload by themselves when you are online.');
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return ListenableBuilder(
      listenable: s.sync,
      builder: (context, _) => Watch<(Work?, List<Sheet>, int)>(
        db: s.sync.store.db,
        tables: const {'kv'},
        query: (_) => (workById(s.db, s.access, widget.item), sheetsFor(s, widget.item), 0),
        builder: (context, v) {
          final (w, list0, _) = v;
          final list = [
            ...list0.where((x) => x.problem != null || (x.up == SheetUp.failed && x.final_)),
            ...list0.where((x) => x.problem == null && x.student == null),
            ...list0.where((x) => x.ready && !(x.up == SheetUp.failed && x.final_)).toList().reversed,
          ];
          final wide = isWide(context);
          final size = w == null ? 0 : streamSize(s.db, w.stream);
          final good = list.where((x) => x.problem == null).length;
          final up = list.where((x) => x.up == SheetUp.uploaded).length;
          final title = 'Scan ${w?.title ?? 'papers'}';
          final sub = '${w?.streamName ?? ''} · $good of $size sheets${up > 0 ? ' · $up uploaded' : ''}';
          final order = {for (var i = 0; i < list0.length; i++) list0[i].scan: i + 1};
          final names = {for (final k in w == null ? const <Pupil>[] : pupils(s.db, s.access, w.stream)) k.id: k.name};
          final online = s.sync.online && !demoMode;
          final scanned = _scannedList(list, order, names, online, wide);
          final note = Padding(
            padding: const EdgeInsets.only(top: 16),
            child: demoMode
                ? const Note('This is the demo, so nothing uploads: sheets stay on this device, waiting to upload.', tint: Tint.muted)
                : online
                ? const Note('Each sheet uploads by itself once you say whose it is. AI marking starts when it arrives.', tint: Tint.muted)
                : const Note('You are offline. Sheets stay on this device and upload by themselves when you are back online.', tint: Tint.amber),
          );
          final action = list.isEmpty ? null : (wide ? 'Finish · ${plural(good, 'sheet')}' : 'Finish with ${plural(good, 'sheet')}');
          if (wide) {
            return DrillPage(
              title: title,
              subtitle: sub,
              action: action,
              onAction: () => _finish(list),
              rail: [Narrow(scanned), note],
              children: [const SizedBox(height: 16), _drop()],
            );
          }
          return DrillPage(
            title: title,
            subtitle: sub,
            action: action,
            onAction: () => _finish(list),
            children: [
              _camera(good, size),
              const SizedBox(height: 12),
              OutlinedButton.icon(style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)), onPressed: _busy ? null : _pick, icon: const Icon(Icons.photo_library_outlined), label: const Text('Pick photos or a PDF')),
              scanned,
              note,
            ],
          );
        },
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
                    decoration: BoxDecoration(border: Border.all(color: const Color(0xFF00BFA5), width: 3), borderRadius: BorderRadius.circular(10)),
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
                    child: Text(_hasScanner ? 'Tap to scan · it takes the photo by itself' : 'Pick photos of the sheets', style: Ex.text(size: 13, weight: FontWeight.w700, color: const Color(0xFF062B26))),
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
                      SizedBox(width: 84, child: Text('$good of $size', style: Ex.text(size: 13, weight: FontWeight.w600, color: Colors.white))),
                      const Spacer(),
                      Tooltip(
                        message: _hasScanner ? 'Scan sheets' : 'Pick photos',
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: _busy ? null : (_hasScanner ? _scan : _pick),
                          child: Container(
                            width: 60,
                            height: 60,
                            decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white24, border: Border.all(color: Colors.white, width: 4)),
                          ),
                        ),
                      ),
                      const Spacer(),
                      SizedBox(
                        width: 84,
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(onPressed: _busy ? null : _pick, style: TextButton.styleFrom(foregroundColor: Colors.white), child: const Text('Files')),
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
        _hasScanner ? 'Hold the phone over each paper: Eduxal finds the page, takes the photo when it is flat and sharp, and straightens it. Scan as many as you like in one go, in any order.' : 'Take photos of the papers and pick them here. Sheets can be in any order.',
        style: Ex.text(size: 13.5, color: kMuted, height: 1.45),
      ),
    ],
  );

  Widget _drop() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 44),
    decoration: BoxDecoration(color: Ex.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFB9BDCF), width: 2)),
    child: Column(
      children: [
        const Icon(Icons.upload_file_outlined, size: 36, color: kMuted),
        const SizedBox(height: 10),
        Text('Choose photos or a PDF', style: Ex.heading(size: 20, weight: FontWeight.w800)),
        const SizedBox(height: 8),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Text(
            'One file per student: a photo or a PDF of their paper. Choose several at once, then say whose each one is; each uploads as soon as you do.',
            textAlign: TextAlign.center,
            style: Ex.text(size: 14.5, color: kMuted, height: 1.5),
          ),
        ),
        const SizedBox(height: 18),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          alignment: WrapAlignment.center,
          children: [
            FilledButton.icon(onPressed: _busy ? null : _pick, icon: const Icon(Icons.folder_open_outlined, size: 18), label: const Text('Choose files')),
          ],
        ),
        const SizedBox(height: 16),
        Text('Using a scanner? Save the scans as photos or PDFs and choose them here. On a phone, Eduxal scans with the camera.', textAlign: TextAlign.center, style: Ex.text(size: 13, color: kMuted)),
      ],
    ),
  );

  Widget _scannedList(List<Sheet> list, Map<String, int> order, Map<String, String> names, bool online, bool wide) {
    Item row(Sheet x) {
      final n = order[x.scan] ?? 0;
      final who = x.student == null ? null : names[x.student] ?? 'A student who left the class';
      final info = '${x.name} · ${_size(x.bytes)}';
      if (x.problem != null) {
        return Item(icon: Icons.error_outline, tint: Tint.red, title: 'Sheet $n', meta: x.problem, action: 'Retake', onAction: () => _hasScanner ? _scan(replace: x) : _pick(replace: x), onTap: () => _options(x));
      }
      if (who == null) {
        return Item(icon: Icons.person_search_outlined, tint: Tint.amber, title: 'Sheet $n · whose is it?', meta: '$info · uploads once you say', action: 'Choose', primary: true, onAction: () => _whose(x), onTap: () => _options(x));
      }
      return switch (x.up) {
        SheetUp.uploaded => Item(icon: Icons.cloud_done_outlined, tint: Tint.teal, title: who, meta: 'Uploaded · AI marking starts', right: 'Uploaded', rightTint: Tint.teal, onTap: () => _options(x)),
        SheetUp.uploading => Item(icon: Icons.cloud_upload_outlined, tint: Tint.ink, title: who, meta: '$info · uploading…', right: 'Uploading', onTap: () => _options(x)),
        SheetUp.failed when x.final_ => Item(icon: Icons.error_outline, tint: Tint.red, title: who, meta: x.error ?? 'The school did not take it', action: 'Retake', onAction: () => _hasScanner ? _scan(replace: x) : _pick(replace: x), onTap: () => _options(x)),
        SheetUp.failed => Item(icon: Icons.sync_problem_outlined, tint: Tint.amber, title: who, meta: x.error ?? 'Upload failed · tries again', action: 'Retry', onAction: () => _retry(x), onTap: () => _options(x)),
        SheetUp.waiting => Item(icon: Icons.hourglass_empty, tint: Tint.muted, title: who, meta: '$info · ${online ? 'waiting to upload' : 'waiting to upload · when online'}', right: 'Waiting', onTap: () => _options(x)),
      };
    }

    return Group(title: 'Scanned so far', top: wide ? 0 : 22, empty: 'No sheets yet.', children: [for (final x in list) row(x)]);
  }

  String _size(int b) => b >= 1024 * 1024 ? '${(b / 1024 / 1024).toStringAsFixed(1)} MB' : '${(b / 1024).round()} KB';
}

/// Development: sample sheets in every state (unreadable, whose-is-it, waiting, failed, uploaded)
/// so the list can be checked without files.
void sampleSheets(SchoolCtx s, String item) {
  if (sheetsFor(s, item).isNotEmpty) return;
  final w = workById(s.db, s.access, item);
  final kids = w == null ? const <Pupil>[] : pupils(s.db, s.access, w.stream);
  String? kid(int i) => i < kids.length ? kids[i].id : null;
  final now = DateTime.now().millisecondsSinceEpoch;
  _saveSheets(s, item, [
    Sheet('/nowhere/1.jpg', 'IMG_2201.jpg', 1840000, now - 60000, null, student: kid(0), up: SheetUp.uploaded),
    Sheet('/nowhere/2.jpg', 'IMG_2202.jpg', 12000, now - 50000, 'Too small to read · scan again'),
    Sheet('/nowhere/3.pdf', 'Scan 14 Jan.pdf', 3200000, now - 40000, null, student: kid(1)),
    Sheet('/nowhere/4.jpg', 'IMG_2204.jpg', 1520000, now - 30000, null, student: kid(2), up: SheetUp.failed, error: 'No connection to the school · tries again', tries: 2),
    Sheet('/nowhere/5.jpg', 'IMG_2205.jpg', 1610000, now - 20000, null),
  ]);
}
