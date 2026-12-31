// Print and save: each part prints through the shared preview (what is seen is what is printed), and a class's mark list is saved as a
// spreadsheet file.

import 'dart:typed_data';

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare, Stat;
import 'package:material_ui/material_ui.dart' hide Icons;

import '../../screens/fin_pdf.dart' as fin show saveFile, xlsxOf;
import '../../ui/pdf_preview.dart';
import '../dataset.dart';
import '../engine.dart';
import '../export.dart';
import '../pdf.dart';
import 'env.dart';

/// The print button of the page's bar: opens the preview of what the part on show makes.
class PrintButton extends StatelessWidget {
  const PrintButton({super.key, required this.env, required this.tab});
  final Env env;
  final PageTab tab;

  @override
  Widget build(BuildContext context) {
    final job = printJob(env, tab);
    if (job == null) return const SizedBox.shrink();
    return Tooltip(
      message: 'Print or save as PDF',
      child: IconButton(
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        icon: const Icon(LucideIcons.printer),
        onPressed: () => openPdfPreview(context, title: job.title, file: job.file, make: job.make),
      ),
    );
  }
}

/// The mark list of a class as a spreadsheet file.
Future<void> saveMarkList(BuildContext context, {required Dataset ds, required GradeResult g, required ClassResult cr, required List<String> subjects, GradeResult? before, required String exam}) {
  final t = markTable(ds, g, cr, subjects, before: before);
  final Uint8List bytes = fin.xlsxOf('Mark list', t.heads, t.rows);
  return fin.saveFile(context, title: 'Save the mark list', name: '${cr.cls.name} $exam mark list.xlsx', bytes: bytes, extensions: const ['xlsx'], said: 'Mark list saved.');
}
