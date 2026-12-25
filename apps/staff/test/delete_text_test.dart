import 'package:flutter_test/flutter_test.dart';
import 'package:eduxal_staff/pages/curriculum.dart';

void main() {
  test('refusal names nodes and lessons in use', () {
    final c = {
      'blocked': true,
      'used': {
        'nodes': [
          {'id': 'a', 'level': 'grades', 'name': 'Grade 4', 'uses': 2},
        ],
        'lessons': [
          {'id': 'b', 'name': 'Fractions', 'uses': 3},
        ],
        'questions': [],
        'trials': 0,
        'unchecked': 0,
      },
    };
    expect(
      deleteRefusal('curriculums', c),
      'Used in schools: Grade 4, Fractions. Retire that lesson instead; everything else inside can be deleted on its own.',
    );
    final nodesOnly = {
      'used': {
        'nodes': [
          {'name': 'Grade 4'},
        ],
        'lessons': [],
        'unchecked': 0,
      },
    };
    expect(deleteRefusal('grades', nodesOnly), contains('Schools build on it, so it stays'));
    expect(
      deleteRefusal('lessons', {
        'used': {
          'lessons': [
            {'name': 'X'},
          ],
          'unchecked': 0,
        },
      }),
      contains('can only be retired'),
    );
    expect(
      deleteUnchecked({
        'used': {'unchecked': 2},
      }),
      isTrue,
    );
    expect(
      deleteRefusal('topics', {
        'used': {'unchecked': 2},
      }),
      contains("couldn't be checked"),
    );
  });

  test('warning lists contents and who loses it', () {
    final c = {'grades': 1, 'subjects': 2, 'lessons': 1, 'questions': 1, 'schools': 2, 'plans': 1, 'subscriptions': 3};
    final lost = deleteContents('grades', c);
    expect(lost, ['2 subjects', '1 lesson', '1 question']);
    final w = deleteWarning('grades', lost, c);
    expect(w, contains('2 schools that adopted the curriculum lose it'));
    expect(w, contains('1 plan and 3 subscriptions lose the deleted grades.'));
    expect(deleteWarning('topics', const [], const {}), contains('Nothing is inside it. No school uses it.'));
  });
}
