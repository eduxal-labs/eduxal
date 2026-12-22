// Pieces shared by the Staff, Departments, Roles and Hiring pages: a detail panel kept in step with the
// route, a reloadable fetch, custom form frames (a dialog on desktop, a bottom sheet on phones), a
// controlled select, choice chips and a curriculum cascade picker.

import 'package:eduxal_core/eduxal_core.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import '../api.dart';
import '../nav.dart';

const day = 86400000;

/// An input error shown in a form, like the API's own.
ApiError bad(String message) => ApiError(400, 'invalid_field', message);

/// A path with a query string, leaving out empty values.
String withQuery(String path, Map<String, String?> query) {
  final q = <String, String>{
    for (final e in query.entries)
      if (e.value != null && e.value!.isNotEmpty) e.key: e.value!,
  };
  return Uri(path: path, queryParameters: q.isEmpty ? null : q).toString();
}

/// The caller's own user id.
String? myId(Json? account) => account?.s('id');

// ---------- loading ----------

/// Data loaded for a page or panel. Keeps the last data while reloading; `data` can be set after a change.
class Fetched<T> extends ChangeNotifier {
  Fetched(this._load, {bool start = true}) {
    if (start) load();
  }

  final Future<T> Function() _load;
  T? data;
  Object? error;
  int _seq = 0;
  bool _disposed = false;

  bool get ready => data != null;

  Future<void> load({bool quiet = false}) async {
    final seq = ++_seq;
    if (!quiet) {
      error = null;
      _notify();
    }
    try {
      final d = await _load();
      if (seq != _seq) return;
      data = d;
      error = null;
    } catch (e) {
      if (seq != _seq) return;
      if (quiet && data != null) {
        toastError(e);
      } else {
        error = e;
      }
    }
    _notify();
  }

  void set(T value) {
    data = value;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// Error, skeleton or content for a [Fetched].
class FetchedView<T> extends StatelessWidget {
  const FetchedView({super.key, required this.fetched, required this.builder, this.rows = 5, this.height = 52});
  final Fetched<T> fetched;
  final Widget Function(BuildContext context, T data) builder;
  final int rows;
  final double height;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: fetched,
    builder: (c, _) {
      if (fetched.data != null) return builder(c, fetched.data as T);
      if (fetched.error != null) return ErrorState(error: fetched.error, retry: fetched.load);
      return Skeleton(rows: rows, height: height);
    },
  );
}

// ---------- detail panel tied to the route ----------

/// Shows a detail panel (side panel on desktop, full page on phones) while the route names an item, and goes
/// back to the list's address when the person closes it.
class RoutePanel {
  RoutePanel(this.host);
  final State host;
  String? _id;
  int _seq = 0;
  Route<dynamic>? _route;

  String? get id => _id;

  void show(String? id, {required String title, required Widget Function(String id) body, required String Function() closeTo, bool wide = false}) {
    if (id == _id) return;
    _drop();
    _id = id;
    if (id == null) return;
    final seq = _seq;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!host.mounted || seq != _seq) return;
      await openPanel<void>(
        host.context,
        title: title,
        wide: wide,
        builder: (c) {
          _route = ModalRoute.of(c);
          return body(id);
        },
      );
      // Closed by the route changing or by leaving the page: nothing more to do.
      if (seq != _seq || !host.mounted) return;
      _seq++;
      _id = null;
      _route = null;
      // Back to where the person opened it from (e.g. Home), else the list.
      host.context.go(trailBack() ?? closeTo());
    });
  }

  /// Closes the panel without changing the address (before going elsewhere).
  void close() {
    _drop();
    _id = null;
  }

  void _drop() {
    _seq++;
    final r = _route;
    _route = null;
    if (r == null) return;
    // Not during a build: the navigator may be an ancestor of the page being built.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (r.isActive) r.navigator?.removeRoute(r);
    });
  }

  void dispose() => _drop();
}

// ---------- custom forms ----------

/// A form that needs more than [openForm] offers: a dialog on desktop, a bottom sheet on phones.
Future<T?> showSheet<T>(BuildContext context, WidgetBuilder builder, {double maxWidth = 520}) {
  if (isWide(context)) {
    return showDialog<T>(
      context: context,
      barrierDismissible: false,
      builder: (c) => Dialog(
        insetPadding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: builder(c),
        ),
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

/// Busy and error state for a custom form; `run` shows a thrown error in the form.
mixin SheetForm<W extends StatefulWidget> on State<W> {
  bool busy = false;
  String? error;

  void fail(String message) => setState(() => error = message);

  Future<void> run(Future<void> Function() work) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await work();
    } catch (e) {
      if (mounted) setState(() => error = errorText(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }
}

/// Title, intro, fields, error and Cancel / submit, laid out like [openForm].
class FormFrame extends StatefulWidget {
  const FormFrame({
    super.key,
    required this.title,
    this.intro,
    required this.children,
    this.error,
    this.busy = false,
    required this.submit,
    required this.onSubmit,
    this.busyText = 'Working…',
    this.danger = false,
    this.footer,
    this.dirty = false,
  });

  /// Something was typed or chosen: Close, Cancel and Back ask before throwing it away (as openForm).
  final bool dirty;

  /// Shown under the buttons (e.g. a link to another way of doing it).
  final Widget? footer;
  final String title;
  final String? intro;
  final List<Widget> children;
  final String? error;
  final bool busy;
  final String submit;
  final String busyText;
  final VoidCallback? onSubmit;
  final bool danger;

  @override
  State<FormFrame> createState() => _FormFrameState();
}

/// Every text typed in the form (any TextField inside it), to tell whether something would be lost.
List<String> _texts(Element root) {
  final out = <String>[];
  void visit(Element e) {
    final w = e.widget;
    if (w is EditableText) out.add(w.controller.text);
    e.visitChildren(visit);
  }

  root.visitChildren(visit);
  return out;
}

class _FormFrameState extends State<FormFrame> {
  List<String>? _start;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _start = _texts(context as Element);
    });
  }

  bool get _dirty {
    if (widget.dirty) return true;
    final start = _start;
    if (start == null) return false;
    final now = _texts(context as Element);
    if (now.length != start.length) return now.any((t) => t.trim().isNotEmpty);
    for (var k = 0; k < now.length; k++) {
      if (now[k] != start[k]) return true;
    }
    return false;
  }

  Future<void> _leave(BuildContext context) async {
    if (widget.busy) return;
    if (!_dirty || await confirmDiscard(context, widget.title)) {
      if (context.mounted) Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) _leave(context);
    },
    child: _body(context),
  );

  Widget _body(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(22, 18, 22, 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(child: Text(widget.title, style: Ex.heading(size: 19))),
            IconButton(tooltip: 'Close', onPressed: widget.busy ? null : () => _leave(context), icon: const Icon(Icons.close)),
          ],
        ),
        if (widget.intro != null) ...[const SizedBox(height: 6), Text(widget.intro!, style: Ex.text(size: 14, color: Ex.muted, height: 1.45))],
        const SizedBox(height: 10),
        for (final c in widget.children) Padding(padding: const EdgeInsets.symmetric(vertical: 7), child: c),
        if (widget.error != null) ErrorBox(widget.error!),
        const SizedBox(height: 16),
        Wrap(
          alignment: WrapAlignment.end,
          spacing: 10,
          runSpacing: 10,
          children: [
            OutlinedButton(onPressed: widget.busy ? null : () => _leave(context), child: const Text('Cancel')),
            FilledButton(
              onPressed: widget.busy ? null : widget.onSubmit,
              style: widget.danger ? FilledButton.styleFrom(backgroundColor: Ex.redInk) : null,
              child: Text(widget.busy ? widget.busyText : widget.submit),
            ),
          ],
        ),
        if (widget.footer != null) ...[const SizedBox(height: 14), widget.footer!],
      ],
    ),
  );
}

class ErrorBox extends StatelessWidget {
  const ErrorBox(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: Ex.redSoft, borderRadius: BorderRadius.circular(10)),
      child: Row(
        children: [
          const Icon(Icons.error_outline, size: 18, color: Ex.redInk),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: Ex.text(size: 13.5, color: Ex.redInk)),
          ),
        ],
      ),
    ),
  );
}

/// A muted line of help or state under a field or block.
class Hint extends StatelessWidget {
  const Hint(this.text, {super.key, this.icon});
  final String text;
  final IconData? icon;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (icon != null) ...[
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(icon, size: 15, color: Ex.muted),
          ),
          const SizedBox(width: 6),
        ],
        Expanded(child: Text(text, style: Ex.mutedSmall)),
      ],
    ),
  );
}

/// A small label over a group of fields.
class GroupLabel extends StatelessWidget {
  const GroupLabel(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(text, style: Ex.text(size: 14, weight: FontWeight.w600)),
  );
}

/// A drop-down whose value follows the state (unlike a form field's initial value).
class SelectBox<T> extends StatelessWidget {
  const SelectBox({super.key, this.label, required this.value, required this.options, required this.onChanged, this.hint});
  final String? label;
  final T value;
  final List<(T, String)> options;
  final ValueChanged<T>? onChanged;
  final String? hint;
  // As the web's .field: the label sits above the select and the hint below it, not inside.
  @override
  Widget build(BuildContext context) {
    final box = InputDecorator(
      decoration: const InputDecoration(contentPadding: EdgeInsets.fromLTRB(12, 11, 10, 11)),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: options.any((o) => o.$1 == value) ? value : null,
          isExpanded: true,
          isDense: true,
          // As the web's select: plain 15px text and a small chevron.
          style: Ex.text(size: 15),
          icon: const Icon(LucideIcons.chevronDown, size: 18, color: Ex.muted),
          borderRadius: BorderRadius.circular(12),
          dropdownColor: Ex.white,
          items: [
            for (final o in options)
              DropdownMenuItem(
                value: o.$1,
                child: Text(o.$2, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: onChanged == null
              ? null
              : (v) {
                  if (v is T) onChanged!(v);
                },
        ),
      ),
    );
    if (label == null && hint == null) return box;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (label != null) FieldLabel(label!),
        box,
        if (hint != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(hint!, style: Ex.mutedSmall),
          ),
      ],
    );
  }
}

/// A form field's label above its input, as the web's `.field label`: bold, with "(optional)" muted.
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key, this.optional = false});
  final String text;
  final bool optional;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text.rich(
      TextSpan(
        children: [
          TextSpan(text: text),
          if (optional)
            TextSpan(
              text: ' (optional)',
              style: Ex.text(size: 14, color: Ex.muted),
            ),
        ],
      ),
      style: Ex.text(size: 14, weight: FontWeight.w600),
    ),
  );
}

/// One of a few choices as chips (wraps on phones, unlike a segmented button).
class ChoiceRow<T> extends StatelessWidget {
  const ChoiceRow({super.key, required this.value, required this.options, required this.onChanged});
  final T value;
  final List<(T, String)> options;
  final ValueChanged<T> onChanged;
  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [for (final o in options) ChoiceChip(label: Text(o.$2), selected: o.$1 == value, onSelected: (_) => onChanged(o.$1))],
  );
}

/// One of a few choices as radio buttons in a wrapping row, as the web's `.seg`.
class RadioRow<T> extends StatelessWidget {
  const RadioRow({super.key, required this.value, required this.options, required this.onChanged});
  final T value;
  final List<(T, String)> options;
  final ValueChanged<T> onChanged;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Wrap(
      spacing: 16,
      runSpacing: 6,
      children: [
        for (final o in options)
          Semantics(
            inMutuallyExclusiveGroup: true,
            checked: o.$1 == value,
            child: InkWell(
              borderRadius: BorderRadius.circular(6),
              onTap: () => onChanged(o.$1),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 18,
                      height: 18,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Ex.white,
                        border: Border.all(color: o.$1 == value ? Ex.ink : Ex.line3, width: o.$1 == value ? 2 : 1.5),
                      ),
                      child: o.$1 == value
                          ? Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(shape: BoxShape.circle, color: Ex.ink),
                            )
                          : null,
                    ),
                    const SizedBox(width: 8),
                    Text(o.$2, style: Ex.text(size: 14)),
                  ],
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

/// A titled block of a detail panel, with lines between its rows.
class DetailBlock extends StatelessWidget {
  const DetailBlock({super.key, required this.title, this.count, this.trailing, required this.children, this.empty});
  final String title;
  final int? count;
  final Widget? trailing;
  final List<Widget> children;
  final String? empty;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SectionTitle(count == null ? title : '$title  ${n(count!)}', trailing: trailing),
      if (children.isEmpty && empty != null) Text(empty!, style: Ex.mutedSmall),
      ...children,
    ],
  );
}

/// A round icon used at the start of rows (department, role, holder).
class RowIcon extends StatelessWidget {
  const RowIcon(this.icon, {super.key, this.tone = Tone.info, this.size = 36});
  final IconData icon;
  final Tone tone;
  final double size;
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    // The web's .row-icon: a rounded square (10 px corners; 14 px for the big 56 px one).
    decoration: BoxDecoration(color: tone.bg, borderRadius: BorderRadius.circular(size >= 50 ? 14 : 10)),
    child: Icon(icon, size: size >= 50 ? 24 : (size * 0.5).clamp(14, 20).toDouble(), color: tone.fg),
  );
}

/// Padding and scroll for a detail panel's body.
class PanelBody extends StatelessWidget {
  const PanelBody({super.key, required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) =>
      ListView(padding: EdgeInsets.fromLTRB(isWide(context) ? 22 : 16, isWide(context) ? 22 : 16, isWide(context) ? 22 : 16, 32), children: children);
}

/// Avatar or icon, name, lines under it and chips: the top of a detail panel.
class PanelHead extends StatelessWidget {
  const PanelHead({super.key, required this.leading, required this.title, this.lines = const [], this.chips = const []});
  final Widget leading;
  final String title;
  final List<Widget> lines;
  final List<Widget> chips;
  @override
  // Leaves room on the right for the panel's close button, as the web's drawer head does.
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12, right: 48),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        leading,
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SelectableText(title, style: Ex.heading(size: 21)),
              for (final l in lines)
                Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: DefaultTextStyle.merge(style: Ex.mutedSmall, child: l),
                ),
              if (chips.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Wrap(spacing: 6, runSpacing: 6, children: chips),
                ),
            ],
          ),
        ),
      ],
    ),
  );
}

/// Actions under a panel head: icon buttons for minor actions, labelled buttons for decisions.
class Toolbar extends StatelessWidget {
  const Toolbar({super.key, required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();
    final wide = isWide(context);
    final items = compactActions(context, children);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      // Phones keep the actions on the right, clear of the text; wider screens line them up as the web does.
      child: SizedBox(
        width: double.infinity,
        child: Wrap(
          alignment: wide ? WrapAlignment.start : WrapAlignment.end,
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: items,
        ),
      ),
    );
  }
}

/// Phones: labelled buttons stay; as the web's ActionBar in toolbars, up to four icon buttons all show,
/// and with five or more the first three show and the rest go into a ⋯ menu. Wide screens get [children] unchanged.
List<Widget> compactActions(BuildContext context, List<Widget> children) {
  if (isWide(context)) return children;
  final tips = [
    for (final c in children)
      if (c is Tip) c else if (c is DangerButton) Tip(icon: c.icon, label: c.label, danger: true, onPressed: c.onPressed),
  ];
  if (tips.length <= 4) return children;
  return [
    TipGroup(tips: tips, keep: 3, spacing: 6),
    for (final c in children)
      if (c is! Tip && c is! DangerButton) c,
  ];
}

/// An outlined button in the danger colour.
class DangerButton extends StatelessWidget {
  const DangerButton({super.key, required this.icon, required this.label, this.onPressed});
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  @override
  // Icon only with its name as the tooltip, as the web's red .ib.
  Widget build(BuildContext context) => Tip(icon: icon, label: label, danger: true, onPressed: onPressed);
}

// ---------- curriculum cascade ----------

const levelLabel = <String, String>{'curriculums': 'Curriculum', 'grades': 'Grade', 'subjects': 'Subject', 'topics': 'Topic', 'lessons': 'Lesson'};

/// Picks curriculum nodes level by level: each select appears once the one above has a pick.
/// `from` is the parent of the first level (null: start at the curriculums).
class NodeCascade extends StatefulWidget {
  const NodeCascade({super.key, required this.levels, this.from, required this.onChanged, required this.placeholder});
  final List<String> levels;
  final ({String level, String id})? from;

  /// The pick at each level (null when none), every time one changes.
  final ValueChanged<List<Json?>> onChanged;

  /// The empty option's text for level i, given its rows (null while loading) and whether loading failed.
  final String Function(int i, List<Json>? rows, bool failed) placeholder;

  @override
  State<NodeCascade> createState() => _NodeCascadeState();
}

class _NodeCascadeState extends State<NodeCascade> {
  late List<Json?> _picks = List.filled(widget.levels.length, null);
  final _rows = <String, Future<List<Json>>>{};

  Future<List<Json>> _load(int i) {
    final level = widget.levels[i];
    final parent = i == 0 ? widget.from : (level: widget.levels[i - 1], id: _picks[i - 1]!.str('id'));
    final key = '$i:${parent?.id ?? ''}';
    return _rows.putIfAbsent(key, () {
      final f = parent == null ? api.curriculums() : api.children(parent.level, parent.id, level);
      f.catchError((Object _) {
        _rows.remove(key);
        return <Json>[];
      });
      return f;
    });
  }

  void _pick(int i, Json? row) {
    setState(() {
      _picks = [for (var k = 0; k < _picks.length; k++) k < i ? _picks[k] : (k == i ? row : null)];
    });
    widget.onChanged(_picks);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (var i = 0; i < widget.levels.length; i++)
        if (i == 0 || _picks[i - 1] != null)
          Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0 : 8),
            child: FutureBuilder<List<Json>>(
              key: ValueKey('$i:${i == 0 ? '' : _picks[i - 1]!.str('id')}'),
              future: _load(i),
              builder: (c, s) {
                final rows = s.data;
                return SelectBox<String>(
                  value: _picks[i]?.str('id') ?? '',
                  options: [
                    ('', widget.placeholder(i, s.connectionState == ConnectionState.done ? rows : null, s.hasError)),
                    for (final r in rows ?? <Json>[]) (r.str('id'), r.str('name')),
                  ],
                  onChanged: (v) => _pick(i, (rows ?? <Json>[]).where((r) => r.str('id') == v).firstOrNull),
                );
              },
            ),
          ),
    ],
  );
}
