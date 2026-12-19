// Scanning papers for an assessment or homework. Phone: the camera screen (a placeholder until
// the camera scanner is built) and picking photos or a PDF. Desktop: choosing files (photos, a
// PDF from a sheet-fed scanner). Sheets can be in any order; the school reads the printed QR code
// on each. Uploads have no endpoint yet, so sheets stay on this device (files under the app's
// folder, listed in the user file) and the screen says they send when uploads open. Sheets that
// cannot be read (not a photo or PDF, or too small) are listed first to retake.

import 'dart:io';

import 'package:eduxal_core/eduxal_core.dart' hide Icons;
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:eduxal_school/ui/icons.dart';

import '../data/db.dart' show Watch;
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'classes_data.dart';
import 'classes_ui.dart';

/// One scanned sheet kept on this device.
class Sheet {
  Sheet(this.file, this.name, this.bytes, this.added, this.problem);
  final String file;
  final String name;
  final int bytes;
  final int added;

  /// Why it cannot be read (retake it), or null.
  final String? problem;

  factory Sheet.fromJson(Map j) => Sheet(j['file'] as String, j['name'] as String, j['bytes'] as int, j['added'] as int, j['problem'] as String?);
  Map<String, Object?> toJson() => {'file': file, 'name': name, 'bytes': bytes, 'added': added, 'problem': problem};
}

String _key(String school) => 'scans:$school';

/// Sheets on this device for one piece of work.
List<Sheet> sheetsFor(SchoolCtx s, String item) {
  final all = s.sync.store.getJson(_key(s.id)) ?? const {};
  return [for (final j in (all[item] as List?) ?? const []) Sheet.fromJson(j as Map)];
}

void _saveSheets(SchoolCtx s, String item, List<Sheet> list) {
  final all = {...?s.sync.store.getJson(_key(s.id))};
  if (list.isEmpty) {
    all.remove(item);
  } else {
    all[item] = [for (final x in list) x.toJson()];
  }
  s.sync.store.putJson(_key(s.id), all);
}

/// Rebuilds with the number of sheets on this device per piece of work (Classes page).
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
        return {for (final e in all.entries) e.key: ((e.value as List?) ?? const []).length};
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

  Future<void> _pick({Sheet? replace}) async {
    final s = School.of(context);
    setState(() => _busy = true);
    try {
      final r = await FilePicker.platform.pickFiles(
        dialogTitle: 'Choose scanned sheets',
        allowMultiple: replace == null,
        type: FileType.custom,
        allowedExtensions: _types,
      );
      if (r == null || r.files.isEmpty) return;
      final base = await getApplicationSupportDirectory();
      final dir = Directory(p.join(base.path, 'eduxal', 'scans', s.id, widget.item));
      await dir.create(recursive: true);
      final list = sheetsFor(s, widget.item);
      if (replace != null) {
        list.removeWhere((x) => x.file == replace.file);
        await _delete(replace);
      }
      var added = 0;
      for (final f in r.files) {
        if (f.path == null) continue;
        final now = DateTime.now().millisecondsSinceEpoch;
        final dest = p.join(dir.path, '${now}_${added}_${f.name}');
        await File(f.path!).copy(dest);
        final ext = f.extension?.toLowerCase() ?? '';
        final problem = !_types.contains(ext)
            ? 'Not a photo or PDF · scan again'
            : f.size < 20 * 1024
            ? 'Too small to read · scan again'
            : null;
        list.add(Sheet(dest, f.name, f.size, now, problem));
        added++;
      }
      _saveSheets(s, widget.item, list);
      if (added > 0) toast('${plural(added, 'sheet')} kept on this device.');
    } catch (e) {
      toast('Could not open the files: $e', bad: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete(Sheet x) async {
    try {
      final f = File(x.file);
      if (await f.exists()) await f.delete();
    } catch (_) {}
  }

  Future<void> _remove(Sheet x) async {
    final ok = await confirm(context, title: 'Remove this sheet?', body: '${x.name} is deleted from this device.', yes: 'Remove', danger: true);
    if (!ok || !mounted) return;
    final s = School.of(context);
    _saveSheets(s, widget.item, sheetsFor(s, widget.item)..removeWhere((y) => y.file == x.file));
    await _delete(x);
  }

  void _finish(List<Sheet> list) {
    final ok = list.where((x) => x.problem == null).length;
    if (ok > 0) {
      toast('${plural(ok, 'sheet')} saved on this device. They upload when uploads open, then AI marking starts.');
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return Watch<(Work?, List<Sheet>, int)>(
      db: s.sync.store.db,
      tables: const {'kv'},
      query: (_) => (workById(s.db, s.access, widget.item), sheetsFor(s, widget.item), 0),
      builder: (context, v) {
        final (w, list0, _) = v;
        final list = [...list0.where((x) => x.problem != null), ...list0.where((x) => x.problem == null).toList().reversed];
        final wide = isWide(context);
        final size = w == null ? 0 : streamSize(s.db, w.stream);
        final good = list.where((x) => x.problem == null).length;
        final title = 'Scan ${w?.title ?? 'papers'}';
        final sub = '${w?.streamName ?? ''} · $good of $size sheets';
        final order = {for (var i = 0; i < list0.length; i++) list0[i].file: i + 1};
        final scanned = _scannedList(list, order, wide);
        final note = const Padding(
          padding: EdgeInsets.only(top: 16),
          child: Note('Uploads are not open yet. Sheets stay on this device and send by themselves when they open, then AI marking starts.', tint: Tint.muted),
        );
        if (wide) {
          return DrillPage(
            title: title,
            subtitle: sub,
            action: list.isEmpty ? null : 'Finish · keep ${plural(good, 'sheet')}',
            onAction: () => _finish(list),
            rail: [Narrow(scanned), note],
            children: [const SizedBox(height: 16), _drop()],
          );
        }
        return DrillPage(
          title: title,
          subtitle: sub,
          action: list.isEmpty ? null : 'Finish and keep ${plural(good, 'sheet')}',
          onAction: () => _finish(list),
          children: [_camera(good, size), const SizedBox(height: 12), OutlinedButton.icon(style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)), onPressed: _busy ? null : _pick, icon: const Icon(Icons.photo_library_outlined), label: const Text('Pick photos or a PDF')), scanned, note],
        );
      },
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
                    child: Text('The camera scanner is coming', style: Ex.text(size: 13, weight: FontWeight.w700, color: const Color(0xFF062B26))),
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
                        message: 'Pick photos',
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: _busy ? null : _pick,
                          child: Container(
                            width: 60,
                            height: 60,
                            decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white24, border: Border.all(color: Colors.white, width: 4)),
                          ),
                        ),
                      ),
                      const Spacer(),
                      SizedBox(width: 84, child: Text('Files', textAlign: TextAlign.right, style: Ex.text(size: 13, weight: FontWeight.w600, color: Colors.white))),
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
        'Soon Eduxal takes the photo by itself when the page is flat and sharp. Until then, take photos with your camera and pick them here. Sheets can be in any order.',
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
            'Or scan the whole pile with a sheet-fed scanner and choose the PDF. Sheets can be in any order: each one has the student name and a QR code printed on it.',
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
            OutlinedButton.icon(
              onPressed: () => toast('Scanning straight from a scanner comes later. Save the scan as a PDF and choose it here.'),
              icon: const Icon(Icons.scanner_outlined, size: 18),
              label: const Text('Scan from scanner'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text('On a phone, Eduxal uses the camera.', style: Ex.text(size: 13, color: kMuted)),
      ],
    ),
  );

  Widget _scannedList(List<Sheet> list, Map<String, int> order, bool wide) {
    return Group(
      title: 'Scanned so far',
      top: wide ? 0 : 22,
      empty: 'No sheets yet.',
      children: [
        for (var i = 0; i < list.length; i++)
          Item(
            icon: list[i].problem == null ? Icons.description_outlined : Icons.error_outline,
            tint: list[i].problem == null ? Tint.teal : Tint.red,
            title: 'Sheet ${order[list[i].file]}',
            meta: list[i].problem ?? '${list[i].name} · ${_size(list[i].bytes)} · on this device',
            action: list[i].problem != null ? 'Retake' : null,
            right: list[i].problem == null ? 'Kept' : null,
            rightTint: Tint.teal,
            onAction: list[i].problem != null ? () => _pick(replace: list[i]) : null,
            onTap: list[i].problem != null ? () => _pick(replace: list[i]) : () => _remove(list[i]),
          ),
      ],
    );
  }

  String _size(int b) => b >= 1024 * 1024 ? '${(b / 1024 / 1024).toStringAsFixed(1)} MB' : '${(b / 1024).round()} KB';
}

/// Development: three sample sheets (one unreadable) so the list can be checked without files.
void sampleSheets(SchoolCtx s, String item) {
  if (sheetsFor(s, item).isNotEmpty) return;
  final now = DateTime.now().millisecondsSinceEpoch;
  _saveSheets(s, item, [
    Sheet('/nowhere/1.jpg', 'IMG_2201.jpg', 1840000, now - 60000, null),
    Sheet('/nowhere/2.jpg', 'IMG_2202.jpg', 12000, now - 50000, 'Too small to read · scan again'),
    Sheet('/nowhere/3.pdf', 'Scan 14 Jan.pdf', 3200000, now - 40000, null),
  ]);
}
