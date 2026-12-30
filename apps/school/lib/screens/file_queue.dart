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
import '../data/user_store.dart' show UserStore;
import '../data/ids.dart' show bytesOf;
import '../env.dart';
import '../session.dart';
import '../sync/school.dart';
import '../ui/kit.dart';
import '../ui/photo.dart' show shrinkPhoto, keepMyPhoto, forgetMyPhotos;
import '../ui/scope.dart';
import 'classes_ui.dart' show OptionTile;
import 'office_a_common.dart' show waitingIds;

enum FileUp { waiting, uploading, failed }

/// One photo, or one removal of a photo, kept on this device until the school has it.
class Queued {
  Queued({
    required this.path,
    required this.file,
    required this.name,
    this.up = FileUp.waiting,
    this.error,
    this.final_ = false,
    this.tries = 0,
    this.remove = false,
    this.v = 0,
    this.at = 0,
  });

  /// Where it goes at the school, under files/: `expenses/{id}/receipt`, `cases/{id}/evidence/{file}`, `students/{id}/photo`.
  /// `account/photo` is a person's own photo: it belongs to their account, not to a school.
  final String path;
  final String file;
  final String name;
  final FileUp up;
  final String? error;
  final bool final_;
  final int tries;

  /// A removal (DELETE) instead of a picture to send.
  final bool remove;

  /// Which version of this path this is: a newer one replaces it, and whatever finished for an older one never clears the newer.
  final int v;

  /// Not to be tried again before this time (Unix ms).
  final int at;

  Queued copy({FileUp? up, Object? error = _same, bool? final_, int? tries, int? at}) =>
      Queued(path: path, file: file, name: name, up: up ?? this.up, error: error == _same ? this.error : error as String?, final_: final_ ?? this.final_, tries: tries ?? this.tries, remove: remove, v: v, at: at ?? this.at);

  factory Queued.fromJson(Map j) => Queued(
    path: j['path'] as String,
    file: j['file'] as String,
    name: j['name'] as String,
    up: FileUp.values.asNameMap()[j['up']] ?? FileUp.waiting,
    error: j['error'] as String?,
    final_: j['final'] == true,
    tries: (j['tries'] as int?) ?? 0,
    remove: j['remove'] == true,
    v: (j['v'] as int?) ?? 0,
    at: (j['at'] as int?) ?? 0,
  );
  Map<String, Object?> toJson() => {'path': path, 'file': file, 'name': name, 'up': up.name, 'error': error, 'final': final_, 'tries': tries, 'remove': remove, 'v': v, 'at': at};
}

const _same = Object();
const _me = 'me';
String _key(String owner) => 'files:$owner';

/// Heard by every picture that may be a waiting one (a face, a card): it changes whenever the queue does.
final queueChanged = ValueNotifier<int>(0);

String _ownerOf(SchoolSync sync, String path) => path.startsWith('account/') ? _me : sync.id;

List<Queued> _listIn(UserStore store, String owner) {
  final all = (store.getJson(_key(owner))?['list'] as List?) ?? const [];
  return [for (final j in all) Queued.fromJson(j as Map)];
}

/// Where a queue is kept: the person's own photo in the user file (which is also every school's store on a device), a school's in its store.
UserStore _storeFor(SchoolSync sync, String owner) {
  if (owner == _me) {
    try {
      return session.user;
    } on Error {
      // no session (a test): the school's store is the same file on a device
    }
  }
  return sync.store;
}

List<Queued> _list(SchoolSync sync, String owner) => _listIn(_storeFor(sync, owner), owner);

void _write(UserStore store, String owner, List<Queued> list) {
  store.putJson(_key(owner), {'list': [for (final q in list) q.toJson()]});
  queueChanged.value++;
}

/// What is waiting for this school (and for the signed-in person's own photo), oldest first, under a path when given.
List<Queued> queuedFor(SchoolSync sync, {String? under}) => [..._list(sync, sync.id), ..._list(sync, _me)].where((q) => under == null || q.path.startsWith(under)).toList();

/// The waiting entry for exactly this path, or null.
Queued? pendingFor(SchoolSync sync, String path) {
  for (final q in _list(sync, _ownerOf(sync, path))) {
    if (q.path == path) return q;
  }
  return null;
}

/// How many pictures and removals still wait: for this school, and for the person's own photo.
int waitingFiles(SchoolSync sync, {bool mine = true}) => _list(sync, sync.id).length + (mine ? _list(sync, _me).length : 0);

void _saveAll(SchoolSync sync, List<Queued> list) {
  for (final owner in {sync.id, _me}) {
    _write(_storeFor(sync, owner), owner, [for (final q in list) if (_ownerOf(sync, q.path) == owner) q]);
  }
}

void _forget(Queued q) {
  if (q.file.isEmpty) return;
  try {
    File(q.file).deleteSync();
  } catch (_) {}
}

/// Changes one entry, only while it is still this version of the path.
void _change(SchoolSync sync, Queued x, Queued Function(Queued) f) {
  final list = queuedFor(sync);
  final i = list.indexWhere((y) => y.path == x.path && y.v == x.v);
  if (i < 0) return;
  list[i] = f(list[i]);
  _saveAll(sync, list);
}

/// Takes one version of a path out of the queue (a newer one stays).
void _done(SchoolSync sync, Queued x) {
  final list = queuedFor(sync);
  final i = list.indexWhere((y) => y.path == x.path && y.v == x.v);
  if (i >= 0) list.removeAt(i);
  _saveAll(sync, list);
  if (!list.any((y) => y.file == x.file)) _forget(x);
}

String mimeOf(String name) => switch (name.split('.').last.toLowerCase()) {
  'png' => 'image/png',
  'webp' => 'image/webp',
  'heic' => 'image/heic',
  'pdf' => 'application/pdf',
  _ => 'image/jpeg',
};

const _maxBytes = 15 * 1024 * 1024;
int _clock = 0;

/// A version number that is always larger than the last one.
int _nextV() {
  final n = DateTime.now().microsecondsSinceEpoch;
  _clock = n > _clock ? n : _clock + 1;
  return _clock;
}

/// What the school was last sent for a path and the stamp it had then, kept until the school's own stamp changes, so a picture just sent
/// never goes back to the old one while the answer travels.
final _sent = <String, (Uint8List, int?)>{};

/// The picture just sent for [path], while the row's stamp is still [stamp]; null otherwise.
Uint8List? sentFor(String school, String path, int? stamp) {
  final r = _sent['$school/$path'];
  if (r == null) return null;
  if (r.$2 != stamp) {
    _sent.remove('$school/$path');
    return null;
  }
  return r.$1;
}

/// Keeps a photo on this device and queues it for [path]; a newer photo for the same path replaces the one waiting. The picture is shrunk first.
Future<void> queuePhoto(SchoolSync sync, String path, Uint8List bytes, {String name = 'Photo.png', String? home}) async {
  final v = _nextV();
  final dir = Directory('${home ?? session.dir}/files/${sync.id}');
  await dir.create(recursive: true);
  final file = File('${dir.path}/${path.replaceAll('/', '-')}-$v');
  await file.writeAsBytes(bytes, flush: true);
  final list = queuedFor(sync);
  final old = list.where((q) => q.path == path).toList();
  list.removeWhere((q) => q.path == path);
  _saveAll(sync, [...list, Queued(path: path, file: file.path, name: name, v: v)]);
  for (final o in old) {
    if (o.up != FileUp.uploading) _forget(o);
  }
  FileUploads.now(sync);
}

/// Takes a photo away. A photo that is only waiting here is simply cancelled; one the school has (or is being sent now) is removed there when
/// there is a connection, and meanwhile nobody sees it on this device.
Future<void> queueRemoval(SchoolSync sync, String path, {required bool onServer}) async {
  final list = queuedFor(sync);
  final old = list.where((q) => q.path == path).toList();
  final sending = old.any((q) => q.up == FileUp.uploading);
  list.removeWhere((q) => q.path == path);
  _sent.remove('${sync.id}/$path');
  _saveAll(sync, [...list, if (onServer || sending) Queued(path: path, file: '', name: 'Removal', remove: true, v: _nextV())]);
  for (final o in old) {
    if (o.up != FileUp.uploading) _forget(o);
  }
  if (onServer || sending) FileUploads.now(sync);
}

/// What this device shows for a student's photo when one waits or was just sent: (true, bytes) a picture, (true, null) it is being removed,
/// (false, null) nothing of ours: the school's own photo is shown.
Future<(bool, Uint8List?)> ownStudentPhoto(SchoolSync sync, String student) async {
  final path = 'students/$student/photo';
  final q = pendingFor(sync, path);
  if (q != null) {
    if (q.remove) return (true, null);
    try {
      return (true, await File(q.file).readAsBytes());
    } catch (_) {
      return (false, null);
    }
  }
  final sent = sentFor(sync.id, path, sync.db.value('SELECT photo FROM students WHERE id = ?', [bytesOf(student)]) as int?);
  return sent == null ? (false, null) : (true, sent);
}

/// The signed-in person's own photo waiting to be sent or removed, or null.
Queued? pendingMine() {
  for (final q in _listIn(session.user, _me)) {
    if (q.path == 'account/photo') return q;
  }
  return null;
}

/// Keeps the person's own photo on this device and sends it when a school is online (it belongs to the account, not to a school).
Future<void> queueMyPhoto(Uint8List bytes, {String? home}) async {
  final v = _nextV();
  final dir = Directory('${home ?? session.dir}/files/me');
  await dir.create(recursive: true);
  final file = File('${dir.path}/account-photo-$v');
  await file.writeAsBytes(bytes, flush: true);
  final old = pendingMine();
  _write(session.user, _me, [Queued(path: 'account/photo', file: file.path, name: 'Photo.png', v: v)]);
  if (old != null && old.up != FileUp.uploading) _forget(old);
  FileUploads.kickAll();
}

/// Takes the person's own photo away (a photo only waiting here is simply cancelled).
void queueMyRemoval({required bool onServer}) {
  final old = pendingMine();
  final sending = old?.up == FileUp.uploading;
  _write(session.user, _me, [if (onServer || sending) Queued(path: 'account/photo', file: '', name: 'Removal', remove: true, v: _nextV())]);
  if (old != null && old.up != FileUp.uploading) _forget(old);
  if (onServer || sending) FileUploads.kickAll();
}

/// How many photos and removals wait on this device, for every school and for the person's own photo.
int waitingEverywhere(UserStore store) {
  var n = 0;
  for (final e in store.jsonWith('files:').values) {
    n += ((e['list'] as List?) ?? const []).length;
  }
  return n;
}

/// Gives the waiting photos a few seconds to go (before signing out), when a school is online.
Future<void> flushFiles(UserStore store, Duration max) async {
  FileUploads.kickAll();
  final end = DateTime.now().add(max);
  while (waitingEverywhere(store) > 0 && DateTime.now().isBefore(end) && FileUploads._all.values.any((u) => u.sync.online)) {
    await Future<void>.delayed(const Duration(milliseconds: 250));
  }
}

/// Sends the queued photos whenever the school is online; a failed try comes back after a minute.
class FileUploads {
  FileUploads._(this.sync);
  final SchoolSync sync;
  static final _all = <String, FileUploads>{};
  static bool _meBusy = false;

  static void watch(SchoolSync sync) {
    final had = _all[sync.id];
    if (had != null && identical(had.sync, sync)) return had.kick();
    had?.sync.removeListener(had.kick);
    final u = _all[sync.id] = FileUploads._(sync);
    sync.addListener(u.kick);
    u.kick();
  }

  /// Every open school looks again (the person's own photo is sent by whichever school is online).
  static void kickAll() {
    for (final u in _all.values.toList()) {
      u.kick();
    }
  }

  static void now(SchoolSync sync) {
    watch(sync);
    _all[sync.id]?.kick();
  }

  bool _busy = false;
  Timer? _retry;

  bool _due(Queued x) => (x.up != FileUp.failed || !x.final_) && x.at <= DateTime.now().millisecondsSinceEpoch && !_early(x) && !(x.path.startsWith('account/') && _meBusy);

  static final _studentPhoto = RegExp(r'^students/([0-9a-f]{24})/photo$');
  static final _noticeFile = RegExp(r'^notices/([0-9a-f]{24})/[0-9a-f]{24}$');

  /// The row a path hangs on: (table, id), or null.
  (String, String)? _row(String path) {
    final s = _studentPhoto.firstMatch(path)?[1];
    if (s != null) return ('students', s);
    final n = _noticeFile.firstMatch(path)?[1];
    return n == null ? null : ('notices', n);
  }

  /// A new student's photo (or a new notice's file) waits until the school has the row: the admission or the draft goes first.
  bool _early(Queued x) {
    final r = _row(x.path);
    return r != null && waitingIds(sync.db, r.$1).contains(r.$2);
  }

  /// An admission or a draft the school refused takes its photo or files with it.
  void _dropLost() {
    for (final x in queuedFor(sync)) {
      final r = _row(x.path);
      if (r == null || _early(x) || sync.db.count('SELECT count(*) FROM ${r.$1} WHERE id = ?', [bytesOf(r.$2)]) > 0) continue;
      _done(sync, x);
    }
  }

  void kick() {
    if (_busy || demoMode || !sync.online) return;
    _dropLost();
    if (queuedFor(sync).any(_due)) {
      _run();
    } else {
      _later();
    }
  }

  /// Wakes up when the first entry that has to wait is due.
  void _later() {
    final waits = [for (final x in queuedFor(sync)) if (x.up == FileUp.failed && !x.final_) x.at];
    if (waits.isEmpty) return;
    final ms = (waits.reduce((a, b) => a < b ? a : b) - DateTime.now().millisecondsSinceEpoch).clamp(1000, 600000);
    _retry?.cancel();
    _retry = Timer(Duration(milliseconds: ms), kick);
  }

  Future<void> _run() async {
    _busy = true;
    try {
      for (final x in queuedFor(sync).where(_due)) {
        if (!sync.online) return;
        final mine = x.path.startsWith('account/');
        if (mine && _meBusy) continue;
        if (mine) _meBusy = true;
        _change(sync, x, (y) => y.copy(up: FileUp.uploading, error: null));
        try {
          await _send(x);
          _done(sync, x);
        } on ApiError catch (e) {
          // 409 file_exists / receipt_exists: the school already has this very file (an answer was lost
          // and this is the retry); nothing more to send, and no failure to show. Any other 409
          // (too_many_files) is a real refusal. A removal of something already gone is done.
          if ((e.status == 409 && (e.code == 'file_exists' || e.code == 'receipt_exists')) || (x.remove && e.status == 404)) {
            _done(sync, x);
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
          _fail(x, why, last);
        } on _TooBig {
          _fail(x, 'Larger than 15 MB. Take it again smaller.', true);
        } on FileSystemException {
          _fail(x, 'The photo is gone from this device. Take it again.', true);
        } catch (_) {
          _fail(x, 'No connection to the school. It tries again.', false);
        } finally {
          if (mine) _meBusy = false;
        }
      }
    } finally {
      _busy = false;
      // a photo queued while this run was sending the others waits here, not for the next sync event
      if (sync.online && queuedFor(sync).any((x) => x.up == FileUp.waiting && _due(x))) {
        scheduleMicrotask(kick);
      } else {
        _later();
      }
    }
  }

  void _fail(Queued x, String why, bool last) => _change(
    sync,
    x,
    (y) => y.copy(up: FileUp.failed, error: why, final_: last, tries: y.tries + 1, at: DateTime.now().millisecondsSinceEpoch + const Duration(minutes: 1).inMilliseconds),
  );

  /// The one request this entry stands for.
  Future<void> _send(Queued x) async {
    final student = _studentPhoto.firstMatch(x.path)?[1];
    if (x.remove) {
      if (x.path == 'account/photo') {
        await api.deletePhoto();
        if (queuedFor(sync).any((y) => y.path == x.path && y.v > x.v)) return;
        session.setAccount({'photo': null});
        forgetMyPhotos();
      } else if (student != null) {
        await api.deleteStudentPhoto(sync.id, student);
      } else {
        throw ApiError(0, 'bad_path', 'Nothing can be removed here.');
      }
      return;
    }
    final bytes = await File(x.file).readAsBytes();
    if (bytes.length > _maxBytes) throw _TooBig();
    if (x.path == 'account/photo') {
      final r = await api.uploadPhoto(bytes, mimeOf(x.name));
      final stamp = r['photo'];
      if (stamp is int && !queuedFor(sync).any((y) => y.path == x.path && y.v > x.v)) await keepMyPhoto(stamp, bytes);
      return;
    }
    await api.putFile(sync.id, x.path, bytes, mimeOf(x.name));
    if (student != null) _sent['${sync.id}/${x.path}'] = (bytes, sync.db.value('SELECT photo FROM students WHERE id = ?', [bytesOf(student)]) as int?);
  }
}

class _TooBig implements Exception {}

/// Take or pick a photo, show it, and return its bytes when the person keeps it.
Future<Uint8List?> choosePhoto(BuildContext context, {String title = 'Photo', int max = 1600}) async {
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
    png = await shrinkPhoto(raw, max: max);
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

/// The photos waiting under [under] on this device, each with its state; Failed ones have Retry and Discard.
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
              icon: switch (q.up) { FileUp.failed => Icons.warning_amber_rounded, _ => q.remove ? LucideIcons.imageOff : Icons.cloud_upload_outlined },
              tint: q.up == FileUp.failed ? Tint.red : Tint.amber,
              title: q.up == FileUp.failed ? 'Failed' : (q.up == FileUp.uploading ? 'Sending' : 'Waiting'),
              meta: q.up == FileUp.failed
                  ? (q.error ?? 'The school did not take it.')
                  : q.remove
                  ? (s.sync.online ? 'Removing the photo at the school' : 'The photo is removed when you are online.')
                  : (s.sync.online ? 'Sending to the school' : 'Saved here. It is sent when you are online.'),
              leading: q.remove ? const Icon(LucideIcons.imageOff, size: 22) : _Thumb(q.file),
              action: q.up == FileUp.failed && !q.final_ ? 'Retry' : null,
              onAction: () {
                _change(s.sync, q, (y) => y.copy(up: FileUp.waiting, error: null, at: 0));
                FileUploads.now(s.sync);
              },
              trailing: q.up == FileUp.failed
                  ? Tip(icon: Icons.close, label: 'Discard', size: 16, onPressed: () => _done(s.sync, q))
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
