// Where an empty results page sends a person: to filling in the results (lib/exams/fill_results.dart), and in Test schools to the button that fills
// believable marks at once (lib/exams/fill_marks.dart).

import 'package:flutter/widgets.dart';

import '../../ui/scope.dart';
import '../fill_marks.dart' as fill;
import '../fill_results.dart' show FillResultsPage;

/// May this person fill in believable marks at a click? Only in Test schools.
bool mayFillResults(SchoolCtx s) => fill.mayFillMarks(s);

/// Fills in believable marks for the exam, the grade, the class or the subject.
Future<void> fillResults(BuildContext context, {required String exam, String? grade, String? stream, String? subject}) =>
    fill.fillMarks(context, exam: exam, grade: grade, stream: stream, subject: subject);

/// Goes to where the results of this exam are filled in.
Future<void> openFilling(BuildContext context, {required String exam, String? grade, String? stream}) =>
    go<void>(context, FillResultsPage(exam: exam, stream: stream));
