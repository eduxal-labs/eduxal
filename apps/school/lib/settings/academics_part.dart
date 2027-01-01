// Settings > Academics: the entries the academics part makes (School calendar, Promotion, Grading: settings/academic_settings.dart), then Subjects.

import 'package:material_ui/material_ui.dart' hide Icons;

import '../screens/subjects.dart' show mayManageSubjects;
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'academic_settings.dart';
import 'lesson_limits.dart';
import 'settings_page.dart';
import 'subjects_grades.dart';

class AcademicsPart extends StatefulWidget {
  const AcademicsPart({super.key, this.sub});

  /// 'subjects' opens the list of grades at once (an old link to Subjects, or search).
  final String? sub;
  @override
  State<AcademicsPart> createState() => _AcademicsPartState();
}

class _AcademicsPartState extends State<AcademicsPart> {
  bool _opened = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.sub == 'subjects' && !_opened) {
      _opened = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) go(context, const SubjectsGradesPage());
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final entries = academicSettings(context);
    final a = School.of(context).access;
    final subjects = mayManageSubjects(a) || a.anywhere('settings', 'caps');
    return SettingsPage(
      children: [
        if (entries.isNotEmpty) Group(title: '', top: 6, children: entries),
        const LessonLimits(),
        const SubjectsEntry(),
        if (entries.isEmpty && !subjects) const Note('Nothing in Academics is yours to change yet.', tint: Tint.muted),
      ],
    );
  }
}
