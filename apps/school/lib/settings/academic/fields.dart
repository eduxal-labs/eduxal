// Small controls of the academic settings pages, made of the app's own controls: a number box with its label, a length in days, weeks or months, and a quiet note.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import '../../data/grading.dart' show parsePercent, percentText;
import '../../ui/kit.dart';
import 'calendar_math.dart';

/// A whole number typed in a labelled box. `onChanged` gets null while the box holds no number.
class NumberBox extends StatefulWidget {
  const NumberBox({super.key, required this.label, required this.value, required this.onChanged, this.width, this.suffix, this.enabled = true, this.max = 99999});
  final String label;
  final int? value;
  final ValueChanged<int?> onChanged;
  final double? width;
  final String? suffix;
  final bool enabled;
  final int max;

  @override
  State<NumberBox> createState() => _NumberBoxState();
}

class _NumberBoxState extends State<NumberBox> {
  late final TextEditingController _c = TextEditingController(text: widget.value?.toString() ?? '');

  @override
  void didUpdateWidget(NumberBox old) {
    super.didUpdateWidget(old);
    // changed from outside (a ready plan chosen): show it, but never fight what is being typed
    if (widget.value != int.tryParse(_c.text) && !(widget.value == null && _c.text.isEmpty)) _c.text = widget.value?.toString() ?? '';
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final box = ExTextField(
      controller: _c,
      enabled: widget.enabled,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter('${widget.max}'.length)],
      decoration: InputDecoration(labelText: widget.label, suffixText: widget.suffix, counterText: ''),
      onChanged: (t) {
        final n = int.tryParse(t);
        widget.onChanged(n == null || n > widget.max ? null : n);
      },
    );
    return widget.width == null ? box : SizedBox(width: widget.width, child: box);
  }
}

/// A text typed in a labelled box.
class TextBox extends StatefulWidget {
  const TextBox({super.key, required this.label, required this.value, required this.onChanged, this.error, this.max = 40, this.hint});
  final String label;
  final String value;
  final ValueChanged<String> onChanged;
  final String? error;
  final int max;
  final String? hint;
  @override
  State<TextBox> createState() => _TextBoxState();
}

class _TextBoxState extends State<TextBox> {
  late final TextEditingController _c = TextEditingController(text: widget.value);

  @override
  void didUpdateWidget(TextBox old) {
    super.didUpdateWidget(old);
    if (widget.value != _c.text) _c.text = widget.value;
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExTextField(
    controller: _c,
    maxLength: widget.max,
    decoration: InputDecoration(labelText: widget.label, errorText: widget.error, hintText: widget.hint, counterText: ''),
    onChanged: widget.onChanged,
  );
}

/// A length: a number and what it is counted in (days, weeks, months).
class SpanField extends StatelessWidget {
  const SpanField({super.key, required this.label, required this.n, required this.unit, required this.onChanged, this.zero = false});
  final String label;
  final int? n;
  final Unit unit;
  final void Function(int? n, Unit unit) onChanged;

  /// 0 is fine (no holiday).
  final bool zero;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(label, style: Ex.text(size: 14, weight: FontWeight.w600)),
      ),
      Wrap(
        spacing: 10,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          NumberBox(label: 'How many', value: n, width: 104, max: 999, onChanged: (v) => onChanged(v, unit)),
          SizedBox(
            width: 230,
            child: Segments<Unit>(
              expand: true,
              height: 44,
              items: [for (final u in Unit.values) (u, unitWords[u]!.$2[0].toUpperCase() + unitWords[u]!.$2.substring(1))],
              value: unit,
              onChanged: (u) => onChanged(n, u),
            ),
          ),
        ],
      ),
    ],
  );
}

/// A line of quiet words under a field: what it does.
class Hint extends StatelessWidget {
  const Hint(this.text, {super.key, this.bad = false});
  final String text;
  final bool bad;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Text(text, style: Ex.text(size: 13, color: bad ? Ex.redInk : kMuted, height: 1.4)),
  );
}

/// A percent typed in a labelled box (75, 79.99): `onChanged` gets hundredths of a percent, or null while the box holds no percent from 0 to 100.
class PercentBox extends StatefulWidget {
  const PercentBox({super.key, required this.label, required this.value, required this.onChanged, this.enabled = true, this.error});
  final String label;
  final int? value;
  final ValueChanged<int?> onChanged;
  final bool enabled;
  final String? error;
  @override
  State<PercentBox> createState() => _PercentBoxState();
}

class _PercentBoxState extends State<PercentBox> {
  late final TextEditingController _c = TextEditingController(text: widget.value == null ? '' : percentText(widget.value!));

  @override
  void didUpdateWidget(PercentBox old) {
    super.didUpdateWidget(old);
    if (widget.value != parsePercent(_c.text) && widget.value != null) _c.text = percentText(widget.value!);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExTextField(
    controller: _c,
    enabled: widget.enabled,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')), LengthLimitingTextInputFormatter(6)],
    decoration: InputDecoration(labelText: widget.label, suffixText: '%', errorText: widget.error, counterText: ''),
    onChanged: (t) => widget.onChanged(parsePercent(t)),
  );
}
