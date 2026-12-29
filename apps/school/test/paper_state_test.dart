import 'dart:convert';

import 'package:eduxal_school/content/paper_state.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, Object?> sheet(int page, int pages, int questions, List<String?> ids, {int status = 1}) => {
  'page': page,
  'pages': pages,
  'questions': questions,
  'status': status,
  'cuts': jsonEncode([for (final i in ids) [i, i == null ? null : 'v']]),
};

void main() {
  test('nothing is missing from a whole paper', () {
    final s = paperState([sheet(1, 2, 3, ['a', 'b']), sheet(2, 2, 3, [null, 'c'])]);
    expect(s.complete, isTrue);
    expect(s.message, isNull);
  });

  test('a page that is not here is named, with how long the paper is', () {
    expect(paperState([sheet(1, 3, 4, ['a']), sheet(3, 3, 4, ['d'])]).message, 'Page 2 of 3 is missing');
    expect(paperState([sheet(1, 5, 9, ['a'])]).message, 'Pages 2, 3, 4 and 5 of 5 are missing');
    expect(paperState([sheet(2, 3, 4, ['b']), sheet(3, 3, 4, ['c'])]).message, 'Page 1 of 3 is missing');
    expect(paperState([sheet(1, 3, 4, ['a']), sheet(3, 3, 4, ['d'])]).pages, [2]);
  });

  test('a question is named by its number on the student\'s own paper when the choice is pinned', () {
    final pin = [for (final q in ['a', 'b', 'c', 'd']) (question: q, version: 'v', lesson: null as String?)];
    final s = paperState([sheet(1, 2, 4, ['a', 'b']), sheet(2, 2, 4, [null, 'c'])], pin: pin);
    expect(s.message, 'Question 4 is missing');
    expect(s.questions, [4]);
    final two = paperState([sheet(1, 2, 4, ['a']), sheet(2, 2, 4, [null, 'd'])], pin: pin);
    expect(two.message, 'Questions 2 and 3 are missing');
  });

  test('without a pinned list it still says how many questions are missing', () {
    expect(paperState([sheet(1, 1, 3, ['a', 'b'])]).message, 'A question is missing');
    expect(paperState([sheet(1, 1, 4, ['a', 'b'])]).message, '2 questions are missing');
  });

  test('a pinned list that does not fit the paper is not used to name a question', () {
    final pin = [(question: 'x', version: 'v', lesson: null as String?), (question: 'y', version: 'v', lesson: null as String?), (question: 'z', version: 'v', lesson: null as String?)];
    expect(paperState([sheet(1, 1, 3, ['a', 'b'])], pin: pin).message, 'A question is missing');
  });

  test('an old paper, which does not say how long it is, is not said to lack anything', () {
    final old = {'page': 1, 'pages': null, 'questions': null, 'status': 1, 'cuts': '[["a","v"]]'};
    expect(paperState([old]).known, isFalse);
    expect(paperState([old]).complete, isTrue);
  });

  test('a page that is still being read is not a page of the paper yet', () {
    final s = paperState([sheet(1, 2, 2, ['a']), sheet(2, 2, 2, ['b'], status: 0)]);
    expect(s.message, 'Page 2 of 2 is missing');
  });
}
