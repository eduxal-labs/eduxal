// A one-time code as separate digit boxes (6 by default). One hidden text field takes the typing,
// paste and autofill; the boxes only show it, so a pasted or autofilled code fills every box at once.

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import '../theme.dart';
import 'controls.dart';

class CodeBoxes extends StatefulWidget {
  const CodeBoxes({super.key, required this.controller, this.length = 6, this.onChanged, this.onCompleted, this.autofocus = true, this.error = false});
  final TextEditingController controller;
  final int length;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onCompleted;
  final bool autofocus;
  final bool error;
  @override
  State<CodeBoxes> createState() => _CodeBoxesState();
}

class _CodeBoxesState extends State<CodeBoxes> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
    widget.controller.addListener(_update);
  }

  void _update() => setState(() {});

  @override
  void dispose() {
    widget.controller.removeListener(_update);
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = widget.controller.text;
    return Semantics(
      label: 'Code, ${widget.length} digits',
      child: GestureDetector(
        onTap: () => _focus.requestFocus(),
        child: Stack(
          children: [
            Row(
              children: [
                for (var i = 0; i < widget.length; i++) ...[
                  if (i > 0) SizedBox(width: i == widget.length ~/ 2 ? 14 : 8),
                  Expanded(child: _box(i < text.length ? text[i] : '', _focus.hasFocus && (i == text.length || (i == widget.length - 1 && text.length == widget.length)))),
                ],
              ],
            ),
            // The real input: invisible, covering the boxes.
            Positioned.fill(
              child: Opacity(
                opacity: 0,
                child: ExTextField(
                  controller: widget.controller,
                  focusNode: _focus,
                  autofocus: widget.autofocus,
                  keyboardType: TextInputType.number,
                  maxLength: widget.length,
                  showCursor: false,
                  enableInteractiveSelection: true,
                  autofillHints: const [AutofillHints.oneTimeCode],
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(counterText: '', border: InputBorder.none, filled: false),
                  onChanged: (v) {
                    widget.onChanged?.call(v);
                    if (v.length == widget.length) widget.onCompleted?.call(v);
                  },
                  onSubmitted: (v) {
                    if (v.length == widget.length) widget.onCompleted?.call(v);
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _box(String digit, bool active) => AnimatedContainer(
    duration: const Duration(milliseconds: 120),
    height: 56,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: Ex.white,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(
        color: widget.error ? Ex.redInk : (active ? Ex.teal : Ex.line3),
        width: active || widget.error ? 2 : 1,
      ),
    ),
    child: Text(digit, style: Ex.heading(size: 24, weight: FontWeight.w700)),
  );
}
