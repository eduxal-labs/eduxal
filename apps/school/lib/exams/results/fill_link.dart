// Where an empty results page sends a person: to filling in the results. The filling in itself is built elsewhere (lib/exams/fill_marks.dart, which
// gives `fillMarks` and `mayFillMarks` for Test schools); until it is joined to this page the two functions below are small stand-ins, and the joining
// replaces their bodies by those calls.

import 'package:flutter/widgets.dart';

import '../../screens/exam_marks.dart' show ExamPage;
import '../../ui/scope.dart';

/// May this person fill in believable marks at a click? Only in Test schools (stand-in: never).
bool mayFillResults(SchoolCtx s) => false;

/// Fills in believable marks for the exam, the grade, the class or the subject (stand-in: does nothing).
Future<void> fillResults(BuildContext context, {required String exam, String? grade, String? stream, String? subject}) async {}

/// Goes to where the results of this exam are filled in.
Future<void> openFilling(BuildContext context, {required String exam, String? grade, String? stream}) => go<void>(context, ExamPage(exam: exam));
