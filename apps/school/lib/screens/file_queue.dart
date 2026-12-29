// Photos that belong to a row at the school (a receipt on an expense, evidence on a discipline case). A photo is taken
// or picked, previewed, kept on this device and sent by itself when the school is online: PUT /schools/{id}/files/{path}.
// Each shows Waiting, Sent or Failed with Retry. Same pattern as the scanned sheets: the kv store holds the list.

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:file_picker/file_picker.dart';
import 'package:cunning_document_scanner/cunning_document_scanner.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart' show MissingPluginException;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../api.dart';
import '../data/db.dart' show Watch;
import '../data/ids.dart' show bytesOf;
import '../env.dart';
import '../session.dart';
import '../sync/school.dart';
import '../ui/kit.dart';
import '../ui/photo.dart' show shrinkPhoto;
import '../ui/scope.dart';
import 'classes_ui.dart' show OptionTile;
import 'office_a_common.dart' show waitingIds;

enum FileUp { waiting, uploading, failed }

/// One photo kept on this device until the school has it.
class Queued {
  Queued({required this.path, required this.file, required this.name, this.up = FileUp.waiting, this.error, this.final_ = false, this.tries = 0});

  /// Where it goes at the school, under files/: `expenses/{id}/receipt`, `cases/{id}/evidence/{file}`.
  final String path;
  final String file;
  final String name;
  final FileUp up;
  final String? error;
  final bool final_;
  final int tries;

  Queued copy({FileUp? up, Object? error = _same, bool? final_, int? tries}) =>
      Queued(path: path, file: file, name: name, up: up ?? this.up, error: error == _same ? this.error : error as String?, final_: final_ ?? this.final_, tries: tries ?? this.tries);

  factory Queued.fromJson(Map j) => Queued(
    path: j['path'] as String,
    file: j['file'] as String,
    name: j['name'] as String,
    up: FileUp.values.asNameMap()[j['up']] ?? FileUp.waiting,
    error: j['error'] as String?,
    final_: j['final'] == true,
    tries: (j['tries'] as int?) ?? 0,
  );
  Map<String, Object?> toJson() => {'path': path, 'file': file, 'name': name, 'up': up.name, 'error': error, 'final': final_, 'tries': tries};
}

const _same = Object();
String _key(String school) => 'files:$school';

List<Queued> queuedFor(SchoolSync sync, {String? under}) {
  final all = (sync.store.getJson(_key(sync.id))?['list'] as List?) ?? const [];
  return [for (final j in all) Queued.fromJson(j as Map), ].where((q) => under == null || q.path.startsWith(under)).toList();
}

void _saveAll(SchoolSync sync, List<Queued> list) => sync.store.putJson(_key(sync.id), {'list': [for (final q in list) q.toJson()]});

void _change(SchoolSync sync, String path, Queued Function(Queued) f) {
  final list = queuedFor(sync);
  final i = list.indexWhere((x) => x.path == path);
  if (i < 0) return;
  list[i] = f(list[i]);
  _saveAll(sync, list);
}

String mimeOf(String name) => switch (name.split('.').last.toLowerCase()) {
  'png' => 'image/png',
  'webp' => 'image/webp',
  'heic' => 'image/heic',
  'pdf' => 'application/pdf',
  _ => 'image/jpeg',
};

const _maxBytes = 15 * 1024 * 1024;

/// Keeps a photo on this device and queues it for [path]. The picture is shrunk first.
Future<void> queuePhoto(SchoolSync sync, String path, Uint8List bytes, {String name = 'Photo.png', String? home}) async {
  final dir = Directory('${home ?? session.dir}/files/${sync.id}');
  await dir.create(recursive: true);
  final file = File('${dir.path}/${path.replaceAll('/', '-')}');
  await file.writeAsBytes(bytes);
  final list = queuedFor(sync)..removeWhere((q) => q.path == path);
  _saveAll(sync, [...list, Queued(path: path, file: file.path, name: name)]);
  FileUploads.now(sync);
}

/// Sends the queued photos whenever the school is online; a failed try comes back after a minute.
class FileUploads {
  FileUploads._(this.sync);
  final SchoolSync sync;
  static final _all = <String, FileUploads>{};

  static void watch(SchoolSync sync) {
    final had = _all[sync.id];
    if (had != null && identical(had.sync, sync)) return had.kick();
    had?.sync.removeListener(had.kick);
    final u = _all[sync.id] = FileUploads._(sync);
    sync.addListener(u.kick);
    u.kick();
  }

  static void now(SchoolSync sync) {
    watch(sync);
    _all[sync.id]?.kick();
  }

  bool _busy = false;
  Timer? _retry;

  bool _due(Queued x) => (x.up != FileUp.failed || !x.final_) && !_early(x);

  /// A new student's photo waits until the school has the student: the admission goes first.
  bool _early(Queued x) {
    final student = RegExp(r'^students/([0-9a-f]{24})/photo$').firstMatch(x.path)?[1];
    return student != null && waitingIds(sync.store.db, 'students').contains(student);
  }

  /// An admission the school refused takes its photo with it.
  void _dropLost() {
    for (final x in queuedFor(sync)) {
      final student = RegExp(r'^students/([0-9a-f]{24})/photo$').firstMatch(x.path)?[1];
      if (student == null || _early(x) || sync.db.count('SELECT count(*) FROM students WHERE id = ?', [bytesOf(student)]) > 0) continue;
      _saveAll(sync, queuedFor(sync)..removeWhere((y) => y.path == x.path));
      try {
        File(x.file).deleteSync();
      } catch (_) {}
    }
  }

  void kick() {
    if (_busy || demoMode || !sync.online) return;
    _dropLost();
    if (queuedFor(sync).any(_due)) _run();
  }

  Future<void> _run() async {
    _busy = true;
    var again = false;
    try {
      for (final x in queuedFor(sync).where(_due)) {
        if (!sync.online) return;
        _change(sync, x.path, (y) => y.copy(up: FileUp.uploading, error: null));
        try {
          final f = File(x.file);
          final bytes = await f.readAsBytes();
          if (bytes.length > _maxBytes) {
            _change(sync, x.path, (y) => y.copy(up: FileUp.failed, error: 'Larger than 15 MB. Take it again smaller.', final_: true));
            continue;
          }
          await api.putFile(sync.id, x.path, bytes, mimeOf(x.name));
          _saveAll(sync, queuedFor(sync)..removeWhere((y) => y.path == x.path));
          try {
            await f.delete();
          } catch (_) {}
        } on ApiError catch (e) {
          // 409 file_exists / receipt_exists: the school already has this very file (an answer was lost
          // and this is the retry); nothing more to send, and no failure to show. Any other 409
          // (too_many_files) is a real refusal.
          if (e.status == 409 && (e.code == 'file_exists' || e.code == 'receipt_exists')) {
            _saveAll(sync, queuedFor(sync)..removeWhere((y) => y.path == x.path));
            continue;
          }
          final (why, last) = switch (e.status) {
            403 => ('You may not add this here.', true),
            404 => ('The school does not have this row yet. It tries again.', false),
            409 => ('This case already has 12 files. Remove one first.', true),
            413 => ('Larger than 15 MB. Take it again smaller.', true),
            415 => ('The school takes photos and PDFs only.', true),
            _ => ('The school did not take it (${e.status}). It tries again.', false),
          };
          _change(sync, x.path, (y) => y.copy(up: FileUp.failed, error: why, final_: last, tries: y.tries + 1));
          again |= !last;
        } on FileSystemException {
          _change(sync, x.path, (y) => y.copy(up: FileUp.failed, error: 'The photo is gone from this device. Take it again.', final_: true));
        } catch (_) {
          _change(sync, x.path, (y) => y.copy(up: FileUp.failed, error: 'No connection to the school. It tries again.', tries: y.tries + 1));
          again = true;
        }
      }
    } finally {
      _busy = false;
      // a photo queued while this run was sending the others waits here, not for the next sync event
      if (sync.online && queuedFor(sync).any((x) => x.up == FileUp.waiting && !_early(x))) scheduleMicrotask(kick);
      if (again) {
        _retry?.cancel();
        _retry = Timer(const Duration(minutes: 1), kick);
      }
    }
  }
}

/// Take or pick a photo, show it, and return its bytes when the person keeps it.
Future<Uint8List?> choosePhoto(BuildContext context, {String title = 'Photo'}) async {
  final canTake = !kIsWeb && !demoMode && (Platform.isAndroid || Platform.isIOS);
  var take = false;
  if (canTake) {
    final c = await openSheet<String>(context, title: title, builder: (c) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      OptionTile(title: 'Take', meta: 'Use the camera', on: false, onTap: () => Navigator.of(c).pop('take')),
      OptionTile(title: 'Pick', meta: 'Choose a photo you have', on: false, onTap: () => Navigator.of(c).pop('pick')),
    ]));
    if (c == null) return null;
    take = c == 'take';
  }
  Uint8List? raw;
  try {
    if (take) {
      final r = await CunningDocumentScanner.scanDocuments(noOfPages: 1);
      final path = r?.images.firstOrNull;
      if (path != null) raw = await File(path).readAsBytes();
    } else {
      final r = await FilePicker.platform.pickFiles(dialogTitle: title, type: FileType.image, withData: true);
      final f = r?.files.firstOrNull;
      raw = f?.bytes ?? (f?.path == null ? null : await File(f!.path!).readAsBytes());
    }
  } on MissingPluginException {
    toast('The camera could not open on this device. Pick a photo instead.', bad: true);
  } catch (_) {
    toast('The photo could not be opened on this device.', bad: true);
  }
  if (raw == null) return null;
  Uint8List png;
  try {
    png = await shrinkPhoto(raw, max: 1600);
  } catch (_) {
    toast('That file could not be used as a photo. Try a JPEG or PNG.', bad: true);
    return null;
  }
  if (!context.mounted) return null;
  final keep = await openSheet<bool>(context, title: 'Keep this photo?', builder: (c) => _Preview(png), action: 'Keep', onAction: (c) async => true);
  return keep == true ? png : null;
}

class _Preview extends StatelessWidget {
  const _Preview(this.bytes);
  final Uint8List bytes;
  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(maxHeight: 360),
    child: ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.memory(bytes, fit: BoxFit.contain, errorBuilder: (_, _, _) => const Note('This photo cannot be shown, but it can still be sent.'))),
  );
}

/// The photos waiting under [under] on this device, each with its state; Failed ones have Retry and Remove.
class QueuedPhotos extends StatelessWidget {
  const QueuedPhotos({super.key, required this.under, this.title = 'On this device'});
  final String under;
  final String title;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return Watch<List<Queued>>(
      db: s.sync.store.db,
      tables: const {'kv'},
      query: (_) => queuedFor(s.sync, under: under),
      builder: (context, list) {
        if (list.isEmpty) return const SizedBox.shrink();
        return Group(title: title, top: 18, children: [
          for (final q in list)
            Item(
              icon: switch (q.up) { FileUp.failed => Icons.warning_amber_rounded, _ => Icons.cloud_upload_outlined },
              tint: q.up == FileUp.failed ? Tint.red : Tint.amber,
              title: q.up == FileUp.failed ? 'Failed' : (q.up == FileUp.uploading ? 'Sending' : 'Waiting'),
              meta: q.up == FileUp.failed ? (q.error ?? 'The school did not take it.') : (s.sync.online ? 'Sending to the school' : 'Saved here. It is sent when you are online.'),
              leading: _Thumb(q.file),
              action: q.up == FileUp.failed && !q.final_ ? 'Retry' : null,
              onAction: () {
                _change(s.sync, q.path, (y) => y.copy(up: FileUp.waiting, error: null));
                FileUploads.now(s.sync);
              },
              trailing: q.up == FileUp.failed
                  ? IconButton(
                      tooltip: 'Remove',
                      onPressed: () {
                        _saveAll(s.sync, queuedFor(s.sync)..removeWhere((y) => y.path == q.path));
                        try {
                          File(q.file).deleteSync();
                        } catch (_) {}
                      },
                      icon: const Icon(Icons.close, size: 20),
                    )
                  : null,
            ),
        ]);
      },
    );
  }
}

class _Thumb extends StatelessWidget {
  const _Thumb(this.file);
  final String file;
  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(6),
    child: SizedBox(width: 40, height: 40, child: Image.file(File(file), fit: BoxFit.cover, errorBuilder: (_, _, _) => const Icon(Icons.image_outlined))),
  );
}

/// A photo the school holds (fetched once and kept in memory), shown at a width; tap to see it large.
class SchoolPhoto extends StatefulWidget {
  const SchoolPhoto({super.key, required this.path, this.height = 160});
  final String path;
  final double height;
  @override
  State<SchoolPhoto> createState() => _SchoolPhotoState();
}

final _held = <String, Future<Uint8List?>>{};

class _SchoolPhotoState extends State<SchoolPhoto> {
  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final f = _held.putIfAbsent('${s.id}/${widget.path}', () async {
      if (demoMode) return null;
      try {
        return await api.getFile(s.id, widget.path);
      } catch (_) {
        _held.remove('${s.id}/${widget.path}');
        return null;
      }
    });
    return FutureBuilder<Uint8List?>(
      future: f,
      builder: (context, snap) {
        final b = snap.data;
        if (b == null) {
          return Container(height: widget.height, alignment: Alignment.center, child: Text(snap.connectionState == ConnectionState.done ? 'Not on this device yet. Open it when you are online.' : 'Loading…', textAlign: TextAlign.center));
        }
        return GestureDetector(
          onTap: () => openSheet<void>(context, title: 'Photo', builder: (c) => ConstrainedBox(constraints: const BoxConstraints(maxHeight: 520), child: InteractiveViewer(child: Image.memory(b, fit: BoxFit.contain)))),
          child: ClipRRect(borderRadius: BorderRadius.circular(8), child: SizedBox(height: widget.height, width: double.infinity, child: Image.memory(b, fit: BoxFit.cover, errorBuilder: (_, _, _) => const Center(child: Icon(Icons.image_outlined))))),
        );
      },
    );
  }
}
