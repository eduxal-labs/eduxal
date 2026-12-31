// Shared by the ID card tests: the app's fonts for pictures, sample cards, a small picture to stand for a photo and a logo.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:eduxal_core/eduxal_core.dart' show TokenStore;
import 'package:eduxal_school/data/access.dart';
import 'package:eduxal_school/data/catalogue.dart';
import 'package:eduxal_school/data/db.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/data/schema.dart';
import 'package:eduxal_school/data/user_store.dart';
import 'package:eduxal_school/idcard/idcard_data.dart';
import 'package:eduxal_school/sync/school.dart';
import 'package:eduxal_school/ui/scope.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> loadFonts() async {
  Future<void> load(String family, String path) async {
    final f = File(path);
    if (!f.existsSync()) return;
    final loader = FontLoader(family)
      ..addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    await loader.load();
  }

  await load(
    'packages/eduxal_core/Inter',
    '../../packages/eduxal_core/fonts/Inter.ttf',
  );
  await load(
    'packages/eduxal_core/PlusJakartaSans',
    '../../packages/eduxal_core/fonts/PlusJakartaSans.ttf',
  );
  final home = Platform.environment['HOME'] ?? '';
  await load(
    'packages/lucide_icons_flutter/Lucide',
    '$home/.pub-cache/hosted/pub.dev/lucide_icons_flutter-4.0.5/assets/lucide.ttf',
  );
  final root = Platform.environment['FLUTTER_ROOT'] ?? '';
  await load(
    'MaterialIcons',
    '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  );
  await load(
    'Roboto',
    '$root/bin/cache/artifacts/material_fonts/Roboto-Regular.ttf',
  );
  await load(
    'Roboto',
    '$root/bin/cache/artifacts/material_fonts/Roboto-Bold.ttf',
  );
}

/// A PNG of [w] x [h] pixels with a simple picture (a head and shoulders on a colour), to stand for a photo or a logo. Needs runAsync in tests.
Future<Uint8List> samplePicture({
  int w = 240,
  int h = 300,
  Color bg = const Color(0xFF9EC5E8),
  Color fg = const Color(0xFF5B3A29),
  bool logo = false,
}) async {
  final rec = ui.PictureRecorder();
  final c = Canvas(rec);
  if (logo) {
    c.drawCircle(
      Offset(w / 2, h / 2),
      w * 0.46,
      Paint()..color = const Color(0xFF14532D),
    );
    c.drawCircle(
      Offset(w / 2, h / 2),
      w * 0.34,
      Paint()..color = const Color(0xFFFACC15),
    );
    c.drawRect(
      Rect.fromCenter(
        center: Offset(w / 2, h / 2),
        width: w * 0.12,
        height: h * 0.5,
      ),
      Paint()..color = const Color(0xFF14532D),
    );
    c.drawRect(
      Rect.fromCenter(
        center: Offset(w / 2, h * 0.46),
        width: w * 0.5,
        height: h * 0.12,
      ),
      Paint()..color = const Color(0xFF14532D),
    );
  } else {
    c.drawRect(
      Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
      Paint()..color = bg,
    );
    c.drawOval(
      Rect.fromCenter(
        center: Offset(w / 2, h * 0.9),
        width: w * 0.95,
        height: h * 0.7,
      ),
      Paint()..color = const Color(0xFF2F4F7F),
    );
    c.drawCircle(Offset(w / 2, h * 0.42), w * 0.22, Paint()..color = fg);
  }
  final img = await rec.endRecording().toImage(w, h);
  return (await img.toByteData(
    format: ui.ImageByteFormat.png,
  ))!.buffer.asUint8List();
}

IdCard sampleCard({
  Uint8List? photo,
  Uint8List? logo,
  String school = 'Sunrise Academy',
  String name = 'Amina Wanjiru Kamau',
  String? klass = 'Form 3 East',
  String? born = '14 Mar 2009',
  String? sex = 'Female',
  String? validUntil = '30 Nov 2027',
  String? contact = '0712 345 678 · PO Box 12, Nyeri',
  int number = 1042,
}) => IdCard(
  school: school,
  logo: logo,
  name: name,
  number: number,
  code: idCardCode('aa' * 12, '0b' * 12),
  photo: photo,
  klass: klass,
  born: born,
  sex: sex,
  validUntil: validUntil,
  contact: contact,
);

Uint8List _id(int n) =>
    Uint8List.fromList([for (var i = 0; i < 12; i++) i == 11 ? n : 0]);
const meHex = '0a0a0a0a0a0a0a0a0a0a0a0a';
const schoolHex = 'aaaaaaaaaaaaaaaaaaaaaaaa';
String studentHex(int n) => hexOf(_id(n));
String streamHex() => hexOf(_id(200));
late Map<String, dynamic> raw;

void put(Db db, String table, Map<String, Object?> row) {
  final all = <String, Object?>{};
  for (final c in db.select('PRAGMA table_info("$table")')) {
    final n = c['name'] as String;
    if (row.containsKey(n)) {
      all[n] = row[n];
    } else if (c['notnull'] == 1 && c['dflt_value'] == null) {
      final t = (c['type'] as String).toUpperCase();
      all[n] = t.contains('BLOB')
          ? _id(0)
          : t.contains('TEXT')
          ? ''
          : 0;
    }
  }
  db.execute(
    'INSERT INTO "$table" (${all.keys.map((k) => '"$k"').join(',')}) VALUES (${all.keys.map((_) => '?').join(',')})',
    all.values.toList(),
  );
}

/// What each kind of person holds, as the school would send it.
const staffMay = <String, List<String>>{
  'students': ['list', 'view', 'edit', 'photo'],
  'staff': ['list', 'view'],
  'placements': ['view'],
  'streams': ['list', 'view'],
  'idcard': ['view'],
};
const officeMay = <String, List<String>>{
  'students': ['list', 'view', 'edit', 'photo', 'admit'],
  'staff': ['list', 'view'],
  'idcard': ['view', 'set', 'reset'],
  'settings': ['view', 'days'],
};
const guardianMay = <String, List<String>>{
  'students': ['list', 'view'],
  'idcard': ['view'],
};

List<Map<String, Object?>> grants(Map<String, List<String>> want) {
  final out = <Map<String, Object?>>[];
  for (final r in raw['resources'] as List) {
    final w = want[r['name']];
    if (w == null) continue;
    for (final a in r['actions'] as List) {
      if (w.contains(a['key']))
        out.add({
          'r': r['n'],
          'a': a['n'],
          's': 0,
          'o': null,
          'g': null,
          'u': null,
        });
    }
  }
  return out;
}

/// A school in memory: two students (Amina in Form 3 East, with a full record; Bare with the least a record has), one term, and the person
/// looking, holding [may] (or owning the school).
Future<SchoolCtx> cardSchool({
  Map<String, List<String>> may = staffMay,
  bool owner = false,
  String name = 'Sunrise Academy',
  bool online = true,
  Map<String, Object?>? setting,
  bool terms = true,
}) async {
  SharedPreferences.setMockInitialValues({});
  raw =
      jsonDecode(File('assets/catalogue.json').readAsStringSync())
          as Map<String, dynamic>;
  Schema.current = Schema.from(raw);
  final cat = Catalogue.parse(raw);
  final tokens = await TokenStore.open('idcard${may.length}$owner');
  final sync = SchoolSync.memory(schoolHex, tokens, UserStore(Db.memory()));
  final db = sync.db;
  final now = DateTime.now().millisecondsSinceEpoch;
  put(db, 'grades', {
    'id': _id(100),
    'curriculum': _id(101),
    'name': 'Form 3',
    'position': 3,
  });
  put(db, 'streams', {
    'id': _id(200),
    'grade': _id(100),
    'name': 'East',
    'year': DateTime.now().year,
    'created': now,
    'updated': now,
  });
  put(db, 'students', {
    'id': _id(1),
    'name': 'Amina Wanjiru Kamau',
    'number': 1042,
    'gender': 1,
    'born': DateTime.utc(2009, 3, 14).millisecondsSinceEpoch,
    'status': 0,
    'created': now,
    'updated': now,
  });
  put(db, 'students', {
    'id': _id(2),
    'name': 'Bare Student',
    'number': 7,
    'gender': 0,
    'status': 0,
    'created': now,
    'updated': now,
  });
  put(db, 'placements', {
    'stream': _id(200),
    'student': _id(1),
    'joined': now - 86400000,
  });
  if (terms) {
    final y = DateTime.now().year;
    put(db, 'terms', {
      'id': _id(300),
      'year': y,
      'number': 1,
      'name': 'Term 1',
      'starts': DateTime.utc(y, 1, 5).millisecondsSinceEpoch,
      'ends': DateTime.utc(y, 4, 4).millisecondsSinceEpoch,
      'created': now,
    });
    put(db, 'terms', {
      'id': _id(301),
      'year': y,
      'number': 3,
      'name': 'Term 3',
      'starts': DateTime.utc(y, 8, 25).millisecondsSinceEpoch,
      'ends': DateTime.utc(y, 12, 31, 23, 59).millisecondsSinceEpoch, // the last minute of the year: a term that ends at midnight is over on its last day
      'created': now,
    });
  }
  if (setting != null)
    put(db, 'idcard', {'id': bytesOf(schoolHex), 'updated': now, ...setting});
  final access = Access.compute(db, meHex, cat, {
    'owner': owner,
    'can': grants(may),
  });
  sync.onlineNow.value = online;
  return SchoolCtx(
    id: schoolHex,
    name: name,
    sync: sync,
    access: access,
    currency: 'KES',
    openSection: (_) {},
  );
}
