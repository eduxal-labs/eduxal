/// Lessons and questions in the agreed content format (Dec 22 2026): the model, the restricted
/// Markdown + LaTeX parser, answer-space geometry in millimetres (shared by screens and paper
/// PDFs), the screen views, and LaTeX to print images. Kept out of the main library because its
/// names (Lesson, Question, Part …) are common.
library;

export 'src/content/model.dart';
export 'src/content/player.dart';
export 'src/content/rich.dart';
export 'src/content/space_geom.dart';
export 'src/content/tex_image.dart';
export 'src/content/views.dart';
