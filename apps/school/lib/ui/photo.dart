// Student photos. The file lives at the school (GET/PUT/DELETE /schools/{id}/files/students/{s}/photo);
// students.photo is the upload time and changes on every device when someone uploads, so the photo is
// cached on disk as photos/<school>/<student>-<stamp> and fetched again only when the stamp changes.
// Photos can be added, changed and removed with no connection: the picture is shrunk to at most 720 px, kept on the
// device (screens/file_queue.dart), shown at once everywhere, and sent by itself when the school is online. Until then the
// waiting picture wins over the school's; once sent, it stays until the school's own stamp changes.
//
// Made-up people of a Test school have a drawn portrait instead: the school answers an SVG where no photo was put there (a student by the
// same route and stamp as a photo, staff, teachers and guardians by users/{id}/photo, which only a Test school answers). The SVG is turned into
// a PNG once, here, and that is what is kept on the device and handed on, so lists, pages, id cards on screen and in the PDF all treat it as the
// photo it stands in for.

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:file_picker/file_picker.dart';
import 'package:flutter_svg/flutter_svg.dart' show SvgBytesLoader, vg;
import 'package:material_ui/material_ui.dart' hide Icons;

import '../api.dart';
import '../data/ids.dart';
import '../env.dart';
import '../session.dart';
import '../screens/file_queue.dart' show choosePhoto, pendingFor, pendingMine, queueChanged, queueMyPhoto, queueMyRemoval, queuePhoto, queueRemoval, sentFor, Queued;
import 'kit.dart';
import 'scope.dart';

final _cache = <String, Future<Uint8List?>>{};

/// Is this the SVG of a drawn portrait (and not a photo)?
bool looksLikeSvg(Uint8List b) {
  final head = String.fromCharCodes(b.length > 400 ? b.sublist(0, 400) : b).trimLeft();
  return head.startsWith('<svg') || (head.startsWith('<?xml') && head.contains('<svg'));
}

/// The last part of a path, whichever way it is written (a Windows path uses a backslash, others a slash).
String fileNameOf(String path) => path.split(RegExp(r'[\\/]')).last;

/// What is kept in [file]: a picture as it is; a drawing (an older app kept the SVG itself as the photo) is turned into a picture and kept again.
/// Null when the file holds a drawing that cannot be drawn: it is taken away and the picture is asked for again.
Future<Uint8List?> _kept(File file) async {
  final bytes = await file.readAsBytes();
  if (!looksLikeSvg(bytes)) return bytes;
  final png = await _shown(bytes);
  if (png == null) {
    try {
      await file.delete();
    } catch (_) {}
    return null;
  }
  await file.writeAsBytes(png);
  return png;
}

/// Three pictures at a time, the newest asked for first: a list of hundreds scrolls past many rows, and what is on the screen now comes before
/// what was on it a moment ago (which is still fetched, and kept, afterwards).
int _busy = 0;
final _waiting = <Completer<void>>[];
Future<T> _atATime<T>(Future<T> Function() job) async {
  if (_busy >= 3) {
    final turn = Completer<void>();
    _waiting.add(turn);
    await turn.future;
  } else {
    _busy++;
  }
  try {
    return await job();
  } finally {
    if (_waiting.isEmpty) {
      _busy--;
    } else {
      _waiting.removeLast().complete();
    }
  }
}

/// A drawn portrait (SVG) as a PNG [width] px wide, as high as the drawing is: the shape a photo has, so it can be kept and shown as one.
Future<Uint8List> portraitPng(Uint8List svg, {int width = 320}) async {
  final info = await vg.loadPicture(SvgBytesLoader(svg), null);
  try {
    final scale = width / info.size.width, high = (info.size.height * scale).round();
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder)
      ..scale(scale)
      ..drawPicture(info.picture);
    final image = await recorder.endRecording().toImage(width, high);
    final out = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return out!.buffer.asUint8List();
  } finally {
    info.picture.dispose();
  }
}

/// What the school sent as a picture, as bytes the app can show anywhere: a drawing is turned into a PNG, a photo is left as it is. Null when a drawing cannot be drawn.
Future<Uint8List?> _shown(Uint8List bytes) async {
  if (!looksLikeSvg(bytes)) return bytes;
  try {
    return await portraitPng(bytes);
  } catch (_) {
    return null;
  }
}

/// Pixels to decode a picture shown [size] wide with: enough for the screen, not the whole picture (a list of hundreds scrolls on this).
int _decodeAt(BuildContext context, double size) => (size * (MediaQuery.maybeDevicePixelRatioOf(context) ?? 2)).ceil().clamp(48, 720);

Future<Uint8List?> _photo(String school, String student, int stamp) => _cache.putIfAbsent('$student-$stamp', () async {
  final dir = Directory('${session.dir}/photos/$school');
  final file = File('${dir.path}/$student-$stamp');
  if (await file.exists()) {
    final kept = await _kept(file);
    if (kept != null) return kept;
  }
  if (demoMode) return null;
  try {
    // a drawing that cannot be drawn is a picture that is not there: initials, and no asking again until the stamp changes
    final bytes = await _atATime(() async => _shown(await api.studentPhoto(school, student)));
    if (bytes == null) return null;
    await dir.create(recursive: true);
    await for (final old in dir.list()) {
      if (fileNameOf(old.path).startsWith('$student-')) await old.delete();
    }
    await file.writeAsBytes(bytes);
    return bytes;
  } catch (_) {
    _cache.remove('$student-$stamp');
    return null;
  }
});

/// The bytes of a student's photo (from this device, or fetched once and kept), or null when there is none or it cannot be had offline.
Future<Uint8List?> studentPhotoBytes(String school, String student, int stamp) => _photo(school, student, stamp);

/// A student's photo, or their initials until there is one (or while offline with none cached). A photo waiting on this device shows at once.
class StudentPhoto extends StatelessWidget {
  const StudentPhoto({super.key, required this.student, required this.name, this.size = 40, this.stamp});
  final String student;
  final String name;
  final double size;

  /// students.photo; read from the school's data when not given.
  final int? stamp;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final st = stamp ?? s.db.value('SELECT photo FROM students WHERE id = ?', [bytesOf(student)]) as int?;
    return ValueListenableBuilder<int>(
      valueListenable: queueChanged,
      builder: (context, _, _) {
        final path = 'students/$student/photo';
        final waiting = pendingFor(s.sync, path);
        if (waiting != null) return _waiting(waiting);
        final sent = sentFor(s.id, path, st);
        if (sent != null) return ClipOval(child: Image.memory(sent, width: size, height: size, fit: BoxFit.cover, cacheWidth: _decodeAt(context, size), gaplessPlayback: true, errorBuilder: (_, _, _) => Face(name, size: size)));
        if (st == null) return Face(name, size: size);
        return FutureBuilder<Uint8List?>(
          future: _photo(s.id, student, st),
          builder: (context, snap) => snap.data == null
              ? Face(name, size: size)
              : ClipOval(child: Image.memory(snap.data!, width: size, height: size, fit: BoxFit.cover, cacheWidth: _decodeAt(context, size), errorBuilder: (_, _, _) => Face(name, size: size))),
        );
      },
    );
  }

  Widget _waiting(Queued q) => q.remove
      ? Face(name, size: size)
      : ClipOval(child: Image.file(File(q.file), width: size, height: size, fit: BoxFit.cover, gaplessPlayback: true, errorBuilder: (_, _, _) => Face(name, size: size)));
}

/// Shrinks a picture to at most [max] px on its long side, as PNG.
Future<Uint8List> shrinkPhoto(Uint8List bytes, {int max = 720}) async {
  final probe = await ui.instantiateImageCodec(bytes);
  final first = (await probe.getNextFrame()).image;
  final w = first.width, h = first.height;
  first.dispose();
  if (w <= max && h <= max) {
    final f = await (await ui.instantiateImageCodec(bytes)).getNextFrame();
    final out = await f.image.toByteData(format: ui.ImageByteFormat.png);
    return out!.buffer.asUint8List();
  }
  final codec = await ui.instantiateImageCodec(bytes, targetWidth: w >= h ? max : null, targetHeight: h > w ? max : null);
  final img = (await codec.getNextFrame()).image;
  final out = await img.toByteData(format: ui.ImageByteFormat.png);
  img.dispose();
  return out!.buffer.asUint8List();
}

/// Picks a picture and shrinks it, for someone who is not at the school yet; null when none was chosen.
Future<Uint8List?> pickPortrait() async {
  final FilePickerResult? r;
  try {
    r = await FilePicker.platform.pickFiles(dialogTitle: 'Photo of the student', type: FileType.image, withData: true);
  } catch (_) {
    toast('The file picker could not open on this device.', bad: true);
    return null;
  }
  final f = r?.files.firstOrNull;
  if (f == null) return null;
  try {
    return await shrinkPhoto(f.bytes ?? await File(f.path!).readAsBytes());
  } catch (_) {
    toast('That file could not be used as a photo. Try a JPEG or PNG.', bad: true);
    return null;
  }
}

/// Takes or picks a picture, shrinks it and keeps it as the student's photo: shown at once, sent when the school is online. True when kept.
Future<bool> changeStudentPhoto(BuildContext context, {required String student, required String name}) async {
  final s = School.of(context);
  final png = await choosePhoto(context, title: 'Photo of $name', max: 720);
  if (png == null) return false;
  await queuePhoto(s.sync, 'students/$student/photo', png);
  done('Photo of $name saved.', offline: !s.sync.online);
  return true;
}

/// Whether the school has (or was just sent) a photo of this student.
bool studentPhotoAtSchool(SchoolCtx s, String student) {
  final st = s.db.value('SELECT photo FROM students WHERE id = ?', [bytesOf(student)]) as int?;
  return st != null || sentFor(s.id, 'students/$student/photo', st) != null;
}

Future<void> removeStudentPhoto(BuildContext context, {required String student, required String name}) async {
  final s = School.of(context);
  final ok = await confirm(context, title: 'Remove $name\'s photo?', body: 'Their initials show instead, on every device.', yes: 'Remove', danger: true);
  if (!ok) return;
  await queueRemoval(s.sync, 'students/$student/photo', onServer: studentPhotoAtSchool(s, student));
  done('Photo removed.', offline: !s.sync.online);
}

// Your own photo. The System keeps it (PUT/DELETE /account/photo, GET /users/{id}/photo) and
// account.photo is its upload time; it is cached on disk as photos/me-<stamp> so it shows offline.

final _mine = <int, Future<Uint8List?>>{};

Future<Uint8List?> _myPhoto(String id, int stamp) => _mine.putIfAbsent(stamp, () async {
  final dir = Directory('${session.dir}/photos');
  final file = File('${dir.path}/me-$stamp');
  if (await file.exists()) {
    final kept = await _kept(file);
    if (kept != null) return kept;
  }
  if (demoMode) return null;
  try {
    final bytes = await api.photo(id);
    await dir.create(recursive: true);
    await for (final old in dir.list()) {
      if (fileNameOf(old.path).startsWith('me-')) await old.delete();
    }
    await file.writeAsBytes(bytes);
    return bytes;
  } catch (_) {
    _mine.remove(stamp);
    return null;
  }
});

/// The signed-in person's photo, or their initials.
class MyPhoto extends StatelessWidget {
  const MyPhoto({super.key, this.size = 40});
  final double size;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: session,
    builder: (context, _) {
      final a = session.account;
      final name = a.str('name').isEmpty ? '?' : a.str('name');
      final stamp = a['photo'] as int?;
      final face = Initials(name: name, size: size);
      return ValueListenableBuilder<int>(
        valueListenable: queueChanged,
        builder: (context, _, _) {
          final q = pendingMine();
          if (q != null) {
            return q.remove ? face : ClipOval(child: Image.file(File(q.file), width: size, height: size, fit: BoxFit.cover, gaplessPlayback: true, errorBuilder: (_, _, _) => face));
          }
          if (stamp == null) return face;
          return FutureBuilder<Uint8List?>(
            future: _myPhoto(a.str('id'), stamp),
            builder: (context, snap) => snap.data == null
                ? face
                : ClipOval(child: Image.memory(snap.data!, width: size, height: size, fit: BoxFit.cover, gaplessPlayback: true, errorBuilder: (_, _, _) => face)),
          );
        },
      );
    },
  );
}

/// Takes or picks a picture, shrinks it and keeps it as your photo: shown at once, sent when you are online. True when kept.
Future<bool> changeMyPhoto(BuildContext context) async {
  final png = await choosePhoto(context, title: 'Your photo', max: 512);
  if (png == null) return false;
  return saveMyPhoto(png);
}

/// Keeps [png] as your photo on this device; it is sent when a school is online.
Future<bool> saveMyPhoto(Uint8List png) async {
  await queueMyPhoto(png);
  done('Photo saved.', offline: session.offline);
  return true;
}

/// A photo that was sent: the account's new stamp, with a copy on this device.
Future<void> keepMyPhoto(int stamp, Uint8List png) async {
  final dir = Directory('${session.dir}/photos');
  await dir.create(recursive: true);
  await File('${dir.path}/me-$stamp').writeAsBytes(png);
  _mine[stamp] = Future.value(png);
  session.setAccount({'photo': stamp});
}

void forgetMyPhotos() => _mine.clear();

Future<bool> removeMyPhoto(BuildContext context) async {
  final ok = await confirm(context, title: 'Remove your photo?', body: 'Your initials show instead.', yes: 'Remove', danger: true);
  if (!ok) return false;
  queueMyRemoval(onServer: session.account['photo'] != null);
  done('Photo removed.', offline: session.offline);
  return true;
}


final _scans = <String, Future<Uint8List?>>{};

/// A scanned page (sheets.id, results.scan) or one answer cut from it ("sheet/n", answers.cuts), kept on the device once fetched (scans do not change).
Future<Uint8List?> scanBytes(String school, String scan) => _scans.putIfAbsent(scan, () async {
  final file = File('${session.dir}/scans/$school/${scan.replaceAll('/', '-')}');
  if (await file.exists()) return file.readAsBytes();
  if (demoMode) return null;
  try {
    final bytes = await api.scan(school, scan);
    await file.parent.create(recursive: true);
    await file.writeAsBytes(bytes);
    return bytes;
  } catch (_) {
    _scans.remove(scan);
    return null;
  }
});

/// The scanned paper behind a result: a thumbnail that opens full screen with zoom.
class ScanView extends StatelessWidget {
  const ScanView({super.key, required this.scan, this.height = 220, this.title = 'Scanned paper'});
  final String scan;
  final String title;
  /// Null shows the whole picture at its own shape.
  final double? height;
  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return FutureBuilder<Uint8List?>(
      future: scanBytes(s.id, scan),
      builder: (context, snap) {
        final b = snap.data;
        Widget box(Widget child, {bool picture = false}) => Container(
          height: height ?? (picture ? null : 160),
          alignment: Alignment.center,
          decoration: BoxDecoration(color: Ex.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: kCardBorder)),
          clipBehavior: Clip.antiAlias,
          child: child,
        );
        if (snap.connectionState != ConnectionState.done) return box(const SizedBox(width: 22, height: 22, child: ExSpinner(strokeWidth: 2)));
        final pdf = b != null && b.length > 4 && b[0] == 0x25 && b[1] == 0x50 && b[2] == 0x44 && b[3] == 0x46;
        if (b == null || pdf) {
          return box(Padding(
            padding: const EdgeInsets.all(16),
            child: Text(b == null ? 'The scan shows here when you are online.' : 'This paper was scanned as a PDF. Ask the teacher for a printed copy.', textAlign: TextAlign.center, style: Ex.text(size: 13.5, color: kMuted)),
          ));
        }
        return InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => Navigator.of(context, rootNavigator: true).push(MaterialPageRoute<void>(
            builder: (_) => Scaffold(
              backgroundColor: Colors.black,
              appBar: AppBar(backgroundColor: Colors.black, foregroundColor: Colors.white, leading: const CloseButton(), title: Text(title)),
              body: InteractiveViewer(maxScale: 5, child: Center(child: Image.memory(b))),
            ),
          )),
          child: box(picture: true, Image.memory(b, fit: height == null ? BoxFit.fitWidth : BoxFit.cover, alignment: Alignment.topCenter, width: double.infinity, errorBuilder: (_, _, _) => Text('This scan could not be shown.', style: Ex.text(size: 13.5, color: kMuted)))),
        );
      },
    );
  }
}

// Another person's photo (a colleague on a list): the System serves GET /users/{id}/photo; `users.photo` is its upload time, so it is
// cached on disk as photos/people/<user>-<stamp> and fetched again only when the stamp changes. Offline with none cached: their initials.

final _people = <String, Future<Uint8List?>>{};

Future<Uint8List?> _person(String user, int stamp) => _people.putIfAbsent('$user-$stamp', () async {
  final dir = Directory('${session.dir}/photos/people');
  final file = File('${dir.path}/$user-$stamp');
  if (await file.exists()) {
    final kept = await _kept(file);
    if (kept != null) return kept;
  }
  if (demoMode) return null;
  try {
    final bytes = await api.photo(user);
    await dir.create(recursive: true);
    await for (final old in dir.list()) {
      if (fileNameOf(old.path).startsWith('$user-')) await old.delete();
    }
    await file.writeAsBytes(bytes);
    return bytes;
  } catch (_) {
    _people.remove('$user-$stamp');
    return null;
  }
});

// A made-up person of a Test school (staff, teacher, guardian) has no account on the platform: the school draws them (GET users/{id}/photo, only a
// Test school answers) and the picture is kept on the device as photos/people/drawn-<school>-<user>. Only asked for in a Test school, and not for
// anyone whose number is a real one; a 404 (a real person with no photo) is remembered for the session so it is not asked again.

final _drawn = <String, Future<Uint8List?>>{};

/// Forget what this session has already fetched or been told (tests start each case from nothing).
@visibleForTesting
void forgetPictures() {
  _cache.clear();
  _people.clear();
  _drawn.clear();
  _mine.clear();
}
final _madeUp = RegExp(r'^\+999\d{8}$');

Future<Uint8List?> _drawnPerson(String school, String user) => _drawn.putIfAbsent('${session.myId}/$school/$user', () async {
  final dir = Directory('${session.dir}/photos/people');
  final file = File('${dir.path}/drawn-$school-$user');
  if (await file.exists()) {
    final kept = await _kept(file);
    if (kept != null) return kept;
  }
  if (demoMode) return null;
  try {
    final bytes = await _atATime(() async => _shown(await api.getFile(school, 'users/$user/photo')));
    if (bytes == null) return null;
    await dir.create(recursive: true);
    await file.writeAsBytes(bytes);
    return bytes;
  } on ApiError catch (e) {
    // not a made-up person (or not ours to see): nothing to show, and nothing to ask again this session; anything else may be a bad connection
    if (e.status != 404 && e.status != 403) _drawn.remove('${session.myId}/$school/$user');
    return null;
  } catch (_) {
    _drawn.remove('${session.myId}/$school/$user');
    return null;
  }
});

/// A colleague's photo, or their initials until there is one.
class UserPhoto extends StatelessWidget {
  const UserPhoto({super.key, required this.user, required this.name, this.stamp, this.size = 36});
  final String user;
  final String name;
  final int? stamp;
  final double size;

  @override
  Widget build(BuildContext context) {
    final face = Face(name, size: size);
    final s = School.maybeOf(context);
    // not given: read from the school's data (a person's picture is users.photo)
    final st = stamp ?? (s?.db.value('SELECT photo FROM users WHERE id = ?', [bytesOf(user)]) as int?);
    if (st == null) {
      // no photo of their own: in a Test school, a made-up person is drawn
      if (s == null || !s.access.test || !_mightBeMadeUp(s, user)) return face;
      return FutureBuilder<Uint8List?>(
        future: _drawnPerson(s.id, user),
        builder: (context, snap) => snap.data == null
            ? face
            : ClipOval(child: Image.memory(snap.data!, width: size, height: size, fit: BoxFit.cover, cacheWidth: _decodeAt(context, size), gaplessPlayback: true, errorBuilder: (_, _, _) => face)),
      );
    }
    return FutureBuilder<Uint8List?>(
      future: _person(user, st),
      builder: (context, snap) => snap.data == null
          ? face
          : ClipOval(child: Image.memory(snap.data!, width: size, height: size, fit: BoxFit.cover, cacheWidth: _decodeAt(context, size), gaplessPlayback: true, errorBuilder: (_, _, _) => face)),
    );
  }
}

/// A person whose number this device knows to be a real one is not asked for; one whose number is hidden or made-up is.
bool _mightBeMadeUp(SchoolCtx s, String user) {
  final phone = s.db.value('SELECT phone FROM users WHERE id = ?', [bytesOf(user)]) as String?;
  return phone == null || _madeUp.hasMatch(phone);
}
