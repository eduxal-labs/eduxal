// Student ID cards: what a card shows, the school's design and colours, and the code on the back.
// Only data that exists is shown; nothing is made up. The code holds two opaque ids and no personal data.

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:eduxal_core/eduxal_core.dart' show date;
import 'package:flutter/painting.dart';

import '../data/db.dart';
import '../data/ids.dart';
import '../screens/file_queue.dart' show ownStudentPhoto;
import '../sync/school.dart' show SchoolSync;
import '../ui/logo.dart';
import '../ui/photo.dart';
import '../ui/summary.dart' show streamName;

/// The designs, in the order the school sees them. The number is what the school stores, so it never changes meaning.
const idDesigns = <({int n, String name, String note})>[
  (n: 0, name: 'Classic', note: 'A coloured header, photo at the left'),
  (n: 1, name: 'Modern', note: 'A colour panel with a round photo'),
  (n: 2, name: 'Bold', note: 'Full colour with a big name'),
  (n: 3, name: 'Clean', note: 'White and quiet, thin lines'),
  (
    n: 4,
    name: 'National style',
    note: 'Laid out like a national ID card, as a school card',
  ),
  (
    n: 5,
    name: 'Diagonal',
    note: 'A slanted band of colour with the photo on it',
  ),
  (n: 6, name: 'Portrait', note: 'The photo runs the full height of the card'),
  (n: 7, name: 'Waves', note: 'Soft waves of the school colours'),
  (
    n: 8,
    name: 'Dark',
    note: 'A dark card with fine lines in the second colour',
  ),
  (n: 9, name: 'Crest', note: 'A pattern made from the school logo'),
];

/// The most designs a card can ask for; an unknown number (from a newer app) shows as the first.
int idDesignOf(int? n) => n != null && n >= 0 && n < idDesigns.length ? n : 0;

/// Card size in millimetres (bank card, ISO/IEC 7810 ID-1), and its corner radius.
const idCardMmWide = 85.60, idCardMmHigh = 53.98, idCardMmRadius = 3.18;

/// The drawing size of a card face (a tenth of a millimetre to the unit); everything is drawn at this size and scaled.
const idCardWide = 856.0, idCardHigh = 539.8, idCardRadius = 31.8;

/// A real bank card seen on a screen at 96 pixels to the inch: 85.60 mm is about 324 logical pixels. A card is never drawn larger than this
/// (a little under 340 at most), and on a screen narrower than it the card is as wide as the room allows.
const idCardScreenWide = 324.0;

/// The width a card takes on screen in [room] pixels: its real size, or what fits.
double idCardScreenWidth(double room) =>
    room.isFinite ? room.clamp(0.0, idCardScreenWide) : idCardScreenWide;

// ---- colours ----

const _paper = Color(0xFFFFFFFF);
const _ink = Color(0xFF111827);

double _lin(double v) =>
    v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();

/// WCAG relative luminance, 0 (black) to 1 (white).
double luminance(Color c) =>
    0.2126 * _lin(c.r) + 0.7152 * _lin(c.g) + 0.0722 * _lin(c.b);

/// WCAG contrast ratio between two colours, 1 to 21.
double contrast(Color a, Color b) {
  final x = luminance(a), y = luminance(b);
  return (x > y ? x + 0.05 : y + 0.05) / (x > y ? y + 0.05 : x + 0.05);
}

/// Text on top of [bg]: white or near-black, whichever reads better.
Color textOn(Color bg) {
  const white = Color(0xFFFFFFFF), black = Color(0xFF000000);
  final w = contrast(white, bg), k = contrast(_ink, bg);
  if (w >= k && w >= 4.5) return white;
  if (k >= 4.5) return _ink;
  // only in a narrow band of mid tones: neither reaches 4.5, so take pure black or white, whichever is better
  return w >= contrast(black, bg) ? white : black;
}

/// [c] made dark enough to be read as text or thin lines on white (4.5 : 1); unchanged if it already is.
Color inkOnPaper(Color c, {Color paper = _paper, double need = 4.5}) {
  var out = c;
  for (var i = 0; i < 40 && contrast(out, paper) < need; i++) {
    out = Color.lerp(out, const Color(0xFF000000), 0.08)!;
  }
  return out;
}

/// [c] lightened enough to be read as text on [bg], a dark colour.
Color inkOnDark(Color c, Color bg, {double need = 4.5}) {
  var out = c;
  for (var i = 0; i < 40 && contrast(out, bg) < need; i++) {
    out = Color.lerp(out, const Color(0xFFFFFFFF), 0.08)!;
  }
  return out;
}

Color darker(Color c, [double by = 0.25]) =>
    Color.lerp(c, const Color(0xFF000000), by)!;
Color lighter(Color c, [double by = 0.5]) =>
    Color.lerp(c, const Color(0xFFFFFFFF), by)!;

/// What the colour check says about one colour chosen by the school.
class ColorCheck {
  const ColorCheck(this.ratio, this.readable, this.note);

  /// Contrast of the colour itself on white.
  final double ratio;

  /// True when it can be used for text on the card as it is.
  final bool readable;
  final String note;
}

ColorCheck checkColor(Color c) {
  final r = contrast(c, _paper);
  if (r >= 4.5) return ColorCheck(r, true, 'Reads well on white.');
  if (luminance(c) > 0.5)
    return ColorCheck(
      r,
      false,
      'Pale: used as a fill, with dark writing on it. Text in this colour is darkened.',
    );
  return ColorCheck(
    r,
    false,
    'Text in this colour is adjusted so it reads well.',
  );
}

String hexOfColor(Color c) =>
    (c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase();

Color? colorOfHex(String s) {
  final t = s.trim().replaceFirst('#', '');
  if (!RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(t)) return null;
  return Color(0xFF000000 | int.parse(t, radix: 16));
}

/// "RRGGBB,RRGGBB" as stored, to colours; wrong parts are left out, at most three.
List<Color> colorsOf(String? stored) => [
  for (final p in (stored ?? '').split(',')) ?colorOfHex(p),
].take(3).toList();

String colorsText(List<Color> colors) =>
    colors.take(3).map(hexOfColor).join(',');

/// The colours of a school that has chosen none: its mark's colour with a warm yellow.
List<Color> defaultIdColors(String schoolName) => [
  schoolMarkColor(schoolName),
  const Color(0xFFF2B705),
];

/// The three colours a design draws with, whatever number the school chose: a missing second colour is a tint of the first,
/// a missing third a deeper shade of it. The first colour leads.
class IdColors {
  IdColors(List<Color> chosen)
    : main = chosen.isEmpty ? const Color(0xFF1F4E8C) : chosen[0],
      second = chosen.length > 1
          ? chosen[1]
          : lighter(chosen.isEmpty ? const Color(0xFF1F4E8C) : chosen[0], 0.55),
      third = chosen.length > 2
          ? chosen[2]
          : darker(chosen.isEmpty ? const Color(0xFF1F4E8C) : chosen[0], 0.35);
  final Color main, second, third;

  /// Writing on the main colour, on the second, on the third.
  Color get onMain => textOn(main);
  Color get onSecond => textOn(second);
  Color get onThird => textOn(third);

  /// The main and second colours as writing on white paper, darkened if they are too pale to read.
  Color get mainInk => inkOnPaper(main);
  Color get secondInk => inkOnPaper(second);

  /// The main colour as a very light wash for backgrounds.
  Color get wash => Color.lerp(const Color(0xFFFFFFFF), main, 0.07)!;
}

// ---- the school's setting ----

/// What the school chose for its cards: design number, colours, the line for the back. `chosen` is false until the school sets one.
class IdSetting {
  const IdSetting({
    required this.design,
    required this.colors,
    this.contact,
    this.chosen = false,
  });
  final int design;
  final List<Color> colors;
  final String? contact;
  final bool chosen;

  IdColors get palette => IdColors(colors);

  @override
  bool operator ==(Object other) =>
      other is IdSetting &&
      other.design == design &&
      colorsText(other.colors) == colorsText(colors) &&
      other.contact == contact &&
      other.chosen == chosen;
  @override
  int get hashCode => Object.hash(design, colorsText(colors), contact, chosen);
}

/// The school's card setting from the device's data, or the defaults when it has not set one (or this data has no such table yet).
IdSetting readIdSetting(Db db, String schoolName) {
  Map<String, Object?>? r;
  try {
    r = db.first('SELECT design, colors, contact FROM idcard LIMIT 1');
  } catch (_) {}
  if (r == null)
    return IdSetting(design: 0, colors: defaultIdColors(schoolName));
  final cs = colorsOf(r['colors'] as String?);
  final contact = (r['contact'] as String?)?.trim();
  return IdSetting(
    design: idDesignOf(r['design'] as int?),
    colors: cs.isEmpty ? defaultIdColors(schoolName) : cs,
    contact: contact == null || contact.isEmpty ? null : contact,
    chosen: true,
  );
}

// ---- the code on the back ----

/// What the QR code holds: this school's id and the student's id, both opaque. The app recognises it by its start.
String idCardCode(String school, String student) =>
    'eduxal://card/$school/$student';

/// The school and student of a scanned code, or null when it is not one of ours.
({String school, String student})? parseIdCardCode(String? code) {
  final m = RegExp(
    r'^eduxal://card/([0-9a-f]{24})/([0-9a-f]{24})$',
  ).firstMatch((code ?? '').trim());
  return m == null ? null : (school: m.group(1)!, student: m.group(2)!);
}

// ---- one card ----

/// Everything a card shows. Fields that are missing are null and are not drawn.
class IdCard {
  const IdCard({
    required this.school,
    required this.name,
    required this.number,
    required this.code,
    this.logo,
    this.photo,
    this.klass,
    this.born,
    this.sex,
    this.validUntil,
    this.contact,
  });
  final String school;
  final Uint8List? logo;
  final String name;
  final int number;
  final String? klass;
  final String? born;
  final String? sex;
  final String? validUntil;
  final Uint8List? photo;
  final String code;
  final String? contact;

  /// The label and value rows of the front, those that exist, in the order a card reads.
  List<(String, String)> get rows => [
    ('Admission no.', '$number'),
    if (klass != null) ('Class', klass!),
    if (born != null) ('Date of birth', born!),
    if (sex != null) ('Sex', sex!),
    if (validUntil != null) ('Valid until', validUntil!),
  ];

  IdCard withContact(String? c) => IdCard(
    school: school,
    logo: logo,
    name: name,
    number: number,
    code: code,
    photo: photo,
    klass: klass,
    born: born,
    sex: sex,
    validUntil: validUntil,
    contact: c,
  );
}

/// The card's text facts for one student from the device's data (no pictures). Null when the student is not on this device.
IdCard? readIdCard(
  Db db, {
  required String schoolId,
  required String schoolName,
  required String student,
  String? contact,
}) {
  final st = db.first(
    'SELECT name, number, gender, born FROM students WHERE id = ?',
    [bytesOf(student)],
  );
  if (st == null) return null;
  final place = db.first(
    'SELECT stream FROM placements WHERE student = ? AND "left" IS NULL ORDER BY joined DESC LIMIT 1',
    [bytesOf(student)],
  );
  final now = DateTime.now().millisecondsSinceEpoch;
  // Valid until the end of the school year that is running (or the next one to start): the last term's last day. No terms, no date.
  Object? until;
  try {
    final year =
        db.value(
          'SELECT year FROM terms WHERE starts <= ? AND ends >= ? ORDER BY starts LIMIT 1',
          [now, now],
        ) ??
        db.value(
          'SELECT year FROM terms WHERE ends >= ? ORDER BY starts LIMIT 1',
          [now],
        );
    if (year != null)
      until = db.value('SELECT max(ends) FROM terms WHERE year = ?', [year]);
  } catch (_) {}
  final gender = st['gender'];
  final born = st['born'] as int?;
  return IdCard(
    school: schoolName,
    name: (st['name'] as String).trim(),
    number: st['number'] as int,
    code: idCardCode(schoolId, student),
    klass: place == null ? null : streamName(db, hexOf(place['stream'])),
    born: born == null || born == 0 ? null : date(born),
    sex: gender == 1
        ? 'Female'
        : gender == 0
        ? 'Male'
        : null,
    validUntil: until is int && until > 0 ? date(until) : null,
    contact: contact,
  );
}

/// The card with its pictures: the student's photo and the school's logo, from this device's copies (or fetched once when online).
/// A picture that is not there, or cannot be had offline, is left out and the card shows initials instead.
Future<IdCard?> loadIdCard(
  Db db, {
  required String schoolId,
  required String schoolName,
  required String student,
  String? contact,
  SchoolSync? sync,
}) async {
  final card = readIdCard(
    db,
    schoolId: schoolId,
    schoolName: schoolName,
    student: student,
    contact: contact,
  );
  if (card == null) return null;
  Uint8List? photo, logo;
  try {
    // a photo waiting on this device (or just sent) is the one on the card
    final own = sync == null
        ? (false, null)
        : await ownStudentPhoto(sync, student);
    if (own.$1) {
      photo = own.$2;
    } else {
      final stamp =
          db.value('SELECT photo FROM students WHERE id = ?', [
                bytesOf(student),
              ])
              as int?;
      if (stamp != null && stamp != 0)
        photo = await studentPhotoBytes(schoolId, student, stamp);
    }
  } catch (_) {}
  logo = await schoolLogoBytes(schoolId);
  return IdCard(
    school: card.school,
    logo: logo,
    name: card.name,
    number: card.number,
    code: card.code,
    photo: photo,
    klass: card.klass,
    born: card.born,
    sex: card.sex,
    validUntil: card.validUntil,
    contact: card.contact,
  );
}
