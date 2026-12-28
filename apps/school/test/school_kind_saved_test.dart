import 'package:eduxal_school/data/db.dart';
import 'package:eduxal_school/data/user_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('schools saved before the Test flag still read: kind 2 is a Test school, never a normal one', () {
    final db = Db.memory();
    // the table as an older app saved it: no test column
    db.execute('''CREATE TABLE schools (id TEXT PRIMARY KEY, name TEXT NOT NULL, slug TEXT, kind INTEGER, country TEXT,
      owner INTEGER NOT NULL DEFAULT 0, membership INTEGER NOT NULL, status INTEGER, logo INTEGER, joined INTEGER, created INTEGER)''');
    db.execute("INSERT INTO schools (id, name, kind, membership) VALUES ('a', 'Old test', 2, 1), ('b', 'Offline', 0, 1), ('c', 'Online', 1, 1)");
    final store = UserStore(db);
    final rows = {for (final r in store.schools()) r['id'] as String: r};
    expect((rows['a']!['kind'], rows['a']!['test']), (0, 1), reason: 'an old Test school: Offline type, Test on');
    expect((rows['b']!['kind'], rows['b']!['test']), (0, 0));
    expect((rows['c']!['kind'], rows['c']!['test']), (1, 0));
    expect(store.school('a')!['test'], 1);
    expect(store.school('zz'), isNull);
  });

  test('the list from the server is kept as kind and test, old answers too', () {
    final store = UserStore(Db.memory());
    store.setSchools([
      {'school': 'a', 'name': 'New online test', 'kind': 1, 'test': 1, 'membership': 1, 'status': 1},
      {'school': 'b', 'name': 'Older server test', 'kind': 2, 'previous_kind': 1, 'status': 1},
      {'school': 'c', 'name': 'Older server offline', 'kind': 0, 'status': 1},
    ]);
    final rows = {for (final r in store.schools()) r['id'] as String: r};
    expect((rows['a']!['kind'], rows['a']!['test']), (1, 1));
    expect((rows['b']!['kind'], rows['b']!['test']), (1, 1), reason: 'type from previous_kind');
    expect((rows['c']!['kind'], rows['c']!['test']), (0, 0));
    expect(rows['a']!.containsKey('previous_kind'), isFalse);
  });
}
