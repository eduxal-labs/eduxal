// Boarding: what the screens read from the device's tables, and the rules the school server holds (who a cube is for, day scholars and
// boarders) so a person is told BEFORE sending what the server would refuse. Pure where it can be.
//
// A house is for Boys, Girls or Both (0 both, 1 boys, 2 girls). When the house is for both, each cube says the same three things; any
// other house fixes it for all its cubes. A student is a Day scholar (0) or a Boarder (1); "not said" (null) is a boarder when they have a
// bed now and a day scholar otherwise.

import '../data/db.dart';
import '../data/ids.dart';
import 'records_data.dart' show occupants;

/// The three answers of "for": Both, Boys, Girls (the order of the server's numbers).
const forWords = ['Both', 'Boys', 'Girls'];

/// Day scholar, Boarder.
const lodgingWords = ['Day scholar', 'Boarder'];

/// SQL: 1 when the students row `st` is a boarder (said so, or not said and has a bed now), else 0.
const boarderSql = '(CASE WHEN st.lodging = 1 OR (st.lodging IS NULL AND EXISTS (SELECT 1 FROM beds bd WHERE bd.student = st.id AND bd."left" IS NULL)) THEN 1 ELSE 0 END)';

/// SQL: 1 when the student has a bed now.
const hasBedSql = '(EXISTS (SELECT 1 FROM beds bd WHERE bd.student = st.id AND bd."left" IS NULL))';

/// Who a cube is for: the house's rule, or the cube's own when the house is for both.
int cubeFor(int houseGender, int? cubeGender) => houseGender != 0 ? houseGender : (cubeGender ?? 0);

/// A student of this gender (0 boy, 1 girl) may sleep where [forG] says.
bool fitsFor(int forG, int studentGender) => forG == 0 || forG - 1 == studentGender;

String forWord(int forG) => forWords[forG.clamp(0, 2)];

String forSentence(int forG) => switch (forG) { 1 => 'boys', 2 => 'girls', _ => 'boys and girls' };

enum CubeState { free, partial, full }

CubeState cubeState(int taken, int capacity) => taken <= 0 ? CubeState.free : (taken >= capacity ? CubeState.full : CubeState.partial);

String cubeStateWord(CubeState c) => switch (c) { CubeState.free => 'Free', CubeState.partial => 'Partial', CubeState.full => 'Full' };

/// One cube with what the lists show of it.
class CubeInfo {
  const CubeInfo(this.id, this.house, this.name, this.capacity, this.taken, this.forG, this.houseName);
  final String id;
  final String house;
  final String name;
  final int capacity;
  final int taken;

  /// Who it is for (0 both, 1 boys, 2 girls), the house's rule applied.
  final int forG;
  final String houseName;
  CubeState get state => cubeState(taken, capacity);
  int get freeBeds => (capacity - taken).clamp(0, capacity);
}

List<CubeInfo> cubesOf(Db db, {String? house, String? cube}) {
  final where = [if (house != null) 'c.house = ?', if (cube != null) 'c.id = ?'];
  return [
    for (final r in db.select(
      'SELECT c.id, c.house, c.name, c.capacity, c.gender AS cg, h.gender AS hg, h.name AS hname, '
      '(SELECT count(*) FROM beds b WHERE b.cube = c.id AND b."left" IS NULL) AS taken '
      'FROM cubes c JOIN houses h ON h.id = c.house ${where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}'} ORDER BY h.name, c.name',
      [if (house != null) bytesOf(house), if (cube != null) bytesOf(cube)],
    ))
      CubeInfo(hexOf(r['id']), hexOf(r['house']), r['name'] as String, r['capacity'] as int, r['taken'] as int, cubeFor(r['hg'] as int, r['cg'] as int?), r['hname'] as String),
  ];
}

/// One house with its numbers.
class HouseInfo {
  const HouseInfo(this.id, this.name, this.forG, this.cubes, this.beds, this.taken, this.free, this.partial, this.full);
  final String id;
  final String name;
  final int forG;
  final int cubes;
  final int beds;
  final int taken;
  final int free;
  final int partial;
  final int full;
}

List<HouseInfo> housesOf(Db db) {
  final all = cubesOf(db);
  return [
    for (final h in db.select('SELECT * FROM houses ORDER BY name'))
      () {
        final mine = [for (final c in all) if (c.house == hexOf(h['id'])) c];
        return HouseInfo(
          hexOf(h['id']),
          h['name'] as String,
          (h['gender'] as int).clamp(0, 2),
          mine.length,
          mine.fold(0, (a, c) => a + c.capacity),
          mine.fold(0, (a, c) => a + c.taken),
          mine.where((c) => c.state == CubeState.free).length,
          mine.where((c) => c.state == CubeState.partial).length,
          mine.where((c) => c.state == CubeState.full).length,
        );
      }(),
  ];
}

/// Why a house cannot be for [to] now, in plain words; null when it can. Mirrors the server (houses.edit).
String? houseChangeProblem(Db db, String house, int to) {
  if (to == 0) return null;
  final h = db.first('SELECT gender FROM houses WHERE id = ?', [bytesOf(house)]);
  if (h == null || h['gender'] == to) return null;
  for (final c in db.select('SELECT * FROM cubes WHERE house = ?', [bytesOf(house)])) {
    final cg = c['gender'] as int?;
    if (cg != null && cg != to) return '${c['name']} is for ${forSentence(cg)}; change it first.';
    final other = db.count('SELECT count(*) FROM beds b JOIN students st ON st.id = b.student WHERE b.cube = ? AND b."left" IS NULL AND st.gender != ?', [c['id'], to - 1]);
    if (other > 0) return 'Students of the other sex sleep in ${c['name']} now. Move them first.';
  }
  return null;
}

/// Why a cube cannot be for [to] or hold [capacity] beds now; null when it can. Mirrors the server (cubes.edit).
String? cubeChangeProblem(Db db, String cube, {int? to, int? capacity}) {
  final c = db.first('SELECT c.*, h.gender AS hg, h.name AS hname FROM cubes c JOIN houses h ON h.id = c.house WHERE c.id = ?', [bytesOf(cube)]);
  if (c == null) return null;
  if (capacity != null && capacity < occupants(db, bytesOf(cube))) return 'More students than that sleep in ${c['name']} now (${occupants(db, bytesOf(cube))}).';
  if (to != null) {
    final hg = c['hg'] as int;
    if (hg != 0 && to != hg) return '${c['hname']} is for ${forSentence(hg)}; its cubes are too.';
    if (to != 0) {
      final other = db.count('SELECT count(*) FROM beds b JOIN students st ON st.id = b.student WHERE b.cube = ? AND b."left" IS NULL AND st.gender != ?', [bytesOf(cube), to - 1]);
      if (other > 0) return 'Students of the other sex sleep in ${c['name']} now. Move them first.';
    }
  }
  return null;
}

/// A boarder who can go into [cube]: the right sex, a boarder, active; with a bed elsewhere or none.
class Candidate {
  const Candidate(this.id, this.name, this.number, this.klass, this.photo, this.from, this.fromId);
  final String id;
  final String name;
  final int number;
  final String klass;
  final int? photo;

  /// "House · cube" they sleep in now, when they do.
  final String? from;
  final String? fromId;
}

/// The conditions that make a student a candidate for a cube, in SQL, so every boarder is looked at (never only the first few hundred by name):
/// boarders of the right sex; with [moving] those who sleep in another cube, otherwise those with no bed.
String _candidateWhere(bool moving) => '''
         st.status = 0 AND $boarderSql = 1
         AND (st.name LIKE ? OR CAST(st.number AS TEXT) LIKE ?)
         AND (? = 0 OR st.gender = ? - 1)
         AND ${moving ? 'EXISTS (SELECT 1 FROM beds bm WHERE bm.student = st.id AND bm."left" IS NULL AND bm.cube != ?)' : 'NOT $hasBedSql'}''';

List<Object?> _candidateArgs(CubeInfo cube, bool moving, String q) {
  final like = '%${q.trim()}%';
  return [like, like, cube.forG, cube.forG, if (moving) bytesOf(cube.id)];
}

/// How many students can go into [cube] under this search: all of them, whatever the list shows.
int candidateCount(Db db, CubeInfo cube, {required bool moving, String q = ''}) =>
    db.count('SELECT count(*) FROM students st WHERE ${_candidateWhere(moving)}', _candidateArgs(cube, moving, q));

/// Students who can go into [cube] (not those who sleep there already): boarders of the right sex. [moving] lists those who sleep
/// elsewhere (Move here), otherwise those without a place. Searched and paged in SQL over every boarder, [limit] rows from [offset].
List<Candidate> candidatesFor(Db db, CubeInfo cube, {required bool moving, String q = '', int limit = 100, int offset = 0}) => [
  for (final r in db.select(
    '''SELECT st.id, st.name, st.number, st.photo, st.gender,
           (SELECT s2.name FROM placements pl JOIN streams s2 ON s2.id = pl.stream WHERE pl.student = st.id AND pl."left" IS NULL LIMIT 1) AS klass,
           (SELECT h.name || ' · ' || c.name FROM beds b JOIN cubes c ON c.id = b.cube JOIN houses h ON h.id = c.house WHERE b.student = st.id AND b."left" IS NULL LIMIT 1) AS sleeps,
           (SELECT b.cube FROM beds b WHERE b.student = st.id AND b."left" IS NULL LIMIT 1) AS sleeps_in
         FROM students st
         WHERE ${_candidateWhere(moving)}
         ORDER BY st.name, st.id LIMIT ? OFFSET ?''',
    [..._candidateArgs(cube, moving, q), limit, offset],
  ))
    Candidate(hexOf(r['id']), r['name'] as String, (r['number'] as int?) ?? 0, (r['klass'] as String?) ?? '', r['photo'] as int?, r['sleeps'] as String?, r['sleeps_in'] == null ? null : hexOf(r['sleeps_in'])),
];

/// Students who are boarders and have no bed: what the "No bed" count and filter show.
int boardersWithoutBed(Db db) => db.count('SELECT count(*) FROM students st WHERE st.status = 0 AND $boarderSql = 1 AND NOT $hasBedSql');
