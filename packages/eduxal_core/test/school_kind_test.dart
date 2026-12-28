import 'package:eduxal_core/eduxal_core.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('names and choices are only Offline and Online', () {
    expect([for (final k in [0, 1]) schoolKindName(k)], ['Offline', 'Online']);
    expect(schoolKindName(2), 'Other', reason: 'Test is a flag, not a type');
    expect(schoolKindName(9), 'Other');
    expect(schoolKindName(null), 'Other');
    expect(schoolKindChoices.map((c) => c.$2), ['Offline', 'Online']);
  });

  test('hasOnline is kind 1 and hasOffline is kind 0', () {
    expect(hasOnline(kindOnline), isTrue);
    expect(hasOnline(kindOffline), isFalse);
    expect(hasOffline(kindOffline), isTrue);
    expect(hasOffline(kindOnline), isFalse);
    expect(hasOnline(2) || hasOffline(2) || hasOnline(null) || hasOffline(null), isFalse);
  });

  test('the new shape: kind and test are independent', () {
    expect(readSchoolKind({'kind': 0, 'test': 0}), (kind: 0, test: false));
    expect(readSchoolKind({'kind': 0, 'test': 1}), (kind: 0, test: true));
    expect(readSchoolKind({'kind': 1, 'test': 0}), (kind: 1, test: false));
    expect(readSchoolKind({'kind': 1, 'test': 1}), (kind: 1, test: true));
    expect(readSchoolKind({'kind': 1}), (kind: 1, test: false), reason: 'an older server says nothing about test');
    expect(readSchoolKind(null), (kind: null, test: false));
    expect(readSchoolKind({}), (kind: null, test: false));
    expect(isTest({'kind': 1, 'test': 1}), isTrue);
    expect(isTest({'kind': 1}), isFalse);
  });

  test('older servers and saved data: kind 2 with no test is a Test school, never a normal one', () {
    expect(readSchoolKind({'kind': 2, 'previous_kind': 1}), (kind: 1, test: true));
    expect(readSchoolKind({'kind': 2, 'previous_kind': 0}), (kind: 0, test: true));
    expect(readSchoolKind({'kind': 2}), (kind: 0, test: true), reason: 'no previous_kind: Offline');
    expect(readSchoolKind({'kind': 2, 'previous_kind': null}), (kind: 0, test: true));
    expect(readSchoolKind({'kind': 2, 'previous_kind': 2}), (kind: 0, test: true));
    expect(readSchoolKind({'kind': 2, 'test': 1}), (kind: 0, test: true), reason: 'kind 2 is never a type');
    expect(readSchoolKind({'kind': 2, 'test': 0}), (kind: 0, test: false));
    expect(readSchoolKind({'kind': '2'}), (kind: 0, test: true));
  });

  test('normalizeSchool gives kind 0 or 1, test 0 or 1, and drops previous_kind', () {
    expect(normalizeSchool({'id': 'a', 'kind': 2, 'previous_kind': 1}), {'id': 'a', 'kind': 1, 'test': 1});
    expect(normalizeSchool({'id': 'a', 'kind': 0, 'previous_kind': null, 'name': 'X'}), {'id': 'a', 'kind': 0, 'test': 0, 'name': 'X'});
    expect(normalizeSchool({'id': 'a', 'kind': 1, 'test': 1}), {'id': 'a', 'kind': 1, 'test': 1});
    expect(normalizeSchool({'id': 'a', 'name': 'No type'}), {'id': 'a', 'name': 'No type'}, reason: 'a row that says nothing stays so');
    expect(normalizeSchool({'kind': 2, 'test': null}), {'kind': 0, 'test': 1});
  });
}
