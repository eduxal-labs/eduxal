// A school's mark: its logo when one is cached, else initials on a colour picked from its name.
// Logos come from GET /logos/schools/{id} and are kept on disk as logos/<id>-<stamp>, so a new
// stamp (schools.logo from /account/memberships) fetches the new one once; offline the cached one shows.

import 'dart:io';
import 'dart:typed_data';

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../env.dart';
import '../session.dart';

final _logos = <String, Future<Uint8List?>>{};

Future<Uint8List?> _logo(String id, int stamp) => _logos.putIfAbsent('$id-$stamp', () async {
  final dir = Directory('${session.dir}/logos');
  final file = File('${dir.path}/$id-$stamp');
  if (await file.exists()) return file.readAsBytes();
  if (demoMode) return null;
  try {
    final bytes = await api.logo(id);
    await dir.create(recursive: true);
    await for (final old in dir.list()) {
      if (old.uri.pathSegments.last.startsWith('$id-')) await old.delete();
    }
    await file.writeAsBytes(bytes);
    return bytes;
  } catch (_) {
    _logos.remove('$id-$stamp'); // try again next time
    return null;
  }
});

const _bgs = [Color(0xFF1F4E8C), Color(0xFF2E6B4F), Color(0xFF8A3B12), Color(0xFF5E4F8A), Color(0xFF00695C), Color(0xFF7A4D00), Color(0xFF141A4A)];

/// The colour a school's mark has until it has a logo: the same on every device, from its name alone.
Color schoolMarkColor(String name) => _bgs[hashIndex(name, _bgs.length)];

/// The bytes of a school's logo, or null when it has none or it cannot be had offline.
Future<Uint8List?> schoolLogoBytes(String id) async {
  try {
    final stamp = session.user.school(id)?['logo'] as int?;
    if (stamp == null || stamp == 0) return null;
    return await _logo(id, stamp);
  } catch (_) {
    return null;
  }
}

String shortName(String name) {
  final words = name.split(RegExp(r'\s+')).where((w) => w.isNotEmpty && w[0].toUpperCase() == w[0] && RegExp(r'[A-Za-z]').hasMatch(w[0])).toList();
  if (words.isEmpty) return name.isEmpty ? '?' : name[0].toUpperCase();
  return words.take(2).map((w) => w[0]).join().toUpperCase();
}

class SchoolLogo extends StatelessWidget {
  const SchoolLogo({super.key, required this.name, this.id, this.size = 48});
  final String name;

  /// The school's id: shows its logo when it has one.
  final String? id;
  final double size;
  @override
  Widget build(BuildContext context) {
    final stamp = id == null ? null : session.user.school(id!)?['logo'] as int?;
    if (stamp == null || stamp == 0) return _initials();
    return FutureBuilder<Uint8List?>(
      future: _logo(id!, stamp),
      builder: (context, snap) => snap.data == null
          ? _initials()
          : ClipRRect(
              borderRadius: BorderRadius.circular(size * 0.27),
              child: Image.memory(snap.data!, width: size, height: size, fit: BoxFit.cover, errorBuilder: (_, _, _) => _initials()),
            ),
    );
  }

  Widget _initials() => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(color: _bgs[hashIndex(name, _bgs.length)], borderRadius: BorderRadius.circular(size * 0.27)),
    child: Text(shortName(name), style: Ex.heading(size: size * 0.36, weight: FontWeight.w800, color: Colors.white)),
  );
}
