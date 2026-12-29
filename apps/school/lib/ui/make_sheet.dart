// The Generate sheet: the fields the school describes, a live preview of what they would make, one button. While it runs the
// sheet shows progress and may be left (the rows arrive through the normal sync). When something is missing the sheet says so
// plainly instead of the form, with a button to make the missing thing first and then come back. It needs a connection.
import 'dart:async';

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../testing/make.dart';
import 'kit.dart';
import 'scope.dart';

/// Opens the Generate sheet for a page's maker.
Future<void> openMake(BuildContext context, Make make) {
  final s = School.of(context);
  final svc = MakeService.of(s.id);
  return openSheet<void>(context, title: 'Generate ${svc.noun(make.kind)}', builder: (c) => MakeSheet(make: make), scrolls: false);
}

/// "30 students: 12 girls, 18 boys" from what the school said it would make.
String previewHeadline(String noun, MakePreview p) {
  final head = '${p.total} $noun';
  final parts = [for (final l in p.lines) if (l.count > 0) '${l.count} ${l.label}'];
  return parts.isEmpty ? head : '$head: ${parts.join(', ')}';
}

class MakeSheet extends StatefulWidget {
  const MakeSheet({super.key, required this.make, this.service});
  final Make make;

  /// For tests: the service to use; otherwise the school's own.
  final MakeService? service;
  @override
  State<MakeSheet> createState() => _MakeSheetState();
}

class _MakeSheetState extends State<MakeSheet> {
  late MakeService svc;
  bool _ready = false;
  Maker? maker;
  Json options = {};
  MakePreview? preview;
  List<MakeNeed> needs = const [];
  String? error, runError;
  bool loading = false, previewing = false, started = false;
  Timer? _wait;
  int _seq = 0;
  bool _asked = false;

  @override
  void dispose() {
    _wait?.cancel();
    if (_ready) svc.running.removeListener(_ran);
    super.dispose();
  }

  bool get _online => School.maybeOf(context)?.sync.onlineNow.value ?? true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_ready) {
      _ready = true;
      svc = widget.service ?? MakeService.of(School.of(context).id);
      svc.running.addListener(_ran);
    }
    // load when the school is reachable (and again when the connection comes back)
    if (_online && maker == null && !loading && !_asked) {
      _asked = true;
      _load();
    }
    if (!_online) _asked = false;
  }

  void _ran() {
    if (!mounted) return;
    final r = svc.running.value;
    if (r == null && started) {
      final last = svc.last;
      started = false;
      if (last != null && last.error == null) {
        Navigator.of(context).maybePop();
        return;
      }
      runError = last?.error;
    }
    setState(() {});
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      await svc.ensure(); // what the school can make, to know which missing things it could make first
      final m = await svc.maker(widget.make);
      if (!mounted) return;
      if (m == null) {
        setState(() {
          loading = false;
          error = 'This school cannot make that here.';
        });
        return;
      }
      setState(() {
        maker = m;
        needs = m.ready ? const [] : m.needs;
        options = m.defaults();
        loading = false;
        preview = null;
      });
      if (m.ready) _preview();
    } catch (e) {
      if (mounted) {
        setState(() {
          loading = false;
          error = makeWords(e);
        });
      }
    }
  }

  void _changed(Json next) {
    setState(() => options = next);
    _wait?.cancel();
    _wait = Timer(const Duration(milliseconds: 350), _preview);
  }

  Future<void> _preview() async {
    final mine = ++_seq;
    setState(() => previewing = true);
    try {
      final p = await svc.preview(widget.make, options);
      if (!mounted || mine != _seq) return;
      setState(() {
        preview = p;
        previewing = false;
        needs = p.ready ? const [] : p.needs;
      });
    } catch (e) {
      if (!mounted || mine != _seq) return;
      if (e is ApiError && e.status == 409) {
        setState(() {
          previewing = false;
          preview = null;
          needs = [for (final n in (e.data['needs'] as List?) ?? const []) MakeNeed.from(n)];
          if (needs.isEmpty) error = makeWords(e);
        });
        return;
      }
      setState(() {
        previewing = false;
        error = makeWords(e);
      });
    }
  }

  Future<void> _start() async {
    final m = maker;
    if (m == null) return;
    final p = preview;
    setState(() {
      started = true;
      runError = null;
    });
    unawaited(svc.run(widget.make, options, summary: p == null ? '' : previewHeadline(m.label.toLowerCase(), p)));
    // the run announces itself through svc.running; make sure the sheet shows it at once
    if (mounted) setState(() {});
  }

  /// Make the missing thing first, then come back to this one.
  Future<void> _first(MakeNeed n) async {
    await openMake(context, Make(n.maker!, context: widget.make.context));
    if (!mounted) return;
    maker = null;
    _asked = true;
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final noun = svc.noun(widget.make.kind);
    final run = svc.running.value;
    final children = <Widget>[];
    _pinned = null;
    if (!_online) {
      children.add(const Note('Generating needs a connection. Connect to the internet and open this again.', tint: Tint.amber, icon: LucideIcons.wifiOff));
    } else if (run != null) {
      children.addAll(_progress(run));
    } else if (loading || (maker == null && error == null)) {
      children.add(const Padding(padding: EdgeInsets.symmetric(vertical: 24), child: LinearProgressIndicator()));
    } else if (maker == null) {
      children.addAll([
        Note(error ?? 'This could not be loaded.', tint: Tint.red, icon: Icons.error_outline),
        const SizedBox(height: 12),
        OutlinedButton(onPressed: _load, child: const Text('Retry')),
      ]);
    } else if (needs.isNotEmpty) {
      children.addAll(_missing());
    } else {
      children.addAll(_form(noun));
    }
    // the Generate button stays in view under the part that scrolls
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Flexible(child: SingleChildScrollView(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children))),
        if (_pinned != null) ...[const SizedBox(height: 12), _pinned!],
      ],
    );
  }

  Widget? _pinned;

  List<Widget> _progress(MakeRun run) {
    final label = run.label.isEmpty ? svc.noun(run.kind) : run.label.toLowerCase();
    final f = run.fraction;
    return [
      Semantics(
        liveRegion: true,
        child: Text('Making $label…', style: Ex.text(size: 16, weight: FontWeight.w600)),
      ),
      const SizedBox(height: 12),
      ClipRRect(borderRadius: BorderRadius.circular(6), child: LinearProgressIndicator(key: const Key('makeProgress'), value: f, minHeight: 8)),
      const SizedBox(height: 8),
      Text(run.total > 0 ? 'Step ${run.step} of ${run.total}${run.made > 0 ? ' · ${run.made} made' : ''}' : 'Starting…', style: Ex.text(size: 13.5, color: kMuted)),
      const SizedBox(height: 14),
      Text('You can leave this. It keeps going, and a message tells you when it is done.', style: Ex.text(size: 13.5, color: kMuted, height: 1.4)),
      const SizedBox(height: 14),
      OutlinedButton(key: const Key('makeLeave'), onPressed: () => Navigator.of(context).maybePop(), child: const Text('Close')),
    ];
  }

  List<Widget> _missing() => [
    for (final n in needs) ...[
      Note(n.message, tint: Tint.amber, icon: Icons.info_outline),
      if (n.maker != null && svc.offers(n.maker!)) ...[
        const SizedBox(height: 10),
        FilledButton.icon(
          key: Key('first_${n.maker}'),
          onPressed: () => _first(n),
          icon: const Icon(Icons.auto_fix_high, size: 18),
          label: Text('Generate ${svc.noun(n.maker!)}'),
        ),
      ],
      const SizedBox(height: 12),
    ],
  ];

  List<Widget> _form(String noun) {
    final m = maker!;
    final p = preview;
    final s = School.maybeOf(context);
    _pinned = FilledButton(
      key: const Key('makeGo'),
      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
      onPressed: previewing || preview == null ? null : _start,
      child: const Text('Generate'),
    );
    return [
      MakeForm(fields: m.fields, values: options, onChanged: _changed, cash: s?.cash),
      const SizedBox(height: 16),
      MakePreviewCard(headline: p == null ? null : previewHeadline(m.label.toLowerCase(), p), sample: p?.sample ?? const [], busy: previewing),
      if (error != null) ...[const SizedBox(height: 12), Note(error!, tint: Tint.red, icon: Icons.error_outline)],
      if (runError != null) ...[const SizedBox(height: 12), Note(runError!, tint: Tint.red, icon: Icons.error_outline)],
    ];
  }
}

/// What the choices would make: the headline, and a few made-up names to show it.
class MakePreviewCard extends StatelessWidget {
  const MakePreviewCard({super.key, required this.headline, required this.sample, this.busy = false});
  final String? headline;
  final List<String> sample;
  final bool busy;
  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('makePreview'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Ex.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: kCardBorder)),
      child: Semantics(
        liveRegion: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('PREVIEW', style: Ex.text(size: 11.5, weight: FontWeight.w700, color: kMuted).copyWith(letterSpacing: 0.9)),
                const SizedBox(width: 8),
                if (busy) const SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 2)),
              ],
            ),
            const SizedBox(height: 6),
            Text(headline ?? 'Working it out…', key: const Key('makeHeadline'), style: Ex.text(size: 15.5, weight: FontWeight.w600, height: 1.35)),
            if (sample.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text('For example ${sample.take(5).join(', ')}', key: const Key('makeSample'), style: Ex.text(size: 13.5, color: kMuted, height: 1.4)),
            ],
          ],
        ),
      ),
    );
  }
}

/// The form for the fields the school describes: one control per type, and the school's defaults for anything this app does
/// not know. Values are kept in [values] under each field's key (money in cents, a split as the percent of its right end).
class MakeForm extends StatelessWidget {
  const MakeForm({super.key, required this.fields, required this.values, required this.onChanged, this.cash});
  final List<MakeField> fields;
  final Json values;
  final ValueChanged<Json> onChanged;

  /// Formats cents in the school's currency, for the money hint.
  final String Function(int? cents)? cash;

  void _set(String key, Object? v) => onChanged({...values, key: v});

  @override
  Widget build(BuildContext context) {
    final drawn = [for (final f in fields) if (f.drawn) f];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final f in drawn)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: _one(context, f),
          ),
      ],
    );
  }

  Widget _label(MakeField f, {Widget? trailing}) => Row(
    children: [
      Expanded(child: Text(f.label, style: Ex.text(size: 14, weight: FontWeight.w600))),
      ?trailing,
    ],
  );

  Widget _hint(MakeField f) => f.hint == null ? const SizedBox.shrink() : Padding(padding: const EdgeInsets.only(top: 4), child: Text(f.hint!, style: Ex.text(size: 12.5, color: kMuted, height: 1.35)));

  int _int(MakeField f, [int fallback = 0]) {
    final Object? v = values[f.key] ?? f.def;
    if (v is num) return v.toInt();
    return int.tryParse('$v') ?? fallback;
  }

  Widget _one(BuildContext context, MakeField f) {
    switch (f.type) {
      case 'int':
        return _IntField(field: f, value: _int(f, f.min ?? 0), onChanged: (v) => _set(f.key, v), hint: _hint(f));
      case 'percent':
        final v = _int(f).clamp(0, 100);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _label(f, trailing: Text('$v%', key: Key('value_${f.key}'), style: Ex.text(size: 14, weight: FontWeight.w600))),
            _slider(context, f, v, (x) => _set(f.key, x), '${f.label}, $v percent'),
            _hint(f),
          ],
        );
      case 'split':
        final right = _int(f).clamp(0, 100);
        final left = 100 - right;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _label(f),
            _slider(context, f, right, (x) => _set(f.key, x), '${f.label}: ${f.left ?? 'left'} ${100 - right} percent, ${f.right ?? 'right'} $right percent'),
            Row(
              children: [
                Expanded(child: Text('${f.left ?? ''} $left%', key: Key('left_${f.key}'), style: Ex.text(size: 13.5, color: kBody))),
                Expanded(child: Text('${f.right ?? ''} $right%', key: Key('right_${f.key}'), textAlign: TextAlign.end, style: Ex.text(size: 13.5, color: kBody))),
              ],
            ),
            _hint(f),
          ],
        );
      case 'choice':
        final cur = '${values[f.key] ?? f.def ?? (f.choices.isEmpty ? '' : f.choices.first.id)}';
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _label(f),
            const SizedBox(height: 6),
            InputDecorator(
              decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 2)),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  key: Key('choice_${f.key}'),
                  isExpanded: true,
                  value: f.choices.any((c) => c.id == cur) ? cur : null,
                  hint: const Text('Choose'),
                  items: [
                    for (final c in f.choices)
                      DropdownMenuItem(value: c.id, child: Text(c.group == null ? c.name : '${c.name} · ${c.group}', overflow: TextOverflow.ellipsis)),
                  ],
                  onChanged: (v) => _set(f.key, v),
                ),
              ),
            ),
            _hint(f),
          ],
        );
      case 'multi':
        final cur = {for (final x in (values[f.key] ?? f.def ?? const []) as List) '$x'};
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _label(f),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final c in f.choices)
                  FilterChip(
                    key: Key('multi_${f.key}_${c.id}'),
                    label: Text(c.group == null ? c.name : '${c.name} · ${c.group}'),
                    selected: cur.contains(c.id),
                    onSelected: (on) {
                      final next = [for (final x in f.choices) if (x.id == c.id ? on : cur.contains(x.id)) x.id];
                      _set(f.key, next);
                    },
                  ),
              ],
            ),
            _hint(f),
          ],
        );
      case 'toggle':
        final on = (values[f.key] ?? f.def) == true;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SwitchListTile(
              key: Key('toggle_${f.key}'),
              contentPadding: EdgeInsets.zero,
              dense: true,
              value: on,
              onChanged: (v) => _set(f.key, v),
              title: Text(f.label, style: Ex.text(size: 14, weight: FontWeight.w600)),
            ),
            _hint(f),
          ],
        );
      case 'money':
        return _MoneyField(field: f, cents: _int(f, f.min ?? 0), onChanged: (v) => _set(f.key, v), hint: _hint(f), cash: cash);
      case 'date':
        return _DateField(field: f, value: values[f.key] ?? f.def, onChanged: (v) => _set(f.key, v), hint: _hint(f));
    }
    return const SizedBox.shrink();
  }

  Widget _slider(BuildContext context, MakeField f, int v, ValueChanged<int> on, String semantic) => Semantics(
    label: semantic,
    excludeSemantics: true,
    value: '$v%',
    increasedValue: '${(v + 5).clamp(0, 100)}%',
    decreasedValue: '${(v - 5).clamp(0, 100)}%',
    onIncrease: () => on((v + 5).clamp(0, 100)),
    onDecrease: () => on((v - 5).clamp(0, 100)),
    child: SliderTheme(
      data: SliderTheme.of(context).copyWith(trackHeight: 4),
      child: Slider(key: Key('slider_${f.key}'), value: v.toDouble(), min: 0, max: 100, divisions: 100, label: '$v%', onChanged: (x) => on(x.round())),
    ),
  );
}

class _IntField extends StatefulWidget {
  const _IntField({required this.field, required this.value, required this.onChanged, required this.hint});
  final MakeField field;
  final int value;
  final ValueChanged<int> onChanged;
  final Widget hint;
  @override
  State<_IntField> createState() => _IntFieldState();
}

class _IntFieldState extends State<_IntField> {
  late final _c = TextEditingController(text: '${widget.value}');

  @override
  void didUpdateWidget(covariant _IntField old) {
    super.didUpdateWidget(old);
    if (int.tryParse(_c.text) != widget.value) _c.text = '${widget.value}';
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  int _clamp(int v) => v.clamp(widget.field.min ?? 0, widget.field.max ?? 1 << 30);

  @override
  Widget build(BuildContext context) {
    final f = widget.field;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text(f.label, style: Ex.text(size: 14, weight: FontWeight.w600))),
            IconButton.outlined(
              key: Key('less_${f.key}'),
              tooltip: 'Less',
              visualDensity: VisualDensity.compact,
              onPressed: widget.value <= (f.min ?? 0) ? null : () => widget.onChanged(_clamp(widget.value - 1)),
              icon: const Icon(LucideIcons.minus, size: 16),
            ),
            SizedBox(
              width: 72,
              child: TextField(
                key: Key('int_${f.key}'),
                controller: _c,
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(isDense: true, contentPadding: EdgeInsets.symmetric(horizontal: 6, vertical: 10)),
                onChanged: (t) {
                  final v = int.tryParse(t);
                  if (v != null) widget.onChanged(_clamp(v));
                },
                onTapOutside: (_) {
                  FocusManager.instance.primaryFocus?.unfocus();
                  _c.text = '${widget.value}';
                },
              ),
            ),
            IconButton.outlined(
              key: Key('more_${f.key}'),
              tooltip: 'More',
              visualDensity: VisualDensity.compact,
              onPressed: widget.value >= (f.max ?? 1 << 30) ? null : () => widget.onChanged(_clamp(widget.value + 1)),
              icon: const Icon(LucideIcons.plus, size: 16),
            ),
          ],
        ),
        widget.hint,
      ],
    );
  }
}

class _MoneyField extends StatefulWidget {
  const _MoneyField({required this.field, required this.cents, required this.onChanged, required this.hint, this.cash});
  final MakeField field;
  final int cents;
  final ValueChanged<int> onChanged;
  final Widget hint;
  final String Function(int?)? cash;
  @override
  State<_MoneyField> createState() => _MoneyFieldState();
}

class _MoneyFieldState extends State<_MoneyField> {
  late final _c = TextEditingController(text: _show(widget.cents));

  static String _show(int cents) => cents % 100 == 0 ? '${cents ~/ 100}' : (cents / 100).toStringAsFixed(2);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final f = widget.field;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(f.label, style: Ex.text(size: 14, weight: FontWeight.w600)),
        const SizedBox(height: 6),
        TextField(
          key: Key('money_${f.key}'),
          controller: _c,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
          decoration: InputDecoration(isDense: true, helperText: widget.cash == null ? null : widget.cash!(widget.cents)),
          onChanged: (t) {
            final v = double.tryParse(t.replaceAll(',', ''));
            if (v != null) widget.onChanged((v * 100).round().clamp(f.min ?? 0, f.max ?? 1 << 40));
          },
        ),
        widget.hint,
      ],
    );
  }
}

class _DateField extends StatelessWidget {
  const _DateField({required this.field, required this.value, required this.onChanged, required this.hint});
  final MakeField field;
  final Object? value;
  final ValueChanged<Object?> onChanged;
  final Widget hint;

  /// The date as the school sent it: milliseconds (UTC midnight), or text like 2026-01-12.
  DateTime? get _date {
    final v = value;
    if (v is num) return DateTime.fromMillisecondsSinceEpoch(v.toInt(), isUtc: true);
    if (v is String) return DateTime.tryParse(v);
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final d = _date;
    final text = d == null ? 'Choose a date' : date(DateTime.utc(d.year, d.month, d.day).millisecondsSinceEpoch);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(field.label, style: Ex.text(size: 14, weight: FontWeight.w600)),
        const SizedBox(height: 6),
        OutlinedButton.icon(
          key: Key('date_${field.key}'),
          style: OutlinedButton.styleFrom(alignment: Alignment.centerLeft, minimumSize: const Size.fromHeight(48)),
          icon: const Icon(LucideIcons.calendarDays, size: 18),
          label: Text(text),
          onPressed: () async {
            final now = DateTime.now();
            final picked = await showDatePicker(context: context, initialDate: d ?? now, firstDate: DateTime(now.year - 5), lastDate: DateTime(now.year + 5));
            if (picked == null) return;
            final utc = DateTime.utc(picked.year, picked.month, picked.day);
            onChanged(value is String ? '${utc.year.toString().padLeft(4, '0')}-${utc.month.toString().padLeft(2, '0')}-${utc.day.toString().padLeft(2, '0')}' : utc.millisecondsSinceEpoch);
          },
        ),
        hint,
      ],
    );
  }
}
