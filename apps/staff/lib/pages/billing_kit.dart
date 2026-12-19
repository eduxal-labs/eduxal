// Layout pieces shared by the billing and AI runs pages: a list with a detail beside it (desktop) or
// in its place (phones), custom form dialogs/sheets, and building addresses with a changed query.

import 'package:eduxal_core/eduxal_core.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

/// `path` with `query`, after applying `changes` (null removes a key).
String withQuery(String path, Map<String, String> query, [Map<String, String?> changes = const {}]) {
  final q = Map<String, String>.of(query);
  changes.forEach((k, v) => v == null || v.isEmpty ? q.remove(k) : q[k] = v);
  return Uri(path: path, queryParameters: q.isEmpty ? null : q).toString();
}

/// A list, and the open item's detail: beside it on desktop, as a full page on phones (back closes it).
class DetailSplit extends StatelessWidget {
  const DetailSplit({super.key, required this.list, this.detail, required this.detailTitle, required this.onClose});

  /// The page's head, filters and rows; laid out in one scrolling column.
  final List<Widget> list;

  /// A scrolling body for the open item, or null when none is open.
  final Widget? detail;
  final String detailTitle;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    if (!wide && detail != null) {
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) onClose();
        },
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(4, 4, 12, 4),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: Ex.line)),
              ),
              child: Row(
                children: [
                  IconButton(tooltip: 'Back', onPressed: onClose, icon: const Icon(Icons.arrow_back)),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(detailTitle, style: Ex.heading(size: 17), overflow: TextOverflow.ellipsis),
                  ),
                ],
              ),
            ),
            Expanded(child: detail!),
          ],
        ),
      );
    }
    final listView = ListView(padding: EdgeInsets.fromLTRB(wide ? 32 : 16, wide ? 28 : 16, wide ? 32 : 16, 40), children: list);
    if (detail == null) {
      return Align(
        alignment: Alignment.topLeft,
        child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 1180), child: listView),
      );
    }
    return LayoutBuilder(
      builder: (context, box) {
        final w = (box.maxWidth * 0.46).clamp(380.0, 600.0);
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: listView),
            Container(
              width: w,
              decoration: const BoxDecoration(
                color: Ex.white,
                border: Border(left: BorderSide(color: Ex.line)),
              ),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.fromLTRB(22, 8, 10, 8),
                    decoration: const BoxDecoration(
                      border: Border(bottom: BorderSide(color: Ex.line)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(detailTitle, style: Ex.heading(size: 16), overflow: TextOverflow.ellipsis),
                        ),
                        IconButton(tooltip: 'Close', onPressed: onClose, icon: const Icon(Icons.close)),
                      ],
                    ),
                  ),
                  Expanded(child: detail!),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Opens a custom form: a centred dialog on desktop, a full-height bottom sheet on phones.
Future<T?> openModal<T>(BuildContext context, WidgetBuilder builder) {
  if (isWide(context)) {
    return showDialog<T>(
      context: context,
      barrierDismissible: false,
      builder: (c) => Dialog(
        insetPadding: const EdgeInsets.all(24),
        child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 560), child: builder(c)),
      ),
    );
  }
  return showModalBottomSheet<T>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    isDismissible: false,
    enableDrag: false,
    builder: (c) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(c).bottom),
      child: builder(c),
    ),
  );
}

/// The frame of a custom form: title and close, an intro, the fields, an error, and Cancel + submit.
class ModalFrame extends StatelessWidget {
  const ModalFrame({
    super.key,
    required this.title,
    this.intro,
    required this.children,
    this.error,
    this.errorAction,
    this.busy = false,
    this.submit,
    this.onSubmit,
    this.actions,
    this.onClose,
  });
  final String title;
  final String? intro;
  final List<Widget> children;
  final String? error;

  /// Shown after the error, e.g. a link to what it is about.
  final Widget? errorAction;
  final bool busy;
  final String? submit;

  /// Null disables the submit button.
  final VoidCallback? onSubmit;

  /// Replaces Cancel + submit.
  final List<Widget>? actions;

  /// Defaults to closing the dialog with no result.
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final close = onClose ?? () => Navigator.of(context).pop();
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 18, 22, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(child: Text(title, style: Ex.heading(size: 19))),
              IconButton(tooltip: 'Close', onPressed: busy ? null : close, icon: const Icon(Icons.close)),
            ],
          ),
          if (intro != null) ...[const SizedBox(height: 6), Text(intro!, style: Ex.text(size: 14, color: Ex.muted, height: 1.45))],
          const SizedBox(height: 10),
          ...children,
          if (error != null) FormError(error!, action: errorAction),
          const SizedBox(height: 16),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 10,
            runSpacing: 10,
            children:
                actions ??
                [
                  OutlinedButton(onPressed: busy ? null : close, child: const Text('Cancel')),
                  FilledButton(onPressed: busy ? null : onSubmit, child: Text(busy ? 'Working…' : (submit ?? 'Save'))),
                ],
          ),
        ],
      ),
    );
  }
}

class FormError extends StatelessWidget {
  const FormError(this.text, {super.key, this.action});
  final String text;
  final Widget? action;
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: 8),
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(color: Ex.redSoft, borderRadius: BorderRadius.circular(10)),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 1),
          child: Icon(Icons.error_outline, size: 18, color: Ex.redInk),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(text, style: Ex.text(size: 13.5, color: Ex.redInk)),
              ?action,
            ],
          ),
        ),
      ],
    ),
  );
}

/// A field's hint line under it.
class Hint extends StatelessWidget {
  const Hint(this.text, {super.key, this.bad = false});
  final String text;
  final bool bad;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 4, left: 2),
    child: Text(text, style: Ex.text(size: 12.5, color: bad ? Ex.redInk : Ex.muted)),
  );
}

/// Label/value pairs in columns that wrap: four across on desktop, two on phones.
class FactGrid extends StatelessWidget {
  const FactGrid(this.facts, {super.key});
  final List<(String, Widget)> facts;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final cols = box.maxWidth >= 480 ? 4 : 2;
      final w = (box.maxWidth - (cols - 1) * 12) / cols;
      return Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          for (final f in facts)
            SizedBox(
              width: w,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(f.$1, style: Ex.text(size: 12.5, color: Ex.muted)),
                  const SizedBox(height: 3),
                  DefaultTextStyle.merge(
                    style: Ex.text(size: 15, weight: FontWeight.w600),
                    child: f.$2,
                  ),
                ],
              ),
            ),
        ],
      );
    },
  );
}

/// A small heading inside a detail, with an optional count.
class BlockTitle extends StatelessWidget {
  const BlockTitle(this.text, {super.key, this.count});
  final String text;
  final String? count;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 22, bottom: 6),
    child: Row(
      children: [
        Text(text, style: Ex.heading(size: 15)),
        if (count != null && count!.isNotEmpty) ...[const SizedBox(width: 6), Text(count!, style: Ex.mutedSmall)],
      ],
    ),
  );
}

/// A row with a line under it, for lines inside a detail.
class LineRow extends StatelessWidget {
  const LineRow({super.key, required this.children, this.strong = false});
  final List<Widget> children;
  final bool strong;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 10),
    decoration: BoxDecoration(
      border: Border(bottom: BorderSide(color: strong ? Ex.line3 : Ex.line2)),
    ),
    child: Row(children: children),
  );
}
