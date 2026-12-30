// The scans kept on this device until the school has them (the queue), and what uploads them. Papers are scanned from the work page
// (work/scanning.dart): files are kept here first, under the app's folder, listed in the user file, then upload by themselves when online:
// PUT /schools/{id}/files/scans/{scan}?item={item} with a 12-byte id made here. The school reads and marks them; its rows in `sheets`
// then say how each page went.

import 'dart:async';
import 'dart:io';

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:path/path.dart' as p;

import '../api.dart';
import '../data/answers.dart';
import '../data/db.dart' show Watch;
import '../data/ids.dart';
import '../env.dart';
import '../sync/school.dart';
import '../ui/scope.dart';
import 'classes_data.dart';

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

String scanKey(String school) => 'scans:$school';

/// Sheets on this device for one piece of work.
List<Sheet> sheetsFor(SchoolCtx s, String item) => sheetRows(s.sync, item);

List<Sheet> sheetRows(SchoolSync sync, String item) {
  final all = sync.store.getJson(scanKey(sync.id)) ?? const {};
  return [for (final j in (all[item] as List?) ?? const []) Sheet.fromJson(j as Map)];
}

void saveSheets(SchoolCtx s, String item, List<Sheet> list) => saveRows(s.sync, item, list);

void saveRows(SchoolSync sync, String item, List<Sheet> list) {
  final all = {...?sync.store.getJson(scanKey(sync.id))};
  if (list.isEmpty) {
    all.remove(item);
  } else {
    all[item] = [for (final x in list) x.toJson()];
  }
  sync.store.putJson(scanKey(sync.id), all);
}

/// Changes one sheet (by its scan id), reading the list fresh so edits made meanwhile stay.
void changeSheet(SchoolSync sync, String item, String scan, Sheet Function(Sheet) f) {
  final list = sheetRows(sync, item);
  final i = list.indexWhere((x) => x.scan == scan);
  if (i < 0) return;
  list[i] = f(list[i]);
  saveRows(sync, item, list);
}

String scanMime(String name) => switch (p.extension(name).toLowerCase()) {
  '.png' => 'image/png',
  '.webp' => 'image/webp',
  '.heic' => 'image/heic',
  '.pdf' => 'application/pdf',
  _ => 'image/jpeg',
};

const maxScanBytes = 15 * 1024 * 1024;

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
    final all = sync.store.getJson(scanKey(sync.id)) ?? const {};
    final any = all.values.any((l) => ((l as List?) ?? const []).any((j) => _due(Sheet.fromJson(j as Map))));
    if (any) _run();
  }

  Future<void> _run() async {
    _busy = true;
    var again = false;
    try {
      final all = sync.store.getJson(scanKey(sync.id)) ?? const {};
      for (final item in all.keys.toList()) {
        for (final x in sheetRows(sync, item).where(_due)) {
          if (!sync.online) return;
          // the teacher may have removed or changed it since the list was read
          final now = sheetRows(sync, item).where((y) => y.scan == x.scan).firstOrNull;
          if (now == null || !_due(now)) continue;
          changeSheet(sync, item, x.scan, (y) => y.copy(up: SheetUp.uploading, error: null));
          try {
            final f = File(x.file);
            final bytes = await f.readAsBytes();
            if (bytes.length > maxScanBytes) {
              changeSheet(sync, item, x.scan, (y) => y.copy(up: SheetUp.failed, error: 'Larger than 15 MB · scan it again smaller', final_: true));
              continue;
            }
            await api.putScan(sync.id, x.scan, bytes, scanMime(x.name), item: item);
            saveRows(sync, item, sheetRows(sync, item)..removeWhere((y) => y.scan == x.scan)); // the school's own row takes over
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
            changeSheet(sync, item, x.scan, (y) => y.copy(up: SheetUp.failed, error: why, final_: last, tries: y.tries + 1));
            again |= !last;
          } on FileSystemException {
            changeSheet(sync, item, x.scan, (y) => y.copy(up: SheetUp.failed, error: 'The file is gone from this device · scan again', final_: true));
          } catch (_) {
            changeSheet(sync, item, x.scan, (y) => y.copy(up: SheetUp.failed, error: 'No connection to the school · tries again', tries: y.tries + 1));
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
        final all = s.sync.store.getJson(scanKey(school)) ?? const {};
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

/// File types the school reads.
const scanTypes = ['jpg', 'jpeg', 'png', 'heic', 'webp', 'pdf'];

/// Development: scans in every state (unreadable, waiting, failed, whose-is-it, half a paper, marked)
/// so the list can be checked without files.
void sampleSheets(SchoolCtx s, String item) {
  if (sheetsFor(s, item).isNotEmpty) return;
  final w = workById(s.db, s.access, item);
  final kids = w == null ? const <Pupil>[] : pupils(s.db, s.access, w.stream, allocation: w.allocation, item: w.id);
  final now = DateTime.now().millisecondsSinceEpoch;
  saveSheets(s, item, [
    Sheet('/nowhere/2.jpg', 'IMG_2202.jpg', 12000, now - 50000, 'Too small to read · scan again'),
    Sheet('/nowhere/3.pdf', 'Scan 14 Jan.pdf', 3200000, now - 40000, null),
    Sheet('/nowhere/4.jpg', 'IMG_2204.jpg', 1520000, now - 30000, null, up: SheetUp.failed, error: 'No connection to the school · tries again', tries: 2),
  ]);
  void sheet(int? kid, int? page, int status, {int? problem, bool cuts = true}) => insertRow(s, {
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

void insertRow(SchoolCtx s, Map<String, Object?> row) {
  final keys = row.keys.toList();
  s.db.execute('INSERT INTO sheets (${keys.map((k) => '"$k"').join(', ')}) VALUES (${List.filled(keys.length, '?').join(', ')})', row.values.toList());
}
