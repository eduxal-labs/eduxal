// Toasts, form dialogs, confirmations and side panels. On desktop a form is a centred dialog and a
// detail is a side panel; on phones both open as full-height sheets/pages (never a squeezed desktop dialog).

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:flutter/services.dart';

import '../api/client.dart';
import '../theme.dart';
import 'basics.dart';
import 'controls.dart';
import 'pickers.dart';
import 'popover.dart';
import 'time_range.dart';

/// Set as MaterialApp.scaffoldMessengerKey so toasts work from anywhere.
final messengerKey = GlobalKey<ScaffoldMessengerState>();

/// The toast shown now, drawn by [toastHost] above every route (dialogs and side sheets included).
final _toast = ValueNotifier<({String text, bool bad, int id, String? action, VoidCallback? onAction})?>(null);
int _toastIds = 0;
bool _hostMounted = false;

/// MaterialApp(builder: toastHost): draws toasts above all routes, so they show over side sheets and dialogs
/// (a ScaffoldMessenger snackbar sits under them on wide screens).
/// On Android it also keeps the whole app clear of the phone's own buttons ([_ClearOfButtons]).
Widget toastHost(BuildContext context, Widget? child) => _ClearOfButtons(child: Stack(children: [child ?? const SizedBox.shrink(), const _ToastLayer()]));

/// True when the phone is steered by swipes and not by back, home and recents buttons. A button bar is about 48 high (Samsung's too); the swipe
/// line is about 15 to 24, or 0 when hidden. Most swipe navigation also has gesture insets at the left and right, Samsung's "swipe from bottom" has
/// none, so the height decides: up to 26 is a swipe line, a bar between that and 40 is a swipe only when the sides have gesture insets, and in
/// any doubt it is buttons (a strip too much is better than a button under the app).
bool swipeNavigation(MediaQueryData mq) {
  final bottom = mq.padding.bottom > mq.viewPadding.bottom ? mq.padding.bottom : mq.viewPadding.bottom;
  if (bottom <= 26) return true;
  if (bottom >= 40) return false;
  return mq.systemGestureInsets.left > 0 && mq.systemGestureInsets.right > 0;
}

/// Android draws an app under the phone's own controls. With back, home and recents buttons, every page, sheet, dialog and message ends above them
/// (beside them when the phone is on its side), so no page has to think of it; the strip under the buttons is white, as the app's own bar.
/// With swipe navigation there is no strip: the app goes down to the edge, the system bar is see-through, and no page is given the swipe line's
/// inset (so a page that adds the system's inset itself cannot bring the gap back). The camera's cut-out is respected on both.
/// While the keyboard is open, or a video fills the screen, there is no strip.
class _ClearOfButtons extends StatelessWidget {
  const _ClearOfButtons({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (Theme.of(context).platform != TargetPlatform.android) return child;
    final mq = MediaQuery.of(context);
    // No status bar: a video fills the screen, and what is left at the sides is only the camera's cut-out.
    final sides = mq.padding.top > 0;
    final swipe = swipeNavigation(mq);
    final gap = EdgeInsets.only(left: sides ? mq.padding.left : 0, right: sides ? mq.padding.right : 0, bottom: swipe ? 0 : mq.padding.bottom);
    var inner = mq.removePadding(removeLeft: sides, removeRight: sides, removeBottom: true).copyWith(size: gap.deflateSize(mq.size));
    if (swipe) {
      inner = inner.copyWith(viewPadding: inner.viewPadding.copyWith(bottom: 0), systemGestureInsets: inner.systemGestureInsets.copyWith(bottom: 0));
    }
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: swipe
          ? const SystemUiOverlayStyle(
              systemNavigationBarColor: Color(0x00000000),
              systemNavigationBarDividerColor: Color(0x00000000),
              systemNavigationBarContrastEnforced: false,
              systemNavigationBarIconBrightness: Brightness.dark,
            )
          : const SystemUiOverlayStyle(systemNavigationBarIconBrightness: Brightness.dark),
      child: ColoredBox(
        color: Ex.white,
        child: Padding(padding: gap, child: MediaQuery(data: inner, child: child)),
      ),
    );
  }
}

/// A short message. With [action] (one word, e.g. Undo) it carries a button that runs [onAction] and stays a little longer.
void toast(String text, {bool bad = false, String? action, VoidCallback? onAction}) {
  if (_hostMounted) {
    final id = ++_toastIds;
    _toast.value = (text: text, bad: bad, id: id, action: action, onAction: onAction);
    Future.delayed(Duration(milliseconds: bad ? 6000 : (action != null ? 9000 : 3500)), () {
      if (_toast.value?.id == id) _toast.value = null;
    });
    return;
  }
  final m = messengerKey.currentState;
  if (m == null) return;
  m.hideCurrentSnackBar();
  m.showSnackBar(
    SnackBar(
      content: Text(text),
      backgroundColor: bad ? Ex.redInk : Ex.ink,
      duration: Duration(milliseconds: bad ? 6000 : (action != null ? 9000 : 3500)),
      action: action == null ? null : SnackBarAction(label: action, textColor: Colors.white, onPressed: onAction ?? () {}),
    ),
  );
}

class _ToastLayer extends StatefulWidget {
  const _ToastLayer();
  @override
  State<_ToastLayer> createState() => _ToastLayerState();
}

class _ToastLayerState extends State<_ToastLayer> {
  @override
  void initState() {
    super.initState();
    _hostMounted = true;
  }

  @override
  void dispose() {
    _hostMounted = false;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final bottom = MediaQuery.viewInsetsOf(context).bottom + MediaQuery.paddingOf(context).bottom;
    // As the web: at the bottom right on wide screens, at most 420 wide; across the bottom on phones.
    final wide = size.width >= 760;
    return ValueListenableBuilder(
      valueListenable: _toast,
      builder: (context, t, _) => Positioned(
        left: wide ? null : 16,
        right: wide ? 24 : 16,
        bottom: (wide ? 24 : 16) + bottom,
        width: wide ? 420 : null,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          transitionBuilder: (c, a) => FadeTransition(
            opacity: a,
            child: SlideTransition(
              position: Tween(begin: const Offset(0, .25), end: Offset.zero).animate(a),
              child: c,
            ),
          ),
          child: t == null
              ? const SizedBox.shrink()
              : Semantics(
                  key: ValueKey(t.id),
                  liveRegion: true,
                  child: Material(
                    color: t.bad ? Ex.redInk : Ex.ink,
                    borderRadius: BorderRadius.circular(Rad.button),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(Rad.button),
                      onTap: () => _toast.value = null,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                        child: Row(
                          children: [
                            Icon(t.bad ? LucideIcons.circleAlert : LucideIcons.circleCheck, color: Colors.white, size: 18),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(t.text, style: Ex.text(size: 14, color: Colors.white)),
                            ),
                            if (t.action != null)
                              TextButton(
                                style: TextButton.styleFrom(
                                  foregroundColor: Colors.white,
                                  visualDensity: VisualDensity.compact,
                                  padding: const EdgeInsets.symmetric(horizontal: 10),
                                ),
                                onPressed: () {
                                  _toast.value = null;
                                  t.onAction?.call();
                                },
                                child: Text(
                                  t.action!,
                                  style: Ex.text(size: 14, weight: FontWeight.w700, color: Colors.white),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}

void toastError(Object? e) => toast(errorText(e), bad: true);

// ---------- form dialogs ----------

/// [checkbox] is an on/off value, shown as a switch. [times] is a start and an end chosen on wheels (time_range.dart).
enum FieldType { text, tel, email, textarea, select, multi, number, date, dateTime, checkbox, money, times }

class FieldSpec {
  const FieldSpec(
    this.name,
    this.label, {
    this.type = FieldType.text,
    this.options = const [],
    this.value,
    this.required = false,
    this.hint,
    this.placeholder,
    this.max,
    this.alone,
    this.custom,
  });
  final String name;
  final String label;
  final FieldType type;

  /// (value, label) pairs for a select.
  final List<(String, String)> options;

  /// Initial value: String for text-like fields, bool for checkbox, int (Unix ms) for date/dateTime.
  final Object? value;
  final bool required;
  final String? hint;
  final String? placeholder;
  final int? max;

  /// For [FieldType.multi]: the option that stands for everything, so it is never chosen together with others.
  final String? alone;

  /// The field drawn by the caller (a select that is searchable and can add a word of the school's own ...): it gets the value now (text,
  /// null when none) and a way to change it, and draws its own label. The value reads like any text field's.
  final Widget Function(BuildContext context, String? value, ValueChanged<String?> onChanged)? custom;
}

/// The values of a submitted form: String (for multi, the chosen values with commas between them), bool (checkbox) or int? (date, Unix ms).
typedef Values = Map<String, Object?>;

extension ValuesRead on Values {
  /// Trimmed text, or null when empty.
  String? text(String k) {
    final v = this[k];
    if (v is! String) return null;
    final t = v.trim();
    return t.isEmpty ? null : t;
  }

  /// What was ticked in a multi field.
  List<String> many(String k) => [
    for (final x in '${this[k] ?? ''}'.split(','))
      if (x.isNotEmpty) x,
  ];

  bool flag(String k) => this[k] == true;
  int? ms(String k) => this[k] is int ? this[k] as int : null;
}

/// Opens a form; resolves true once onSubmit succeeds, false when cancelled.
/// onSubmit throws to show the error in the form and keep it open.
Future<bool> openForm(
  BuildContext context, {
  required String title,
  String? intro,
  List<FieldSpec> fields = const [],
  required String submit,
  bool danger = false,
  required Future<void> Function(Values v) onSubmit,
}) async {
  final body = _FormBody(title: title, intro: intro, fields: fields, submit: submit, danger: danger, onSubmit: onSubmit);
  final ok = isWide(context)
      ? await showExDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (_) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: DecoratedBox(
                  decoration: panelDecoration(radius: Rad.dialog),
                  child: ClipRRect(borderRadius: BorderRadius.circular(Rad.dialog), child: body),
                ),
              ),
            ),
          ),
        )
      : await showModalBottomSheet<bool>(
          context: context,
          useRootNavigator: true,
          isScrollControlled: true,
          useSafeArea: true,
          isDismissible: false,
          enableDrag: false,
          // The sheet's own context: it rebuilds when the keyboard opens, so the form rises above it.
          builder: (c) => Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(c).bottom),
            child: body,
          ),
        );
  return ok ?? false;
}

/// Asks before throwing away typed changes in the form called [title]; true = discard.
Future<bool> confirmDiscard(BuildContext context, String title) async =>
    await showExDialog<bool>(
      context: context,
      builder: (c) => ExDialog(
        title: const Text('Discard your changes?'),
        content: Text('What you typed in "$title" is not saved.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(c).pop(false), child: const Text('Keep')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Ex.redInk),
            onPressed: () => Navigator.of(c).pop(true),
            child: const Text('Discard'),
          ),
        ],
      ),
    ) ==
    true;

/// Asks before a destructive or important change.
Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  String? body,
  required String action,
  bool danger = true,
  required Future<void> Function() run,
}) => openForm(context, title: title, intro: body, submit: action, danger: danger, onSubmit: (_) => run());

class _FormBody extends StatefulWidget {
  const _FormBody({required this.title, required this.intro, required this.fields, required this.submit, required this.danger, required this.onSubmit});
  final String title;
  final String? intro;
  final List<FieldSpec> fields;
  final String submit;
  final bool danger;
  final Future<void> Function(Values v) onSubmit;
  @override
  State<_FormBody> createState() => _FormBodyState();
}

class _FormBodyState extends State<_FormBody> {
  final _key = GlobalKey<FormState>();
  late final Values _values = {
    for (final f in widget.fields)
      f.name: f.value ?? (f.type == FieldType.checkbox ? false : (f.type == FieldType.date || f.type == FieldType.dateTime ? null : '')),
  };
  late final Values _start = Map.of(_values);
  bool _busy = false;
  String? _error;

  bool get _dirty => widget.fields.any((f) => _values[f.name] != _start[f.name]);

  /// Close or Back: a form with typed changes asks before throwing them away.
  Future<void> _leave() async {
    if (_busy) return;
    if (!_dirty) {
      Navigator.of(context).pop(false);
      return;
    }
    final discard = await confirmDiscard(context, widget.title);
    if (discard == true && mounted) Navigator.of(context).pop(false);
  }

  Future<void> _go() async {
    if (_busy || !(_key.currentState?.validate() ?? true)) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onSubmit(_values);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = errorText(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_busy && !_dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Form(
        key: _key,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 18, 22, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(child: Text(widget.title, style: Ex.heading(size: 19))),
                  Tip(icon: LucideIcons.x, label: 'Close', size: 18, onPressed: _busy ? null : _leave),
                ],
              ),
              if (widget.intro != null) ...[const SizedBox(height: 6), Text(widget.intro!, style: Ex.text(size: 14, color: Ex.muted, height: 1.45))],
              const SizedBox(height: 10),
              for (final (i, f) in widget.fields.indexed)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  child: FieldInput(spec: f, value: _values[f.name], autofocus: i == 0, onChanged: (v) => setState(() => _values[f.name] = v), onSubmit: _go),
                ),
              if (_error != null)
                Container(
                  margin: const EdgeInsets.only(top: 8),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: Ex.redSoft, borderRadius: BorderRadius.circular(Rad.button)),
                  child: Row(
                    children: [
                      const Icon(LucideIcons.circleAlert, size: 18, color: Ex.redInk),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(_error!, style: Ex.text(size: 13.5, color: Ex.redInk)),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 16),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 10,
                runSpacing: 10,
                children: [
                  OutlinedButton(onPressed: _busy ? null : _leave, child: const Text('Cancel')),
                  FilledButton(
                    onPressed: _busy ? null : _go,
                    style: widget.danger ? FilledButton.styleFrom(backgroundColor: Ex.redInk) : null,
                    child: Text(_busy ? 'Working…' : widget.submit),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}


/// One field of a form, also usable on its own.
class FieldInput extends StatelessWidget {
  const FieldInput({super.key, required this.spec, required this.value, required this.onChanged, this.autofocus = false, this.onSubmit});
  final FieldSpec spec;
  final Object? value;
  final ValueChanged<Object?> onChanged;
  final bool autofocus;
  final VoidCallback? onSubmit;

  String? _check(String? v) => spec.required && (v == null || v.trim().isEmpty) ? 'Enter ${spec.label.toLowerCase()}.' : null;

  // As the web's .field: the label sits above the input (bold, "(optional)" muted), not inside it.
  @override
  Widget build(BuildContext context) {
    final f = spec;
    final input = _input(context);
    if (f.type == FieldType.checkbox || f.custom != null) return input;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text.rich(
          TextSpan(
            children: [
              TextSpan(text: f.label),
              if (!f.required)
                TextSpan(
                  text: ' (optional)',
                  style: Ex.text(size: 14, color: Ex.muted),
                ),
            ],
          ),
          style: Ex.text(size: 14, weight: FontWeight.w600),
        ),
        const SizedBox(height: 6),
        input,
        // The hint sits under the input, flush with it (as the web's .hint), not indented inside the field.
        if (f.hint != null) ...[const SizedBox(height: 6), Text(f.hint!, style: Ex.text(size: 13, color: Ex.muted))],
      ],
    );
  }

  Widget _input(BuildContext context) {
    final f = spec;
    if (f.custom != null) {
      final now = value is String && (value as String).isNotEmpty ? value as String : null;
      return FormField<String>(
        initialValue: now,
        validator: (_) => f.required && now == null ? 'Choose ${f.label.toLowerCase()}.' : null,
        builder: (state) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            f.custom!(context, now, (v) {
              onChanged(v ?? '');
              state.didChange(v);
            }),
            if (state.hasError)
              Padding(
                padding: const EdgeInsets.only(top: 6, left: 12),
                child: Text(state.errorText!, style: Ex.text(size: 12.5, color: Ex.redInk)),
              ),
            if (f.hint != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(f.hint!, style: Ex.text(size: 13, color: Ex.muted)),
              ),
          ],
        ),
      );
    }
    // No character counter: the web shows none (maxLength still limits input).
    final deco = InputDecoration(hintText: f.placeholder, counterText: '');
    switch (f.type) {
      case FieldType.checkbox:
        // The label and its hint, with the switch at the right edge.
        return ExSwitchTile(
          title: Text(f.label, style: Ex.text(size: 14)),
          subtitle: f.hint == null ? null : Text(f.hint!),
          value: value == true,
          onChanged: onChanged,
          contentPadding: EdgeInsets.zero,
        );
      case FieldType.select:
        final v = value is String && value != '' && f.options.any((o) => o.$1 == value) ? value as String : null;
        // an option for "none" is written ('', 'None'); the select itself holds null for it, never an empty string
        return FormField<String>(
          initialValue: v,
          validator: (x) => f.required && (v == null || v.isEmpty) ? 'Choose ${f.label.toLowerCase()}.' : null,
          builder: (state) => ExSelect<String>(
            label: f.label,
            showLabel: false,
            hint: f.placeholder,
            choices: [
              for (final o in f.options)
                if (o.$1.isNotEmpty) ExChoice(o.$1, o.$2),
            ],
            clearLabel: f.options.where((o) => o.$1.isEmpty).map((o) => o.$2).firstOrNull,
            value: v,
            error: state.errorText,
            onChanged: (x) {
              onChanged(x ?? '');
              state.didChange(x);
            },
          ),
        );
      case FieldType.times:
        final now = readTimes(value) ?? (start: 480, end: 520);
        return FormField<String>(
          validator: (_) => (readTimes(value) ?? now).end <= (readTimes(value) ?? now).start ? 'It must end after it starts.' : null,
          builder: (state) => TimeRangeInput(start: now.start, end: now.end, error: state.errorText, onChanged: (a, b) => onChanged(writeTimes(a, b))),
        );
      case FieldType.multi:
        return _MultiSelect(spec: f, value: value is String ? value as String : '', onChanged: onChanged);
      case FieldType.date:
      case FieldType.dateTime:
        final ms = value is int ? value as int : null;
        final withTime = f.type == FieldType.dateTime;
        return FormField<int>(
          initialValue: ms,
          validator: (_) => f.required && value == null ? 'Choose ${f.label.toLowerCase()}.' : null,
          builder: (state) {
            final now = DateTime.now();
            final cur = ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
            void set(DateTime d) {
              onChanged(d.millisecondsSinceEpoch);
              state.didChange(d.millisecondsSinceEpoch);
            }

            return withTime
                ? ExDateTimeField(
                    label: f.label,
                    showLabel: false,
                    value: cur,
                    hint: f.placeholder ?? 'Choose a day and time',
                    first: DateTime(now.year - 10),
                    last: DateTime(now.year + 10),
                    error: state.errorText,
                    onChanged: set,
                  )
                : ExDateField(
                    label: f.label,
                    showLabel: false,
                    value: cur,
                    hint: f.placeholder ?? 'Choose a day',
                    first: DateTime(now.year - 10),
                    last: DateTime(now.year + 10),
                    error: state.errorText,
                    onChanged: set,
                  );
          },
        );
      default:
        final multi = f.type == FieldType.textarea;
        return ExTextField(
          initialValue: value is String ? value as String : '',
          autofocus: autofocus && isWide(context),
          decoration: deco,
          maxLength: f.max,
          minLines: multi ? 4 : 1,
          maxLines: multi ? 8 : 1,
          validator: _check,
          textInputAction: multi ? TextInputAction.newline : TextInputAction.done,
          onSubmitted: multi ? null : (_) => onSubmit?.call(),
          keyboardType: switch (f.type) {
            FieldType.tel => TextInputType.phone,
            FieldType.email => TextInputType.emailAddress,
            FieldType.number => TextInputType.number,
            FieldType.money => const TextInputType.numberWithOptions(decimal: true),
            FieldType.textarea => TextInputType.multiline,
            _ => TextInputType.text,
          },
          inputFormatters: f.type == FieldType.number ? [FilteringTextInputFormatter.allow(RegExp(r'[0-9-]'))] : null,
          onChanged: onChanged,
        );
    }
  }
}

// ---------- side panels ----------

/// Opens a detail: a side panel on desktop, a full page on phones. Resolves when it closes.
Future<T?> openPanel<T>(
  BuildContext context, {
  required String title,
  required WidgetBuilder builder,
  bool wide = false,
  List<Widget> Function(BuildContext)? actions,
}) {
  if (!isWide(context)) {
    // Full screen like the web's drawer on a phone: no title bar, a round close button at the top right.
    return Navigator.of(context, rootNavigator: true).push<T>(
      MaterialPageRoute(
        builder: (c) => Scaffold(
          backgroundColor: Ex.paper,
          body: SafeArea(
            child: Stack(
              children: [
                Positioned.fill(
                  child: Semantics(label: title, container: true, child: builder(c)),
                ),
                Positioned(
                  top: 12,
                  right: 12,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ...?actions?.call(c),
                      const SizedBox(width: 6),
                      Tip(icon: LucideIcons.x, label: 'Close', onPressed: () => Navigator.of(c).pop()),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
  // As the web's drawer: paper, a line on its left edge, no title bar; the close button (and any
  // actions) float at the top right, level with the panel head.
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close',
    barrierColor: Ex.ink.withValues(alpha: 0.18),
    transitionDuration: const Duration(milliseconds: 300),
    pageBuilder: (c, _, _) => Align(
      alignment: Alignment.centerRight,
      child: Material(
        color: Ex.paper,
        child: Container(
          width: wide ? 760 : 460,
          height: double.infinity,
          decoration: const BoxDecoration(
            border: Border(left: BorderSide(color: Ex.line)),
          ),
          child: SafeArea(
            child: Stack(
              children: [
                Positioned.fill(
                  child: Semantics(label: title, container: true, child: builder(c)),
                ),
                Positioned(
                  top: 22,
                  right: 22,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ...?actions?.call(c),
                      const SizedBox(width: 6),
                      Tip(icon: LucideIcons.x, label: 'Close', onPressed: () => Navigator.of(c).pop()),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
    transitionBuilder: (c, a, _, child) => SlideTransition(
      position: Tween(begin: const Offset(1, 0), end: Offset.zero).animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)),
      child: child,
    ),
  );
}

/// A modal sheet: slides in from the right on desktop, up from the bottom on phones.
/// Used for the account menu (Profile, Sessions, Permissions) so none of them leaves the page.
Future<T?> openModalSheet<T>(
  BuildContext context, {
  required String title,
  required WidgetBuilder builder,
  List<Widget> Function(BuildContext)? actions,
  double width = 480,
}) {
  // As the web's .msheet: a head with the title (20px) and a round close button, then the body.
  Widget sheet(BuildContext c, EdgeInsets pad) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: pad,
        child: Row(
          children: [
            Expanded(child: Text(title, style: Ex.heading(size: 20))),
            ...?actions?.call(c),
            const SizedBox(width: 6),
            Tip(icon: LucideIcons.x, label: 'Close', onPressed: () => Navigator.of(c).pop()),
          ],
        ),
      ),
      Expanded(
        child: Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(c).bottom),
          child: builder(c),
        ),
      ),
    ],
  );
  if (!isWide(context)) {
    return showModalBottomSheet<T>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: Ex.paper,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(Rad.sheet))),
      builder: (c) => SizedBox(height: MediaQuery.sizeOf(c).height * 0.92, child: sheet(c, const EdgeInsets.fromLTRB(16, 0, 10, 8))),
    );
  }
  // Wider screens: a side sheet from the right, rounded on its left edge.
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close',
    barrierColor: Ex.ink.withValues(alpha: 0.18),
    transitionDuration: const Duration(milliseconds: 350),
    pageBuilder: (c, _, _) => Align(
      alignment: Alignment.centerRight,
      child: Material(
        color: Ex.paper,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.horizontal(left: Radius.circular(20)),
          side: BorderSide(color: Ex.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: SizedBox(
          width: width.clamp(0, MediaQuery.sizeOf(c).width).toDouble(),
          height: double.infinity,
          child: SafeArea(
            child: Padding(padding: const EdgeInsets.only(top: 20), child: sheet(c, const EdgeInsets.fromLTRB(22, 0, 16, 12))),
          ),
        ),
      ),
    ),
    transitionBuilder: (c, a, _, child) => SlideTransition(
      position: Tween(begin: const Offset(1, 0), end: Offset.zero).animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)),
      child: child,
    ),
  );
}

/// Picks one of a few options: a menu sheet on phones, a dialog on desktop.
Future<T?> pickOne<T>(BuildContext context, {required String title, required List<(T, String, String?)> options}) {
  Widget list(BuildContext c) => ListView(
    shrinkWrap: true,
    padding: const EdgeInsets.fromLTRB(10, 0, 10, 12),
    children: [for (final o in options) ExOption(label: o.$2, hint: o.$3, check: false, onTap: () => Navigator.of(c).pop(o.$1))],
  );
  if (isWide(context)) {
    return showExDialog<T>(
      context: context,
      builder: (c) => ExDialog(
        title: Text(title),
        content: SizedBox(width: 420, child: list(c)),
      ),
    );
  }
  return showExSheet<T>(context, title: title, builder: list);
}

/// A bottom sheet body of [fraction] of the screen that stays above the keyboard (for sheets with a search field).
class KeyboardSheet extends StatelessWidget {
  const KeyboardSheet({super.key, this.fraction = 0.7, required this.child});
  final double fraction;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final room = mq.size.height - mq.viewInsets.bottom - mq.padding.top - 24;
    return Padding(
      padding: EdgeInsets.only(bottom: mq.viewInsets.bottom),
      child: SizedBox(height: (mq.size.height * fraction).clamp(160.0, room < 160 ? 160.0 : room), child: child),
    );
  }
}

/// Runs [load] behind a small blocking spinner, then returns its result, so a prompt that needs data first
/// opens on the first tap and a second tap can't start another (Geek, Dec 26: two prompts at once).
bool _loadingFirst = false;
Future<T?> loadFirst<T>(BuildContext context, Future<T> Function() load) async {
  if (_loadingFirst) return null;
  _loadingFirst = true;
  final nav = Navigator.of(context, rootNavigator: true);
  var open = true;
  showExDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const Center(child: ExSpinner()),
  ).then((_) => open = false);
  try {
    return await load();
  } catch (e) {
    toastError(e);
    return null;
  } finally {
    if (open) nav.pop();
    _loadingFirst = false;
  }
}

/// A dropdown that stays open while options are ticked; closed, it names what was chosen.
class _MultiSelect extends StatelessWidget {
  const _MultiSelect({required this.spec, required this.value, required this.onChanged});
  final FieldSpec spec;
  final String value;
  final ValueChanged<Object?> onChanged;

  @override
  Widget build(BuildContext context) {
    final picked = {
      for (final x in value.split(','))
        if (x.isNotEmpty) x,
    };
    return FormField<String>(
      initialValue: value,
      validator: (_) => spec.required && value.isEmpty ? 'Choose ${spec.label.toLowerCase()}.' : null,
      builder: (field) => ExSelectMany<String>(
        key: Key('multi_${spec.name}'),
        label: spec.label,
        showLabel: false,
        hint: spec.placeholder,
        alone: spec.alone,
        choices: [for (final o in spec.options) ExChoice(o.$1, o.$2)],
        values: [
          for (final o in spec.options)
            if (picked.contains(o.$1)) o.$1,
        ],
        error: field.errorText,
        optionKey: (id) => Key('multi_${spec.name}_$id'),
        onChanged: (list) {
          // In the order they are listed, so ticking and unticking again changes nothing.
          final v = [
            for (final o in spec.options)
              if (list.contains(o.$1)) o.$1,
          ].join(',');
          field.didChange(v);
          onChanged(v);
        },
      ),
    );
  }
}
