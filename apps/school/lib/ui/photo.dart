// Student photos. The file lives at the school (GET/PUT/DELETE /schools/{id}/files/students/{s}/photo);
// students.photo is the upload time and changes on every device when someone uploads, so the photo is
// cached on disk as photos/<school>/<student>-<stamp> and fetched again only when the stamp changes.
// Uploading needs a connection (files don't go through the offline outbox). Photos are shrunk to at
// most 720 px on the device first.

import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:eduxal_core/eduxal_core.dart' hide Icons;
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import '../api.dart';
import '../data/ids.dart';
import '../env.dart';
import '../session.dart';
import 'kit.dart';
import 'scope.dart';

final _cache = <String, Future<Uint8List?>>{};

Future<Uint8List?> _photo(String school, String student, int stamp) => _cache.putIfAbsent('$student-$stamp', () async {
  final dir = Directory('${session.dir}/photos/$school');
  final file = File('${dir.path}/$student-$stamp');
  if (await file.exists()) return file.readAsBytes();
  if (demoMode) return null;
  try {
    final bytes = await api.studentPhoto(school, student);
    await dir.create(recursive: true);
    await for (final old in dir.list()) {
      if (old.path.split('/').last.startsWith('$student-')) await old.delete();
    }
    await file.writeAsBytes(bytes);
    return bytes;
  } catch (_) {
    _cache.remove('$student-$stamp');
    return null;
  }
});

/// A student's photo, or their initials until there is one (or while offline with none cached).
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
    if (st == null) return Face(name, size: size);
    return FutureBuilder<Uint8List?>(
      future: _photo(s.id, student, st),
      builder: (context, snap) => snap.data == null
          ? Face(name, size: size)
          : ClipOval(child: Image.memory(snap.data!, width: size, height: size, fit: BoxFit.cover, errorBuilder: (_, _, _) => Face(name, size: size))),
    );
  }
}

/// Shrinks a picture to at most [max] px on its long side, as PNG.
Future<Uint8List> _shrink(Uint8List bytes, {int max = 720}) async {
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

/// Picks a picture, shrinks it and uploads it as the student's photo. Online only.
Future<void> changeStudentPhoto(BuildContext context, {required String student, required String name}) async {
  final s = School.of(context);
  if (!s.sync.online) return toast('Photos upload when you are online. Try again with a connection.', bad: true);
  final r = await FilePicker.platform.pickFiles(dialogTitle: 'Photo of $name', type: FileType.image, withData: true);
  final f = r?.files.firstOrNull;
  if (f == null) return;
  final raw = f.bytes ?? (f.path == null ? null : await File(f.path!).readAsBytes());
  if (raw == null) return;
  try {
    final png = await _shrink(raw);
    await api.putStudentPhoto(s.id, student, png, 'image/png');
    // the school's row change (students.photo) arrives over sync; the new stamp fetches the photo
    done('Photo of $name saved.');
  } on ApiError catch (e) {
    toast(e.status == 403 ? 'You cannot change this student\'s photo.' : errorText(e), bad: true);
  } catch (_) {
    toast('That file could not be used as a photo. Try a JPEG or PNG.', bad: true);
  }
}

Future<void> removeStudentPhoto(BuildContext context, {required String student, required String name}) async {
  final s = School.of(context);
  if (!s.sync.online) return toast('Removing a photo needs a connection.', bad: true);
  final ok = await confirm(context, title: 'Remove $name\'s photo?', body: 'Their initials show instead, on every device.', yes: 'Remove', danger: true);
  if (!ok) return;
  try {
    await api.deleteStudentPhoto(s.id, student);
    done('Photo removed.');
  } catch (e) {
    toastError(e);
  }
}
