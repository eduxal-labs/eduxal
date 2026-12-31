// The app's own controls, so nothing a person touches is a stock Material widget: field boxes, selects (one and many), the search
// field, switches, sliders, choice chips, menus, progress, dialogs, text fields and the tooltip. They share one height (kControl, 44),
// one radius set (Rad) and the app's colours. Used by both apps (School and Console). Stock widgets are allowed only in this folder
// (a test in apps/school reads the sources and fails when one is used elsewhere).

import 'dart:math' as math;

import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import '../theme.dart';
import 'popover.dart';

// ---------------------------------------------------------------------------------------------------------------------------------
// Tooltip

/// A tooltip in the app's look (the theme's): the words of an icon button, on hover and on a long press.
class ExHint extends StatelessWidget {
  const ExHint({super.key, required this.message, required this.child, this.excludeFromSemantics = false, this.preferBelow, this.verticalOffset, this.margin});
  final double? verticalOffset;
  final EdgeInsetsGeometry? margin;
  final String message;
  final Widget child;
  final bool excludeFromSemantics;
  final bool? preferBelow;
  @override
  Widget build(BuildContext context) => Tooltip(message: message, excludeFromSemantics: excludeFromSemantics, preferBelow: preferBelow, verticalOffset: verticalOffset, margin: margin, child: child);
}

// ---------------------------------------------------------------------------------------------------------------------------------
// Field box: the look of every field that is not typed into (select, date, time)

/// A labelled box that looks like a text field and opens something when tapped. The label is above it (never inside, never floating).
class ExField extends StatelessWidget {
  const ExField({
    super.key,
    this.label,
    this.text,
    this.hint,
    this.trailing = LucideIcons.chevronDown,
    this.onTap,
    this.enabled = true,
    this.showLabel = true,
    this.error,
    this.open = false,
    this.leading,
    this.child,
    this.onClear,
  });
  final String? label;

  /// With a value shown, an x that sets it back to nothing (an optional field).
  final VoidCallback? onClear;

  /// The value in words; null shows [hint] in a quiet colour.
  final String? text;
  final String? hint;
  final IconData? trailing;
  final IconData? leading;

  /// What a tap does; it gets the context of the box itself (to hang a popover from).
  final void Function(BuildContext box)? onTap;
  final bool enabled;
  final bool showLabel;
  final String? error;

  /// A popover from this box is open: the border is drawn as focused.
  final bool open;

  /// Replaces the text (a wrap of chips ...).
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final on = enabled && onTap != null;
    final border = error != null ? Ex.redInk : (open ? Ex.teal : Ex.line3);
    return Builder(
      builder: (box) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          // the label opens the field too, as a label does
          if (showLabel && label != null)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: on ? () => onTap!(box) : null,
              child: Padding(padding: const EdgeInsets.only(bottom: 6), child: Text(label!, style: Ex.text(size: 14, weight: FontWeight.w600))),
            ),
          Semantics(
            button: on,
            enabled: on,
            label: label,
            value: text,
            excludeSemantics: true,
            onTap: on ? () => onTap!(box) : null,
            child: InkWell(
              borderRadius: Rad.f,
              onTap: on ? () => onTap!(box) : null,
              child: Container(
                constraints: const BoxConstraints(minHeight: kControl),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(color: enabled ? Ex.white : Ex.paper2, borderRadius: Rad.f, border: Border.all(color: border, width: open || error != null ? 2 : 1)),
                child: Row(
                  children: [
                    if (leading != null) ...[Icon(leading, size: 18, color: Ex.muted), const SizedBox(width: 10)],
                    Expanded(
                      child:
                          child ??
                          Text(
                            text ?? hint ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Ex.text(size: 15, color: text == null ? Ex.faint : (enabled ? Ex.ink : Ex.muted)),
                          ),
                    ),
                    if (onClear != null && text != null && on)
                      ExHint(
                        message: 'Clear',
                        child: Semantics(
                          button: true,
                          label: 'Clear ${label ?? ''}'.trim(),
                          excludeSemantics: true,
                          onTap: onClear,
                          child: InkWell(
                            borderRadius: Rad.b,
                            onTap: onClear,
                            child: const SizedBox(width: 36, height: 36, child: Icon(LucideIcons.x, size: 16, color: Ex.muted)),
                          ),
                        ),
                      ),
                    if (trailing != null) ...[const SizedBox(width: 8), Icon(trailing, size: 18, color: Ex.muted)],
                  ],
                ),
              ),
            ),
          ),
          if (error != null) Padding(padding: const EdgeInsets.only(top: 6, left: 2), child: Text(error!, style: Ex.text(size: 12.5, color: Ex.redInk))),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------------------------------------------------------------
// Search field

/// The one search field: one shape and height, a search icon, and a clear button once something is typed.
class ExSearchField extends StatefulWidget {
  const ExSearchField({super.key, this.controller, this.onChanged, this.onSubmitted, this.hint = 'Search', this.autofocus = false, this.focusNode, this.label});
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final String hint;
  final bool autofocus;
  final FocusNode? focusNode;

  /// What screen readers say (the hint when not given).
  final String? label;
  @override
  State<ExSearchField> createState() => _ExSearchFieldState();
}

class _ExSearchFieldState extends State<ExSearchField> {
  TextEditingController? _own;
  TextEditingController get _c => widget.controller ?? (_own ??= TextEditingController());
  FocusNode? _ownFocus;
  FocusNode get _f => widget.focusNode ?? (_ownFocus ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _c.addListener(_on);
    _f.addListener(_on);
  }

  @override
  void didUpdateWidget(ExSearchField old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      (old.controller ?? _own)?.removeListener(_on);
      _c.addListener(_on);
    }
  }

  void _on() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _c.removeListener(_on);
    _f.removeListener(_on);
    _own?.dispose();
    _ownFocus?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final has = _c.text.isNotEmpty;
    return Container(
      height: kControl,
      decoration: BoxDecoration(color: Ex.white, borderRadius: Rad.f, border: Border.all(color: _f.hasFocus ? Ex.teal : Ex.line3, width: _f.hasFocus ? 2 : 1)),
      child: Row(
        children: [
          const Padding(
            padding: EdgeInsets.only(left: 12, right: 8),
            child: Icon(LucideIcons.search, size: 18, color: Ex.muted),
          ),
          Expanded(
            child: Semantics(
              label: widget.label ?? widget.hint,
              textField: true,
              child: TextField(
                controller: _c,
                focusNode: _f,
                autofocus: widget.autofocus,
                onChanged: widget.onChanged,
                onSubmitted: widget.onSubmitted,
                textInputAction: TextInputAction.search,
                style: Ex.text(size: 15),
                cursorColor: Ex.ink,
                decoration: InputDecoration(
                  isCollapsed: true,
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  hintText: widget.hint,
                  hintStyle: Ex.text(size: 15, color: Ex.faint),
                  contentPadding: const EdgeInsets.only(top: 14, bottom: 10),
                ),
              ),
            ),
          ),
          if (has)
            ExHint(
              message: 'Clear',
              child: Semantics(
                button: true,
                label: 'Clear search',
                excludeSemantics: true,
                child: InkWell(
                  borderRadius: Rad.f,
                  onTap: () {
                    _c.clear();
                    widget.onChanged?.call('');
                    _f.requestFocus();
                  },
                  child: const SizedBox(width: kControl, height: kControl, child: Icon(LucideIcons.x, size: 18, color: Ex.muted)),
                ),
              ),
            )
          else
            const SizedBox(width: 8),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------------------------------------------------------------
// Select

/// One choice of a select: what it stands for (never an empty string), the words shown, a hint under them.
class ExChoice<T> {
  const ExChoice(this.value, this.label, {this.hint, this.used = false});
  final T value;
  final String label;
  final String? hint;

  /// Already used in this school: listed first, under "Used here".
  final bool used;
}

class _Picked<T> {
  const _Picked(this.value);
  final T? value;
}

/// A form field that picks one of [choices]: a box that looks like the other fields; on wide screens a quiet popover under it, on phones
/// a sheet; a search inside when there are more than [searchAbove] choices; the chosen one marked; arrow keys, Enter and Escape work.
/// [other] (when given) adds an "Other" row that asks for a word of the school's own and returns its choice (or null to cancel);
/// [clearLabel] (when given) adds a row that sets the value back to nothing.
class ExSelect<T> extends StatelessWidget {
  const ExSelect({
    super.key,
    required this.label,
    required this.choices,
    required this.value,
    required this.onChanged,
    this.other,
    this.otherLabel = 'Other',
    this.clearLabel,
    this.hint,
    this.searchAbove = 8,
    this.icon,
    this.enabled = true,
    this.showLabel = true,
    this.error,
  });
  final String label;
  final List<ExChoice<T>> choices;
  final T? value;
  final ValueChanged<T?> onChanged;
  final Future<ExChoice<T>?> Function(BuildContext context)? other;
  final String otherLabel;
  final String? clearLabel;
  final String? hint;
  final int searchAbove;
  final IconData? icon;
  final bool enabled;

  /// False where the page draws the label itself (a form's own row).
  final bool showLabel;
  final String? error;

  /// The words for the value: its choice's label, else the value itself (free text that was there before stays valid and shown).
  String? get shown {
    if (value == null) return null;
    for (final c in choices) {
      if (c.value == value) return c.label;
    }
    return '$value';
  }

  @override
  Widget build(BuildContext context) => ExField(
    label: label,
    text: shown,
    // never an empty box: what nothing chosen means (Everyone, None ...), else that something is to be chosen
    hint: hint ?? clearLabel ?? 'Choose',
    trailing: icon ?? LucideIcons.chevronDown,
    enabled: enabled,
    showLabel: showLabel,
    error: error,
    onTap: (box) => _open(box),
  );

  Future<void> _open(BuildContext box) async {
    final picked = await showExChooser<_Picked<T>>(
      box,
      title: label,
      builder: (c) => _ChoiceList<T>(choices: choices, value: value, other: other, otherLabel: otherLabel, clearLabel: clearLabel, searchAbove: searchAbove),
    );
    if (picked != null) onChanged(picked.value);
  }
}

class _Entry<T> {
  const _Entry.row(this.label, {this.value, this.hint, this.on = false, this.muted = false, this.icon, this.isOther = false, this.isClear = false}) : head = false;
  const _Entry.head(this.label)
    : head = true,
      value = null,
      hint = null,
      on = false,
      muted = false,
      icon = null,
      isOther = false,
      isClear = false;
  final bool head;
  final String label;
  final T? value;
  final String? hint;
  final bool on;
  final bool muted;
  final IconData? icon;
  final bool isOther;
  final bool isClear;
}

class _ChoiceList<T> extends StatefulWidget {
  const _ChoiceList({required this.choices, required this.value, required this.other, required this.otherLabel, required this.clearLabel, required this.searchAbove});
  final List<ExChoice<T>> choices;
  final T? value;
  final Future<ExChoice<T>?> Function(BuildContext)? other;
  final String otherLabel;
  final String? clearLabel;
  final int searchAbove;
  @override
  State<_ChoiceList<T>> createState() => _ChoiceListState<T>();
}

class _ChoiceListState<T> extends State<_ChoiceList<T>> {
  String _q = '';
  int _hot = -1;

  // a long list opens with the chosen row in view
  late final _scroll = ScrollController(initialScrollOffset: _offsetOfValue());

  double _offsetOfValue() {
    final at = widget.choices.indexWhere((c) => c.value == widget.value);
    return at < 3 ? 0 : (at - 2) * 42.0;
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  List<_Entry<T>> _entries() {
    final q = _q.trim().toLowerCase();
    final shown = [for (final c in widget.choices) if (q.isEmpty || c.label.toLowerCase().contains(q) || (c.hint ?? '').toLowerCase().contains(q)) c];
    final used = [for (final c in shown) if (c.used) c];
    final rest = [for (final c in shown) if (!c.used) c];
    _Entry<T> row(ExChoice<T> c) => _Entry.row(c.label, value: c.value, hint: c.hint, on: c.value == widget.value);
    return [
      if (widget.clearLabel != null && q.isEmpty) _Entry.row(widget.clearLabel!, on: widget.value == null, muted: true, isClear: true),
      if (used.isNotEmpty && rest.isNotEmpty) const _Entry.head('Used here'),
      for (final c in used) row(c),
      if (used.isNotEmpty && rest.isNotEmpty) const _Entry.head('All'),
      for (final c in rest) row(c),
      if (widget.other != null) _Entry.row(widget.otherLabel, icon: LucideIcons.plus, isOther: true),
    ];
  }

  List<_Entry<T>> _rows(List<_Entry<T>> all) => [for (final e in all) if (!e.head) e];

  Future<void> _pick(_Entry<T> e) async {
    if (e.isOther) {
      final c = await widget.other!(context);
      if (c != null && mounted) Navigator.of(context).pop(_Picked<T>(c.value));
      return;
    }
    Navigator.of(context).pop(_Picked<T>(e.isClear ? null : e.value));
  }

  @override
  Widget build(BuildContext context) {
    final all = _entries();
    final rows = _rows(all);
    if (_hot >= rows.length) _hot = rows.isEmpty ? -1 : 0;
    final wide = isWide(context);
    final empty = all.where((e) => !e.head && !e.isOther && !e.isClear).isEmpty;
    var at = 0;
    return ListKeys(
      count: rows.length,
      hot: () => _hot,
      onHot: (i) => setState(() => _hot = i),
      onPick: () => _pick(rows[_hot]),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.choices.length > widget.searchAbove)
            Padding(
              padding: EdgeInsets.fromLTRB(wide ? 8 : 20, 8, wide ? 8 : 20, 4),
              child: ExSearchField(autofocus: wide, onChanged: (v) => setState(() {
                _q = v;
                _hot = 0;
              })),
            ),
          Flexible(
            child: ListView(
              controller: _scroll,
              shrinkWrap: true,
              padding: EdgeInsets.fromLTRB(wide ? 6 : 14, 6, wide ? 6 : 14, wide ? 6 : 14),
              children: [
                for (final e in all)
                  if (e.head)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(10, 10, 10, 4),
                      child: Text(e.label.toUpperCase(), style: Ex.text(size: 11.5, weight: FontWeight.w700, color: Ex.muted).copyWith(letterSpacing: 0.6)),
                    )
                  else
                    Builder(
                      builder: (_) {
                        final i = at++;
                        return ExOption(label: e.label, hint: e.hint, on: e.on, hot: i == _hot, muted: e.muted, icon: e.icon, onTap: () => _pick(e));
                      },
                    ),
                if (empty) Padding(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14), child: Text('Nothing matches.', style: Ex.text(size: 14, color: Ex.muted))),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// One row of a list of choices or a menu: its words, a hint, a check when chosen.
class ExOption extends StatelessWidget {
  const ExOption({super.key, required this.label, required this.onTap, this.hint, this.on = false, this.hot = false, this.muted = false, this.danger = false, this.icon, this.leading, this.check = true, this.enabled = true, this.checkbox = false});
  final Widget? leading;
  final String label;
  final String? hint;
  final bool on;

  /// Under the keyboard's highlight.
  final bool hot;
  final bool muted;
  final bool danger;
  final IconData? icon;
  final bool check;
  final bool enabled;

  /// A box that fills when on (many choices) in place of a check.
  final bool checkbox;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    final color = !enabled ? Ex.faint : (danger ? Ex.redInk : (muted ? Ex.muted : Ex.ink));
    return Semantics(
      button: true,
      selected: on,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      onTap: enabled ? onTap : null,
      child: InkWell(
        borderRadius: BorderRadius.circular(Rad.button),
        onTap: enabled ? onTap : null,
        child: Container(
          constraints: BoxConstraints(minHeight: wide ? 40 : kControl),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(color: hot ? Ex.paper2 : Colors.transparent, borderRadius: BorderRadius.circular(Rad.button)),
          child: Row(
            children: [
              if (checkbox) ...[_Box(on: on), const SizedBox(width: 12)],
              if (leading != null) ...[leading!, const SizedBox(width: 10)] else if (icon != null) ...[Icon(icon, size: 18, color: danger ? Ex.redInk : (enabled ? Ex.ink : Ex.faint)), const SizedBox(width: 10)],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(label, style: Ex.text(size: 15, weight: on && !checkbox ? FontWeight.w600 : FontWeight.w400, color: color)),
                    if (hint != null && hint!.isNotEmpty) Text(hint!, style: Ex.text(size: 12.5, color: Ex.muted)),
                  ],
                ),
              ),
              if (on && check && !checkbox) const Padding(padding: EdgeInsets.only(left: 8), child: Icon(LucideIcons.check, size: 18, color: Ex.tealInk)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Box extends StatelessWidget {
  const _Box({required this.on});
  final bool on;
  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: const Duration(milliseconds: 120),
    width: 20,
    height: 20,
    decoration: BoxDecoration(color: on ? Ex.ink : Ex.white, borderRadius: BorderRadius.circular(5), border: Border.all(color: on ? Ex.ink : Ex.line3, width: 1.5)),
    child: on ? const Icon(LucideIcons.check, size: 14, color: Colors.white) : null,
  );
}

/// A select of many: the chosen values read as words in the box; the list stays open while ticking. [alone] is the value that stands
/// for everything (it is never chosen together with others).
class ExSelectMany<T> extends StatelessWidget {
  const ExSelectMany({
    super.key,
    required this.label,
    required this.choices,
    required this.values,
    required this.onChanged,
    this.hint,
    this.alone,
    this.searchAbove = 8,
    this.enabled = true,
    this.showLabel = true,
    this.error,
    this.optionKey,
  });
  final String label;
  final List<ExChoice<T>> choices;
  final List<T> values;

  /// A key for the row of a value (tests find rows by it).
  final Key? Function(T value)? optionKey;
  final ValueChanged<List<T>> onChanged;
  final String? hint;
  final T? alone;
  final int searchAbove;
  final bool enabled;
  final bool showLabel;
  final String? error;

  String? get shown {
    if (values.isEmpty) return null;
    final names = [for (final v in values) choices.where((c) => c.value == v).map((c) => c.label).firstOrNull ?? '$v'];
    return names.length <= 2 ? names.join(', ') : '${names.length} chosen';
  }

  @override
  Widget build(BuildContext context) => ExField(
    label: label,
    text: shown,
    hint: hint ?? 'Choose',
    enabled: enabled,
    showLabel: showLabel,
    error: error,
    onTap: (box) => showExChooser<void>(
      box,
      title: label,
      builder: (c) => _ManyList<T>(choices: choices, start: values, alone: alone, searchAbove: searchAbove, onChanged: onChanged, optionKey: optionKey),
    ),
  );
}

class _ManyList<T> extends StatefulWidget {
  const _ManyList({required this.choices, required this.start, required this.alone, required this.searchAbove, required this.onChanged, this.optionKey});
  final Key? Function(T value)? optionKey;
  final List<ExChoice<T>> choices;
  final List<T> start;
  final T? alone;
  final int searchAbove;
  final ValueChanged<List<T>> onChanged;
  @override
  State<_ManyList<T>> createState() => _ManyListState<T>();
}

class _ManyListState<T> extends State<_ManyList<T>> {
  late List<T> _on = List.of(widget.start);
  String _q = '';
  int _hot = -1;

  void _flip(T v) {
    setState(() {
      if (_on.contains(v)) {
        _on.remove(v);
      } else if (v == widget.alone) {
        _on = [v];
      } else {
        _on = [..._on.where((x) => x != widget.alone), v];
      }
    });
    widget.onChanged(List.of(_on));
  }

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    final q = _q.trim().toLowerCase();
    final shown = [for (final c in widget.choices) if (q.isEmpty || c.label.toLowerCase().contains(q)) c];
    return ListKeys(
      count: shown.length,
      hot: () => _hot,
      onHot: (i) => setState(() => _hot = i),
      onPick: () => _flip(shown[_hot].value),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.choices.length > widget.searchAbove)
            Padding(
              padding: EdgeInsets.fromLTRB(wide ? 8 : 20, 8, wide ? 8 : 20, 4),
              child: ExSearchField(autofocus: wide, onChanged: (v) => setState(() {
                _q = v;
                _hot = 0;
              })),
            ),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              padding: EdgeInsets.fromLTRB(wide ? 6 : 14, 6, wide ? 6 : 14, 6),
              children: [
                for (final (i, c) in shown.indexed) ExOption(key: widget.optionKey?.call(c.value), label: c.label, hint: c.hint, on: _on.contains(c.value), hot: i == _hot, checkbox: true, onTap: () => _flip(c.value)),
                if (shown.isEmpty) Padding(padding: const EdgeInsets.all(14), child: Text('Nothing matches.', style: Ex.text(size: 14, color: Ex.muted))),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(wide ? 8 : 20, 4, wide ? 8 : 20, wide ? 8 : 16),
            child: Row(
              children: [
                if (_on.isNotEmpty)
                  TextButton(
                    onPressed: () {
                      setState(() => _on = []);
                      widget.onChanged(const []);
                    },
                    child: const Text('Clear'),
                  ),
                const Spacer(),
                FilledButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Done')),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------------------------------------------------------------
// Menu

/// One row of an [ExMenu].
class ExMenuItem<T> {
  const ExMenuItem(this.value, this.label, {this.icon, this.leading, this.danger = false, this.enabled = true, this.divider = false, this.key}) : header = false;

  /// A key for the row (tests find it by it).
  final Key? key;

  /// A small muted heading over the rows that follow; it cannot be chosen.
  const ExMenuItem.header(this.label)
    : value = null,
      icon = null,
      leading = null,
      danger = false,
      enabled = false,
      divider = false,
      key = null,
      header = true;
  final bool header;

  /// A picture in place of the icon (a school's logo).
  final Widget? leading;
  final T? value;
  final String label;
  final IconData? icon;
  final bool danger;
  final bool enabled;

  /// A thin line above this row.
  final bool divider;
}

/// Opens a small menu from [anchor]'s control (or a given [at] rectangle) and resolves with the chosen value, or null.
Future<T?> showExMenu<T extends Object>(BuildContext anchor, {required List<ExMenuItem<T>> items, Rect? at, double width = 224, String label = 'Menu'}) {
  final r = at ?? rectOf(anchor);
  if (r == null) return Future.value(null);
  return showExPopover<T>(
    anchor,
    anchor: r,
    width: width,
    maxHeight: items.length * 44.0 + 16,
    alignEnd: r.center.dx > MediaQuery.sizeOf(anchor).width / 2,
    label: label,
    builder: (c) => _MenuList<T>(items: items),
  );
}

class _MenuList<T extends Object> extends StatefulWidget {
  const _MenuList({required this.items});
  final List<ExMenuItem<T>> items;
  @override
  State<_MenuList<T>> createState() => _MenuListState<T>();
}

class _MenuListState<T extends Object> extends State<_MenuList<T>> {
  int _hot = -1;
  @override
  Widget build(BuildContext context) {
    final on = [for (final (i, x) in widget.items.indexed) if (x.enabled) i];
    return ListKeys(
      count: on.length,
      hot: () => _hot < 0 ? -1 : on.indexOf(_hot),
      onHot: (k) => setState(() => _hot = on[k]),
      onPick: () => Navigator.of(context).pop(widget.items[_hot].value),
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.all(6),
        children: [
          for (final (i, x) in widget.items.indexed) ...[
            if (x.divider) const Padding(padding: EdgeInsets.symmetric(vertical: 4, horizontal: 6), child: Divider(height: 1, color: Ex.line)),
            if (x.header)
              Padding(padding: const EdgeInsets.fromLTRB(10, 8, 10, 4), child: Text(x.label, style: Ex.text(size: 12.5, weight: FontWeight.w600, color: Ex.muted)))
            else
              ExOption(key: x.key, label: x.label, icon: x.icon, leading: x.leading, danger: x.danger, enabled: x.enabled, hot: i == _hot, check: false, onTap: () => Navigator.of(context).pop(x.value)),
          ],
        ],
      ),
    );
  }
}

/// A button that opens a menu: the ⋯ of a row, or any [child]. [onSelected] runs after the menu has closed.
class ExMenu<T extends Object> extends StatelessWidget {
  const ExMenu({super.key, required this.items, required this.onSelected, this.tooltip = 'More', this.icon = LucideIcons.ellipsisVertical, this.child, this.enabled = true, this.size = kControl, this.width = 224});
  final List<ExMenuItem<T>> items;
  final ValueChanged<T> onSelected;
  final String tooltip;
  final IconData icon;

  /// Replaces the ⋯ button.
  final Widget? child;
  final bool enabled;
  final double size;
  final double width;

  @override
  Widget build(BuildContext context) => Builder(
    builder: (box) {
      Future<void> open() async {
        final v = await showExMenu<T>(box, items: items, width: width, label: tooltip);
        if (v != null) {
          // after the menu has closed, so the action's own prompt does not stack on it
          WidgetsBinding.instance.addPostFrameCallback((_) => onSelected(v));
        }
      }

      final on = enabled && items.any((i) => i.enabled);
      return ExHint(
        message: tooltip,
        child: Semantics(
          button: true,
          enabled: on,
          label: tooltip,
          excludeSemantics: true,
          onTap: on ? open : null,
          child: InkWell(
            borderRadius: Rad.b,
            onTap: on ? open : null,
            child: child ?? SizedBox(width: size, height: size, child: Icon(icon, size: 20, color: on ? Ex.ink : Ex.faint)),
          ),
        ),
      );
    },
  );
}

// ---------------------------------------------------------------------------------------------------------------------------------
// Switch, slider, chips

/// An on/off switch: a round track and thumb (the one round control), with a 44 px touch target.
class ExSwitch extends StatelessWidget {
  const ExSwitch({super.key, required this.value, required this.onChanged, this.semanticLabel});
  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final on = onChanged != null;
    return Semantics(
      toggled: value,
      enabled: on,
      label: semanticLabel,
      onTap: on ? () => onChanged!(!value) : null,
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: on ? () => onChanged!(!value) : null,
        child: SizedBox(
          width: 56,
          height: kControl,
          child: Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              curve: Curves.easeOutCubic,
              width: 44,
              height: 26,
              padding: const EdgeInsets.all(3),
              alignment: value ? Alignment.centerRight : Alignment.centerLeft,
              decoration: BoxDecoration(
                color: value ? (on ? Ex.teal : Ex.teal.withValues(alpha: 0.5)) : Ex.paper3,
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: value ? Colors.transparent : Ex.line3),
              ),
              child: Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(color: value ? Colors.white : (on ? Ex.white : Ex.paper2), shape: BoxShape.circle, border: value ? null : Border.all(color: Ex.line3)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A row with words (and a hint) and a switch at its end; tapping anywhere on it flips the switch.
class ExSwitchTile extends StatelessWidget {
  const ExSwitchTile({super.key, required this.title, this.subtitle, required this.value, required this.onChanged, this.contentPadding = const EdgeInsets.symmetric(horizontal: 4), this.dense = false});
  final Widget title;
  final Widget? subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final EdgeInsetsGeometry contentPadding;
  final bool dense;

  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: Rad.b,
    onTap: onChanged == null ? null : () => onChanged!(!value),
    child: Padding(
      padding: contentPadding,
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: dense ? kControl : 56),
        child: Row(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [DefaultTextStyle.merge(style: Ex.text(size: 15), child: title), if (subtitle != null) DefaultTextStyle.merge(style: Ex.text(size: 13, color: Ex.muted, height: 1.35), child: subtitle!)],
                ),
              ),
            ),
            ExSwitch(value: value, onChanged: onChanged),
          ],
        ),
      ),
    ),
  );
}

/// A slider with a thin track, a round handle and arrow-key control.
class ExSlider extends StatefulWidget {
  const ExSlider({super.key, required this.value, required this.onChanged, this.min = 0, this.max = 1, this.divisions, this.label, this.onChangeEnd});
  final double value;
  final double min;
  final double max;
  final int? divisions;

  /// The words for the value (read aloud, and shown above the handle while it moves).
  final String? label;
  final ValueChanged<double>? onChanged;
  final ValueChanged<double>? onChangeEnd;
  @override
  State<ExSlider> createState() => _ExSliderState();
}

class _ExSliderState extends State<ExSlider> {
  bool _drag = false;

  double _snap(double v) {
    var x = v.clamp(widget.min, widget.max);
    final d = widget.divisions;
    if (d != null && d > 0) {
      final step = (widget.max - widget.min) / d;
      x = widget.min + ((x - widget.min) / step).round() * step;
    }
    return x.clamp(widget.min, widget.max);
  }

  void _at(double dx, double width) {
    final f = ((dx - 12) / (width - 24)).clamp(0.0, 1.0);
    widget.onChanged?.call(_snap(widget.min + f * (widget.max - widget.min)));
  }

  void _step(int by) {
    final d = widget.divisions;
    final s = d != null && d > 0 ? (widget.max - widget.min) / d : (widget.max - widget.min) / 20;
    widget.onChanged?.call(_snap(widget.value + by * s));
  }

  @override
  Widget build(BuildContext context) {
    final on = widget.onChanged != null;
    final span = widget.max - widget.min;
    final f = span <= 0 ? 0.0 : ((widget.value - widget.min) / span).clamp(0.0, 1.0);
    String words(double v) => span <= 0 ? '0%' : '${((v - widget.min) / span * 100).round()}%';
    final d = widget.divisions;
    final stepBy = d != null && d > 0 ? span / d : span / 20;
    return Semantics(
      slider: true,
      enabled: on,
      value: widget.label ?? words(widget.value),
      increasedValue: words(_snap(widget.value + stepBy)),
      decreasedValue: words(_snap(widget.value - stepBy)),
      onIncrease: on ? () => _step(1) : null,
      onDecrease: on ? () => _step(-1) : null,
      child: Focus(
        canRequestFocus: on,
        onKeyEvent: (n, e) {
          if (e is KeyUpEvent || !on) return KeyEventResult.ignored;
          if (e.logicalKey == LogicalKeyboardKey.arrowRight || e.logicalKey == LogicalKeyboardKey.arrowUp) {
            _step(1);
            return KeyEventResult.handled;
          }
          if (e.logicalKey == LogicalKeyboardKey.arrowLeft || e.logicalKey == LogicalKeyboardKey.arrowDown) {
            _step(-1);
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        },
        child: LayoutBuilder(
          builder: (context, box) {
            final w = box.maxWidth;
            final x = 12 + f * (w - 24);
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: on ? (d) => _at(d.localPosition.dx, w) : null,
              onHorizontalDragStart: on ? (d) => setState(() => _drag = true) : null,
              onHorizontalDragUpdate: on ? (d) => _at(d.localPosition.dx, w) : null,
              onHorizontalDragEnd: on
                  ? (d) {
                      setState(() => _drag = false);
                      widget.onChangeEnd?.call(widget.value);
                    }
                  : null,
              child: SizedBox(
                height: kControl,
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.centerLeft,
                  children: [
                    Positioned(left: 12, right: 12, child: Container(height: 4, decoration: BoxDecoration(color: Ex.paper3, borderRadius: BorderRadius.circular(2)))),
                    Positioned(left: 12, width: x - 12, child: Container(height: 4, decoration: BoxDecoration(color: on ? Ex.teal : Ex.faint, borderRadius: BorderRadius.circular(2)))),
                    Positioned(
                      left: x - 11,
                      child: Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(color: Ex.ink, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 3)),
                      ),
                    ),
                    if (_drag && widget.label != null)
                      Positioned(
                        left: x - 24,
                        top: -2,
                        width: 48,
                        child: Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(color: Ex.ink, borderRadius: Rad.g),
                            child: Text(widget.label!, style: Ex.text(size: 12, weight: FontWeight.w600, color: Colors.white)),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// A chip for choosing: a rectangle with a small radius, ink when chosen. With [onDeleted] it is a removable chip (an x at its end).
class ExChip extends StatelessWidget {
  const ExChip({super.key, required this.label, this.selected = false, this.onTap, this.icon, this.onDeleted, this.semanticLabel});
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final IconData? icon;
  final VoidCallback? onDeleted;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? Colors.white : Ex.ink;
    final on = onTap != null;
    return Semantics(
      button: on,
      selected: selected,
      enabled: on || onDeleted != null,
      label: semanticLabel ?? label,
      excludeSemantics: true,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Material(
          color: selected ? Ex.ink : Ex.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Rad.chip), side: BorderSide(color: selected ? Ex.ink : Ex.line3)),
          child: InkWell(
            borderRadius: BorderRadius.circular(Rad.chip),
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 40),
              child: Padding(
                padding: EdgeInsets.only(left: 14, right: onDeleted == null ? 14 : 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) ...[Icon(icon, size: 16, color: fg), const SizedBox(width: 6)],
                    Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: Ex.text(size: 13.5, weight: FontWeight.w600, color: on ? fg : Ex.muted))),
                    if (onDeleted != null)
                      ExHint(
                        message: 'Remove',
                        child: InkWell(
                          borderRadius: BorderRadius.circular(Rad.chip),
                          onTap: onDeleted,
                          child: const SizedBox(width: 36, height: 36, child: Icon(LucideIcons.x, size: 16, color: Ex.muted)),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------------------------------------------------------------
// Progress

/// A spinning arc in place of the stock progress circle; with a [value] it shows how far.
class ExSpinner extends StatefulWidget {
  const ExSpinner({super.key, this.value, this.strokeWidth = 3, this.color, this.size, this.semanticsLabel});
  final double? value;
  final double strokeWidth;
  final Color? color;

  /// Only when the parent does not size it; the stock circle is 36.
  final double? size;
  final String? semanticsLabel;
  @override
  State<ExSpinner> createState() => _ExSpinnerState();
}

class _ExSpinnerState extends State<ExSpinner> with SingleTickerProviderStateMixin {
  late final AnimationController _a = AnimationController(vsync: this, duration: const Duration(milliseconds: 1000));

  @override
  void initState() {
    super.initState();
    if (widget.value == null) _a.repeat();
  }

  @override
  void didUpdateWidget(ExSpinner old) {
    super.didUpdateWidget(old);
    if (widget.value == null && !_a.isAnimating) _a.repeat();
    if (widget.value != null && _a.isAnimating) _a.stop();
  }

  @override
  void dispose() {
    _a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size ?? 36;
    return Semantics(
      label: widget.semanticsLabel ?? 'Loading',
      value: widget.value == null ? null : '${(widget.value! * 100).round()}%',
      child: SizedBox(
        width: s,
        height: s,
        child: AnimatedBuilder(
          animation: _a,
          builder: (c, _) => CustomPaint(painter: _Arc(widget.value, _a.value, widget.strokeWidth, widget.color ?? Ex.teal)),
        ),
      ),
    );
  }
}

class _Arc extends CustomPainter {
  _Arc(this.value, this.t, this.w, this.color);
  final double? value;
  final double t;
  final double w;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final r = Rect.fromLTWH(w / 2, w / 2, size.width - w, size.height - w);
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..color = color.withValues(alpha: 0.16);
    canvas.drawArc(r, 0, math.pi * 2, false, track);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round
      ..color = color;
    if (value != null) {
      canvas.drawArc(r, -math.pi / 2, math.pi * 2 * value!.clamp(0.0, 1.0), false, p);
    } else {
      canvas.drawArc(r, t * math.pi * 2 - math.pi / 2, math.pi * 2 * 0.28, false, p);
    }
  }

  @override
  bool shouldRepaint(_Arc old) => old.t != t || old.value != value || old.color != color || old.w != w;
}

/// A thin bar of progress in place of the stock linear one; without a [value] a short piece slides along it.
class ExBar extends StatefulWidget {
  const ExBar({super.key, this.value, this.minHeight = 4, this.color, this.backgroundColor, this.borderRadius});
  final double? value;
  final double minHeight;
  final Color? color;
  final Color? backgroundColor;
  final BorderRadius? borderRadius;
  @override
  State<ExBar> createState() => _ExBarState();
}

class _ExBarState extends State<ExBar> with SingleTickerProviderStateMixin {
  late final AnimationController _a = AnimationController(vsync: this, duration: const Duration(milliseconds: 1300));

  @override
  void initState() {
    super.initState();
    if (widget.value == null) _a.repeat();
  }

  @override
  void didUpdateWidget(ExBar old) {
    super.didUpdateWidget(old);
    if (widget.value == null && !_a.isAnimating) _a.repeat();
    if (widget.value != null && _a.isAnimating) _a.stop();
  }

  @override
  void dispose() {
    _a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color ?? Ex.teal;
    return Semantics(
      value: widget.value == null ? null : '${(widget.value! * 100).round()}%',
      child: ClipRRect(
        borderRadius: widget.borderRadius ?? BorderRadius.circular(widget.minHeight / 2),
        child: SizedBox(
          height: widget.minHeight,
          width: double.infinity,
          child: ColoredBox(
            color: widget.backgroundColor ?? Ex.paper3,
            child: AnimatedBuilder(
              animation: _a,
              builder: (c, _) => LayoutBuilder(
                builder: (c, box) {
                  final w = box.maxWidth;
                  if (widget.value != null) {
                    return Align(alignment: Alignment.centerLeft, child: FractionallySizedBox(widthFactor: widget.value!.clamp(0.0, 1.0), child: ColoredBox(color: color)));
                  }
                  final seg = w * 0.3;
                  final x = -seg + (w + seg) * Curves.easeInOut.transform(_a.value);
                  return Stack(children: [Positioned(left: x, width: seg, top: 0, bottom: 0, child: ColoredBox(color: color))]);
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------------------------------------------------------------
// Dialog

/// A small centred dialog in the app's look (a hairline panel, no stock elevation): a title, words or any content, and its buttons.
class ExDialog extends StatelessWidget {
  const ExDialog({super.key, this.title, this.content, this.actions = const [], this.maxWidth = 440});
  final Widget? title;
  final Widget? content;
  final List<Widget> actions;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Semantics(
          scopesRoute: true,
          explicitChildNodes: true,
          namesRoute: true,
          child: Container(
            decoration: panelDecoration(radius: Rad.dialog),
            padding: const EdgeInsets.fromLTRB(22, 20, 22, 18),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (title != null) DefaultTextStyle(style: Ex.heading(size: 18), child: title!),
                  if (title != null && content != null) const SizedBox(height: 10),
                  if (content != null) DefaultTextStyle(style: Ex.text(size: 14.5, color: Ex.muted, height: 1.45), child: content!),
                  if (actions.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    Wrap(alignment: WrapAlignment.end, spacing: 10, runSpacing: 10, children: actions),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Opens a dialog over the screen (the app's [ExDialog] or any panel the builder draws). Back and a tap outside close it.
Future<T?> showExDialog<T>({required BuildContext context, required WidgetBuilder builder, bool barrierDismissible = true}) => showGeneralDialog<T>(
  context: context,
  barrierDismissible: barrierDismissible,
  barrierLabel: 'Close',
  barrierColor: Ex.ink.withValues(alpha: 0.30),
  transitionDuration: const Duration(milliseconds: 160),
  pageBuilder: (c, _, _) => SafeArea(child: Material(type: MaterialType.transparency, child: builder(c))),
  transitionBuilder: (c, a, _, child) => FadeTransition(
    opacity: CurvedAnimation(parent: a, curve: Curves.easeOut),
    child: ScaleTransition(scale: Tween(begin: 0.97, end: 1.0).animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)), child: child),
  ),
);

// ---------------------------------------------------------------------------------------------------------------------------------
// Text field

/// A text field in the app's look: the label sits above the box (never inside it, never floating), one height with the other
/// controls. Takes what the stock field takes; give a label as `decoration: InputDecoration(labelText: ...)` and it moves above.
/// With an [initialValue] or a [validator] it is a form field.
class ExTextField extends StatelessWidget {
  const ExTextField({
    super.key,
    this.controller,
    this.initialValue,
    this.focusNode,
    this.decoration,
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.style,
    this.textAlign = TextAlign.start,
    this.autofocus = false,
    this.readOnly = false,
    this.obscureText = false,
    this.autocorrect = true,
    this.enableSuggestions = true,
    this.maxLines = 1,
    this.minLines,
    this.maxLength,
    this.onChanged,
    this.onSubmitted,
    this.onEditingComplete,
    this.onTap,
    this.onTapOutside,
    this.inputFormatters,
    this.enabled,
    this.autofillHints,
    this.showCursor,
    this.enableInteractiveSelection,
    this.validator,
    this.autovalidateMode,
  });
  final TextEditingController? controller;
  final String? initialValue;
  final FocusNode? focusNode;
  final InputDecoration? decoration;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final TextStyle? style;
  final TextAlign textAlign;
  final bool autofocus;
  final bool readOnly;
  final bool obscureText;
  final bool autocorrect;
  final bool enableSuggestions;
  final int? maxLines;
  final int? minLines;
  final int? maxLength;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onEditingComplete;
  final GestureTapCallback? onTap;
  final TapRegionCallback? onTapOutside;
  final List<TextInputFormatter>? inputFormatters;
  final bool? enabled;
  final Iterable<String>? autofillHints;
  final bool? showCursor;
  final bool? enableInteractiveSelection;
  final FormFieldValidator<String>? validator;
  final AutovalidateMode? autovalidateMode;

  @override
  Widget build(BuildContext context) {
    final d = decoration ?? const InputDecoration();
    final label = d.labelText;
    final box = _withoutLabel(d);
    final textStyle = style ?? Ex.text(size: 15);
    final Widget field = (validator != null || initialValue != null || autovalidateMode != null)
        ? TextFormField(
            controller: controller,
            initialValue: controller == null ? initialValue : null,
            focusNode: focusNode,
            decoration: box,
            keyboardType: keyboardType,
            textInputAction: textInputAction,
            textCapitalization: textCapitalization,
            style: textStyle,
            textAlign: textAlign,
            autofocus: autofocus,
            readOnly: readOnly,
            obscureText: obscureText,
            autocorrect: autocorrect,
            enableSuggestions: enableSuggestions,
            maxLines: maxLines,
            minLines: minLines,
            maxLength: maxLength,
            onChanged: onChanged,
            onFieldSubmitted: onSubmitted,
            onEditingComplete: onEditingComplete,
            onTap: onTap,
            onTapOutside: onTapOutside,
            inputFormatters: inputFormatters,
            enabled: enabled,
            autofillHints: autofillHints,
            showCursor: showCursor,
            enableInteractiveSelection: enableInteractiveSelection,
            validator: validator,
            autovalidateMode: autovalidateMode,
            cursorColor: Ex.ink,
          )
        : TextField(
            controller: controller,
            focusNode: focusNode,
            decoration: box,
            keyboardType: keyboardType,
            textInputAction: textInputAction,
            textCapitalization: textCapitalization,
            style: textStyle,
            textAlign: textAlign,
            autofocus: autofocus,
            readOnly: readOnly,
            obscureText: obscureText,
            autocorrect: autocorrect,
            enableSuggestions: enableSuggestions,
            maxLines: maxLines,
            minLines: minLines,
            maxLength: maxLength,
            onChanged: onChanged,
            onSubmitted: onSubmitted,
            onEditingComplete: onEditingComplete,
            onTap: onTap,
            onTapOutside: onTapOutside,
            inputFormatters: inputFormatters,
            enabled: enabled,
            autofillHints: autofillHints,
            showCursor: showCursor,
            enableInteractiveSelection: enableInteractiveSelection,
            cursorColor: Ex.ink,
          );
    if (label == null) return field;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(padding: const EdgeInsets.only(bottom: 6), child: Text(label, style: Ex.text(size: 14, weight: FontWeight.w600))),
        Semantics(label: label, container: false, child: field),
      ],
    );
  }
}

/// The same decoration without its label (copyWith cannot clear one): the label is drawn above the box instead.
InputDecoration _withoutLabel(InputDecoration d) => InputDecoration(
  icon: d.icon,
  iconColor: d.iconColor,
  floatingLabelBehavior: FloatingLabelBehavior.never,
  isCollapsed: d.isCollapsed,
  isDense: d.isDense,
  contentPadding: d.contentPadding,
  constraints: d.constraints,
  prefixIcon: d.prefixIcon,
  prefixIconConstraints: d.prefixIconConstraints,
  prefix: d.prefix,
  prefixText: d.prefixText,
  prefixStyle: d.prefixStyle,
  suffixIcon: d.suffixIcon,
  suffixIconConstraints: d.suffixIconConstraints,
  suffix: d.suffix,
  suffixText: d.suffixText,
  suffixStyle: d.suffixStyle,
  counter: d.counter,
  counterText: d.counterText,
  counterStyle: d.counterStyle,
  filled: d.filled,
  fillColor: d.fillColor,
  focusColor: d.focusColor,
  hoverColor: d.hoverColor,
  border: d.border,
  enabledBorder: d.enabledBorder,
  focusedBorder: d.focusedBorder,
  errorBorder: d.errorBorder,
  focusedErrorBorder: d.focusedErrorBorder,
  disabledBorder: d.disabledBorder,
  enabled: d.enabled,
  hintText: d.hintText,
  hintStyle: d.hintStyle,
  hintMaxLines: d.hintMaxLines,
  helperText: d.helperText,
  helper: d.helper,
  helperStyle: d.helperStyle,
  helperMaxLines: d.helperMaxLines,
  errorText: d.errorText,
  error: d.error,
  errorStyle: d.errorStyle,
  errorMaxLines: d.errorMaxLines,
  semanticCounterText: d.semanticCounterText,
);

/// Mouse and touch both scroll the app's horizontal lists (so a mouse drag works on wide screens).
const kDragAll = {PointerDeviceKind.touch, PointerDeviceKind.mouse, PointerDeviceKind.trackpad, PointerDeviceKind.stylus};

/// The round-cornered square button that floats at the bottom right of a phone page (and its small, light twin in a speed dial): ink with a
/// white icon, no shadow.
class ExFab extends StatelessWidget {
  const ExFab({super.key, required this.tooltip, required this.onPressed, required this.child, this.small = false, this.light = false, this.focusNode, this.autofocus = false, this.semanticLabel});
  final String tooltip;

  /// What screen readers say, when it is not the tooltip.
  final String? semanticLabel;
  final VoidCallback? onPressed;
  final Widget child;
  final bool small;

  /// White with a hairline, for the secondary buttons of a speed dial.
  final bool light;
  final FocusNode? focusNode;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final d = small ? kControl : 56.0;
    final r = BorderRadius.circular(small ? Rad.icon + 2 : Rad.card);
    return ExHint(
      message: tooltip,
      child: Semantics(
        button: true,
        enabled: onPressed != null,
        label: semanticLabel ?? tooltip,
        excludeSemantics: true,
        onTap: onPressed,
        child: SizedBox(
          width: d,
          height: d,
          child: Material(
            color: light ? Ex.white : Ex.ink,
            shape: RoundedRectangleBorder(borderRadius: r, side: BorderSide(color: light ? Ex.line3 : Ex.ink)),
            child: InkWell(
              borderRadius: r,
              focusNode: focusNode,
              autofocus: autofocus,
              onTap: onPressed,
              hoverColor: light ? Ex.paper3 : Ex.ink2,
              child: IconTheme.merge(
                data: IconThemeData(color: light ? Ex.ink : Colors.white),
                child: Center(child: child),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
