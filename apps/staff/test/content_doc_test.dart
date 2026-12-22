// The lesson and question JSON Console writes matches the agreed format (design/content-format.md):
// unused media dropped, single parts unlabelled, marks from marking points, defaults left to the API.

import 'package:eduxal_staff/pages/content_doc.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('lesson: blocks in order, only used media (with a video cover)', () {
    final d = LessonDoc(
      title: ' Adding fractions ',
      objectives: ['add halves', ' '],
      blocks: [
        ContentBlock('heading', text: 'Intro', level: 2),
        ContentBlock('text', text: r'Use $\frac12$'),
        ContentBlock('video', media: 'v1'),
        ContentBlock('example', text: 'Work'),
      ],
      media: {
        'v1': {'kind': 'video', 'type': 'video/mp4', 'poster': 'p1'},
        'p1': {'kind': 'image', 'type': 'image/png'},
        'unused': {'kind': 'image', 'type': 'image/png'},
      },
    );
    final j = writeLesson(d);
    expect(j['title'], 'Adding fractions');
    expect(j['objectives'], ['add halves']);
    expect((j['media'] as Map).keys.toSet(), {'v1', 'p1'});
    expect((j['blocks'] as List).map((b) => b['type']), ['heading', 'text', 'video', 'example']);
    expect((j['blocks'] as List).first, {'type': 'heading', 'text': 'Intro', 'level': 2});
    expect((j['blocks'] as List).last, {'type': 'example', 'text': 'Work'});
    expect(lessonProblem(d), isNull);
    expect(lessonProblem(LessonDoc(title: 'x', objectives: [], blocks: [ContentBlock('image')])), contains('no file'));
    // Read back unchanged.
    expect(writeLesson(readLesson(j)), j);
  });

  test('question: one part has no label, marks are the sum of points', () {
    final d = QuestionDoc(
      stem: r'What is $1+1$?',
      parts: [
        Part(options: ['1', '2'], correct: 1, rubric: [Rubric(marks: 1, point: 'B')]),
      ],
    );
    final j = writeQuestion(d);
    final p = (j['parts'] as List).single as Map;
    expect(p.containsKey('label'), isFalse);
    expect(p['marks'], 1);
    expect(p['answer'], 1);
    expect(p.containsKey('space'), isFalse);
    expect(questionProblem(d), isNull);
  });

  test('question: labelled parts, accepts, spaces, totals', () {
    final d = QuestionDoc(
      stem: 'A tank',
      parts: [
        Part(
          label: 'a',
          text: 'Half?',
          answer: '1.25',
          rubric: [
            Rubric(marks: 1, point: 'halves'),
            Rubric(marks: 2, point: 'answer', accept: ['5/4', ' ']),
          ],
          space: [
            {'kind': 'lines', 'lines': 3},
          ],
        ),
        Part(label: 'b', rubric: [Rubric(marks: 1, point: 'line')]),
      ],
    );
    expect(d.marks, 4);
    final j = writeQuestion(d);
    final a = (j['parts'] as List).first as Map;
    expect(a['label'], 'a');
    expect(a['marks'], 3);
    expect((a['rubric'] as List).last, {
      'marks': 2,
      'point': 'answer',
      'accept': ['5/4'],
    });
    expect(writeQuestion(readQuestion(j)), j);
    // Two parts both labelled "a" are refused before the API sees them.
    d.parts[1].label = 'a';
    expect(questionProblem(d), contains('Two parts'));
  });

  test('nextLabel skips used labels', () {
    expect(nextLabel([Part(label: 'a'), Part(label: 'c')]), 'b');
  });
}
