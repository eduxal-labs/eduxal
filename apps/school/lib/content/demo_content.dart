// Sample published content for the demo build and tests: one lesson with every block kind and
// questions that use every answer space, in the agreed format.

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:eduxal_core/content.dart';
import 'package:eduxal_core/eduxal_core.dart' show Json;
import 'store.dart';

const demoLessonId = '6763a1f0a1b2c3d4e5f60001';
const demoFigure = '6763a1f0a1b2c3d4e5f6f001';

/// A demo video; its bytes come from the file named by EDUXAL_DEMO_VIDEO (demo builds only), else it stays a poster.
const demoVideo = '6763a1f0a1b2c3d4e5f6f002';
/// School questions made in the demo, by `id/version`.
final demoOwn = <String, Json>{};

const _v = '6763a1f0a1b2c3d4e5f6aa01';

/// The demo's i-th question, for rows that point at one.
(String id, String version, String lesson, int marks) demoQuestion(int i) => (_q(i), _v, demoLessonId, Question.of(demoQuestions[i]).marks);

String _q(int i) => '6763a1f0a1b2c3d4e5f6${(0x100 + i).toRadixString(16).padLeft(4, '0')}';

TopicContent demoTopic(String topic) => TopicContent(
  [Published(id: demoLessonId, version: _v, name: 'Adding fractions', position: 1)],
  [for (var i = 0; i < demoQuestions.length; i++) Published(id: _q(i), version: _v, lesson: demoLessonId, marks: Question.of(demoQuestions[i]).marks, difficulty: i % 3)],
);

Json demoVersion(String kind, String id) {
  if (kind == 'lessons') return demoLesson;
  final own = demoOwn.entries.where((e) => e.key.startsWith('$id/')).firstOrNull;
  if (own != null) return own.value;
  final i = int.parse(id.substring(20), radix: 16) - 0x100;
  return demoQuestions[i.clamp(0, demoQuestions.length - 1)];
}

Uint8List? demoMedia(String id) {
  if (id == demoFigure) return Uint8List.fromList(utf8.encode(_svg));
  if (id == demoVideo) {
    final path = Platform.environment['EDUXAL_DEMO_VIDEO'];
    if (path != null && File(path).existsSync()) return File(path).readAsBytesSync();
  }
  return null;
}

const _svg = '''<svg xmlns="http://www.w3.org/2000/svg" width="320" height="120" viewBox="0 0 320 120">
<rect x="10" y="20" width="140" height="80" fill="#E7F6F3" stroke="#141A4A" stroke-width="2"/>
<line x1="80" y1="20" x2="80" y2="100" stroke="#141A4A" stroke-width="2"/>
<rect x="10" y="20" width="70" height="80" fill="#0BA88F" opacity="0.6"/>
<rect x="170" y="20" width="140" height="80" fill="#E7F6F3" stroke="#141A4A" stroke-width="2"/>
<line x1="216.7" y1="20" x2="216.7" y2="100" stroke="#141A4A" stroke-width="2"/>
<line x1="263.3" y1="20" x2="263.3" y2="100" stroke="#141A4A" stroke-width="2"/>
<rect x="170" y="20" width="46.7" height="80" fill="#0BA88F" opacity="0.6"/>
</svg>''';

final Json demoLesson = {
  'title': 'Adding fractions',
  'objectives': ['Add fractions with different denominators', r'Write answers like $1\frac{5}{12}$ as mixed numbers'],
  'media': {
    demoFigure: {'kind': 'image', 'type': 'image/svg+xml', 'width': 320, 'height': 120, 'alt': 'One half and one third of a bar'},
    demoVideo: {'kind': 'video', 'type': 'video/mp4', 'width': 1280, 'height': 720, 'seconds': 8, 'poster': demoFigure},
  },
  'blocks': [
    {'type': 'heading', 'text': 'Introduction', 'level': 1},
    {'type': 'text', 'text': r'To add $\frac{1}{2}$ and $\frac{1}{3}$ we first make the pieces the **same size**. The bottom number is the *denominator*.'},
    {'type': 'image', 'media': demoFigure, 'caption': 'One half and one third'},
    {'type': 'video', 'media': demoVideo, 'caption': 'Watch: cutting a bar into sixths'},
    {'type': 'heading', 'text': 'Common denominators', 'level': 2},
    {'type': 'text', 'text': 'Steps:\n\n1. Find a number both denominators divide into.\n2. Rewrite each fraction.\n3. Add the tops.'},
    {'type': 'example', 'title': 'Worked example', 'text': r'$$\frac{1}{2}+\frac{1}{3}=\frac{3}{6}+\frac{2}{6}=\frac{5}{6}$$'},
    {
      'type': 'text',
      'text':
          '| Fraction | Sixths |\n|---|---|\n| '
          r'$\frac{1}{2}$ | $\frac{3}{6}$ |'
          '\n| '
          r'$\frac{1}{3}$ | $\frac{2}{6}$ |',
    },
    {'type': 'note', 'text': r'Never add the denominators: $\frac{1}{2}+\frac{1}{3}$ is not $\frac{2}{5}$.'},
  ],
};

final List<Json> demoQuestions = [
  {
    'stem': r'A tank holds $2\frac{1}{2}$ litres of water. Amina pours in $\frac{3}{4}$ of a litre more.',
    'media': {
      demoFigure: {'kind': 'image', 'type': 'image/svg+xml', 'alt': 'Bars'},
    },
    'figures': [demoFigure],
    'parts': [
      {
        'label': 'a',
        'text': 'How much water is in the tank now?',
        'marks': 2,
        'answer': r'$3\frac{1}{4}$',
        'rubric': [
          {'marks': 1, 'point': 'common denominator 4'},
          {'marks': 1, 'point': r'$3\frac{1}{4}$ litres'},
        ],
        'space': [
          {'kind': 'lines', 'lines': 3},
          {'kind': 'answer', 'before': 'Answer =', 'after': 'litres', 'width': 'short'},
        ],
      },
      {
        'label': 'b',
        'text': 'Which is bigger?',
        'marks': 1,
        'options': [r'$\frac{3}{4}$', r'$\frac{2}{3}$', 'They are equal'],
        'answer': 0,
        'rubric': [
          {'marks': 1, 'point': 'option A'},
        ],
      },
    ],
  },
  {
    'stem': r'Work out $\frac{5}{6} - \frac{1}{4}$. Write each digit in a box.',
    'parts': [
      {
        'text': '',
        'marks': 2,
        'answer': '7/12',
        'rubric': [
          {'marks': 2, 'point': '7/12'},
        ],
        'space': [
          {'kind': 'grid', 'rows': 4},
          {'kind': 'digits', 'count': 4, 'decimal': 1},
        ],
      },
    ],
  },
  {
    'stem': r'Plot the line $y = 2x + 1$ for $x$ from $-2$ to $3$.',
    'parts': [
      {
        'text': '',
        'marks': 3,
        'answer': 'a straight line through (0, 1) and (1, 3)',
        'rubric': [
          {'marks': 1, 'point': 'points plotted'},
          {'marks': 1, 'point': 'straight line'},
          {'marks': 1, 'point': 'labelled'},
        ],
        'space': [
          {
            'kind': 'graph',
            'width': 10,
            'height': 8,
            'x': {'min': -2, 'max': 3, 'step': 1, 'label': 'x'},
            'y': {'min': -3, 'max': 7, 'step': 1, 'label': 'y'},
          },
        ],
      },
    ],
  },
  {
    'stem': r'Complete the table of equivalent fractions, then mark $\frac{3}{4}$ on the number line.',
    'parts': [
      {
        'label': 'a',
        'text': 'Fill in the blanks.',
        'marks': 2,
        'answer': '2/4, 6/8',
        'rubric': [
          {'marks': 1, 'point': '2/4'},
          {'marks': 1, 'point': '6/8'},
        ],
        'space': [
          {
            'kind': 'table',
            'columns': ['Fraction', 'Halves', 'Quarters', 'Eighths'],
            'rows': 2,
            'cells': [
              ['1/2', '1/2', null, '4/8'],
              ['3/4', '-', '3/4', null],
            ],
          },
        ],
      },
      {
        'label': 'b',
        'text': r'Mark $\frac{3}{4}$ with an arrow.',
        'marks': 1,
        'answer': '0.75',
        'rubric': [
          {'marks': 1, 'point': 'arrow at 0.75'},
        ],
        'space': [
          {'kind': 'numberline', 'min': 0, 'max': 1, 'step': 0.25},
        ],
      },
      {
        'label': 'c',
        'text': r'Draw a shape and shade $\frac{1}{4}$ of it.',
        'marks': 1,
        'answer': 'any shape, a quarter shaded',
        'rubric': [
          {'marks': 1, 'point': 'quarter shaded'},
        ],
        'space': [
          {'kind': 'box', 'height': 6, 'width': 'half'},
        ],
      },
    ],
  },
];
