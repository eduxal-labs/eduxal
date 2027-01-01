// Step 1 of making a timetable: the teaching days and the bell times, grade by grade (the earlier app's
// "days and slots" step, once for every grade, each next grade a copy of the one before).
//
//   a heading with the grade (tap it to jump to another), the note, the classes with times of their own,
//   the day tabs, "Starts at" on wheels, the slots with their worked-out times (tap one to change it, drag to
//   reorder), Lesson / Break / Lunch that ask for a length, Copy from another day.
// What it edits is in bell_state.dart; how it is saved in bell_plan.dart.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../screens/office_a_common.dart' show hm;
import '../screens/office_b_common.dart' show Field, box;
import '../ui/kit.dart';
import '../ui/make_sheet.dart' show openMake;
import 'bell_plan.dart';
import 'bell_state.dart';

/// "8 lessons · 08:00 to 15:20", or "No lessons yet".
String daySummary(BDay d) => d.lessons == 0 ? 'No lessons yet' : '${d.lessons == 1 ? '1 lesson' : '${d.lessons} lessons'} · ${hm(d.times.first.starts)} to ${hm(d.end)}';

class BellStep extends StatelessWidget {
  const BellStep({super.key, required this.c, required this.top, this.onSave});
  final BellController c;

  /// Save (keeps what was changed, and stays).
  final VoidCallback? onSave;

  /// The teaching days row, above the grades.
  final Widget top;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: c,
    builder: (context, _) {
      final g = c.grade;
      if (g == null) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            top,
            const SizedBox(height: 14),
            const Note('There are no classes yet. Add a class first, then set its bell times here.', tint: Tint.amber, icon: Icons.warning_amber_rounded),
          ],
        );
      }
      final note = c.note(c.at);
      final follows = c.can ? c.follows(c.at) : null;
      final day = c.dayShown;
      final multi = g.classes.length > 1;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          top,
          const SizedBox(height: 18),
          _Heading(c: c),
          if (c.can && (c.changed || c.canUndo || c.canRedo)) ...[const SizedBox(height: 10), _SaveBar(c: c, onSave: onSave)],
          if (!c.can) ...[
            const SizedBox(height: 10),
            const Note('You can look at the bell times here. People who manage the timetable can change them.', tint: Tint.muted),
          ] else if (note != null) ...[
            const SizedBox(height: 10),
            Note(note, tint: c.view().touched ? Tint.amber : Tint.teal, icon: c.view().touched ? Icons.edit_outlined : Icons.info_outline),
          ],
          if (follows != null) ...[const SizedBox(height: 8), Note(follows, tint: Tint.muted, icon: Icons.groups_outlined)],
          if (multi) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Segments<String?>(
                    key: const ValueKey('bell-classes'),
                    items: [(null, 'All classes'), for (final k in g.classes) (k.id, k.name)],
                    value: c.klass,
                    onChanged: c.pickClass,
                    expand: false,
                  ),
                ),
                if (c.can && c.ownTimes) ...[const SizedBox(width: 8), Tip(icon: Icons.undo, label: 'Reset', hint: 'Back to the times of ${g.name}', onPressed: c.resetClass)],
              ],
            ),
            if (c.klass != null) ...[
              const SizedBox(height: 8),
              Text(
                c.ownTimes ? '${g.classes.firstWhere((k) => k.id == c.klass).name} has its own times. Reset puts it back to ${g.name}\'s.' : 'Same as the other classes of ${g.name}. Change it to give this class its own times.',
                style: Ex.text(size: 13, color: kMuted),
              ),
            ],
          ],
          const SizedBox(height: 14),
          Segments<int>(key: const ValueKey('bell-days'), items: [for (final d in c.days) (d, dayShort[d - 1])], value: c.weekday, onChanged: c.pickDay),
          const SizedBox(height: 12),
          _StartsAt(key: ValueKey('starts-${c.at}'), c: c, day: day),
          const SizedBox(height: 18),
          _Slots(c: c, day: day),
        ],
      );
    },
  );
}

/// What is changed and not saved, with Undo, Redo and Save.
class _SaveBar extends StatelessWidget {
  const _SaveBar({required this.c, required this.onSave});
  final BellController c;
  final VoidCallback? onSave;

  @override
  Widget build(BuildContext context) => Row(
    key: const ValueKey('bell-save-bar'),
    children: [
      // what is changed is said by the note above; only an empty bar says so
      Expanded(child: c.changed ? const SizedBox.shrink() : Text('Nothing to save.', style: Ex.text(size: 13, color: kMuted))),
      Tip(icon: Icons.undo, label: 'Undo', onPressed: c.canUndo ? c.undo : null),
      Tip(icon: LucideIcons.redo2, label: 'Redo', onPressed: c.canRedo ? c.redo : null),
      const SizedBox(width: 6),
      FilledButton(onPressed: c.changed ? onSave : null, child: const Text('Save')),
    ],
  );
}

/// The grade's name, "Grade 2 of 9", and a way to jump to another grade.
class _Heading extends StatelessWidget {
  const _Heading({required this.c});
  final BellController c;

  Future<void> _jump(BuildContext context) async {
    final i = await pickOne<int>(
      context,
      title: 'Go to a grade',
      options: [
        for (var k = 0; k < c.grades.length; k++)
          (k, c.grades[k].name, c.view(k).touched ? 'Changed' : (c.isSet(k) ? 'Saved' : 'Not saved yet')),
      ],
    );
    if (i != null) c.jump(i);
  }

  @override
  Widget build(BuildContext context) {
    final g = c.grade!;
    final many = c.grades.length > 1;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                button: many,
                label: '${g.name}. Tap to go to another grade',
                child: InkWell(
                  key: const ValueKey('bell-heading'),
                  borderRadius: BorderRadius.circular(10),
                  onTap: many ? () => _jump(context) : null,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(child: Text(g.name, style: Ex.heading(size: 22), maxLines: 2, overflow: TextOverflow.ellipsis)),
                        if (many) ...[const SizedBox(width: 6), const Icon(Icons.unfold_more, size: 20, color: Ex.faint)],
                      ],
                    ),
                  ),
                ),
              ),
              Text('Grade ${c.at + 1} of ${c.grades.length}', style: Ex.text(size: 13.5, color: kMuted)),
            ],
          ),
        ),
        MakeGate(
          make: const Make('bells'),
          builder: (ctx, can) => can ? Padding(padding: const EdgeInsets.only(left: 8), child: Tip(icon: Icons.auto_fix_high, label: 'Generate', onPressed: () => openMake(ctx, const Make('bells')))) : const SizedBox.shrink(),
        ),
      ],
    );
  }
}

/// "Starts at 08:00": a tap opens the wheels.
class _StartsAt extends StatefulWidget {
  const _StartsAt({super.key, required this.c, required this.day});
  final BellController c;
  final BDay day;
  @override
  State<_StartsAt> createState() => _StartsAtState();
}

class _StartsAtState extends State<_StartsAt> {
  bool open = false;
  @override
  Widget build(BuildContext context) {
    final can = widget.c.can;
    final start = widget.day.start;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          color: Ex.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: kCardBorder)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: const ValueKey('bell-starts'),
            onTap: can ? () => setState(() => open = !open) : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  const Icon(LucideIcons.sunrise, size: 20, color: kBody),
                  const SizedBox(width: 12),
                  Expanded(child: Text('Starts at', style: Ex.text(size: 15))),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                    decoration: BoxDecoration(color: Ex.paper3, borderRadius: BorderRadius.circular(20)),
                    child: Text(hm(start), style: Ex.text(size: 14, weight: FontWeight.w600)),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (open && can) ...[
          const SizedBox(height: 8),
          TimeInput(value: start, onChanged: (v) => widget.c.editDay((d) => d.withStart(v))),
        ],
      ],
    );
  }
}

class _Slots extends StatelessWidget {
  const _Slots({required this.c, required this.day});
  final BellController c;
  final BDay day;

  static const _icons = {kLesson: Icons.menu_book_outlined, kBreak: Icons.free_breakfast_outlined, kLunch: Icons.restaurant_outlined, kOther: Icons.event_note_outlined};

  Future<void> _add(BuildContext context, int kind) async {
    final m = await askLength(context, kind);
    if (m != null) c.editDay((d) => d.add(BSlot(kind, m)));
  }

  Future<void> _edit(BuildContext context, int i) async {
    final slot = day.slots[i];
    final name = day.times[i].name;
    final r = await openSheet<_SlotEdit>(
      context,
      title: name,
      builder: (ctx) => _SlotForm(slot: slot, autoName: name),
    );
    if (r == null) return;
    if (r.remove) {
      c.editDay((d) => d.removeAt(i));
    } else {
      c.editDay((d) => d.replace(i, r.slot!));
    }
  }

  Future<void> _copy(BuildContext context) async {
    final from = c.copyFrom();
    final w = c.shown;
    final pick = await pickOne<int>(
      context,
      title: 'Copy a day to ${dayLong[c.weekday - 1]}',
      options: [for (final d in from) (d, dayLong[d - 1], daySummary(w.on(d)))],
    );
    if (pick != null) c.copyDay(pick);
  }

  @override
  Widget build(BuildContext context) {
    final can = c.can;
    final times = day.times;
    final copyFrom = c.copyFrom();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: GroupTitle('Slots')),
            if (can && copyFrom.isNotEmpty) _SmallButton(key: const ValueKey('bell-copy'), label: 'Copy', icon: Icons.copy_outlined, onTap: () => _copy(context)),
          ],
        ),
        const SizedBox(height: 10),
        if (times.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 26),
            decoration: BoxDecoration(color: Ex.white, border: Border.all(color: kCardBorder), borderRadius: BorderRadius.circular(18)),
            child: Column(
              children: [
                const Icon(Icons.schedule, size: 26, color: Ex.faint),
                const SizedBox(height: 8),
                Text('No slots yet', style: Ex.text(size: 15, weight: FontWeight.w600)),
                const SizedBox(height: 4),
                Text(can ? 'Add the first lesson below.' : 'Nothing is set for this day.', style: Ex.text(size: 13.5, color: kMuted), textAlign: TextAlign.center),
              ],
            ),
          )
        else
          Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(color: Ex.white, border: Border.all(color: kCardBorder), borderRadius: BorderRadius.circular(18)),
            child: ReorderableListView.builder(
              key: const ValueKey('bell-slots'),
              shrinkWrap: true,
              primary: false,
              physics: const NeverScrollableScrollPhysics(),
              buildDefaultDragHandles: false,
              itemCount: times.length,
              onReorderItem: (from, to) {
                if (from != to) c.editDay((d) => d.move(from, to));
              },
              proxyDecorator: (child, i, a) => Material(color: Ex.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Rad.button), side: const BorderSide(color: Ex.line3)), child: child),
              itemBuilder: (ctx, i) {
                final t = times[i];
                final slot = day.slots[i];
                final gap = slot.gap == 0
                    ? ''
                    : slot.gap > 0
                    ? ' · ${slot.gap} min after the one before'
                    : ' · starts ${-slot.gap} min before the one before ends';
                return DecoratedBox(
                  key: ValueKey('slot-$i-${t.name}-${t.starts}'),
                  decoration: BoxDecoration(border: i == times.length - 1 ? null : const Border(bottom: BorderSide(color: kLine))),
                  child: Item(
                    leading: can
                        ? ReorderableDragStartListener(
                            index: i,
                            child: ExHint(
                              message: 'Drag',
                              child: SizedBox(width: 28, height: 28, child: Icon(LucideIcons.gripVertical, size: 20, color: Ex.faint)),
                            ),
                          )
                        : SizedBox(width: 28, child: Icon(_icons[t.kind] ?? Icons.schedule, size: 20, color: kBody)),
                    icon: _icons[t.kind] ?? Icons.schedule,
                    tint: t.kind == kLesson ? Tint.ink : Tint.muted,
                    title: t.name,
                    meta: '${hm(t.starts)} to ${hm(t.ends)}$gap',
                    right: '${t.ends - t.starts} min',
                    onTap: can ? () => _edit(ctx, i) : null,
                  ),
                );
              },
            ),
          ),
        const SizedBox(height: 10),
        Text(daySummary(day), key: const ValueKey('bell-summary'), style: Ex.text(size: 13.5, color: kMuted)),
        if (can) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _SmallButton(key: const ValueKey('bell-add-lesson'), label: 'Lesson', icon: Icons.add, onTap: () => _add(context, kLesson)),
              _SmallButton(key: const ValueKey('bell-add-break'), label: 'Break', icon: Icons.add, onTap: () => _add(context, kBreak)),
              _SmallButton(key: const ValueKey('bell-add-lunch'), label: 'Lunch', icon: Icons.add, onTap: () => _add(context, kLunch)),
            ],
          ),
        ],
      ],
    );
  }
}

/// A small one-word button.
class _SmallButton extends StatelessWidget {
  const _SmallButton({super.key, required this.label, required this.icon, required this.onTap});
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: Ex.white,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Rad.chip), side: BorderSide(color: Ex.line3)),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 17, color: Ex.ink),
            const SizedBox(width: 7),
            Text(label, style: Ex.text(size: 14.5, weight: FontWeight.w600)),
          ],
        ),
      ),
    ),
  );
}

// ---------- asking for a length ----------

const _title = {kLesson: 'Add a lesson', kBreak: 'Add a break', kLunch: 'Add lunch'};
const _presets = {kLesson: lessonLengths, kBreak: breakLengths, kLunch: lunchLengths, kOther: lessonLengths};
const _start = {kLesson: 40, kBreak: 10, kLunch: 40, kOther: 20};

/// Asks how long a lesson, break or lunch lasts: a few usual lengths, or any number of minutes from 5 to 240.
Future<int?> askLength(BuildContext context, int kind) => openSheet<int>(
  context,
  title: _title[kind] ?? 'Add',
  builder: (ctx) => _LengthForm(kind: kind, initial: _start[kind] ?? 40, action: 'Add', onDone: (m) => Navigator.of(ctx).pop(m)),
);

class _LengthForm extends StatefulWidget {
  const _LengthForm({required this.kind, required this.initial, required this.action, required this.onDone});
  final int kind;
  final int initial;
  final String action;
  final void Function(int minutes) onDone;
  @override
  State<_LengthForm> createState() => _LengthFormState();
}

class _LengthFormState extends State<_LengthForm> {
  late int? minutes = widget.initial;
  late final ctl = TextEditingController(text: '${widget.initial}');

  @override
  void dispose() {
    ctl.dispose();
    super.dispose();
  }

  bool get valid => minutes != null && minutes! >= minLength && minutes! <= maxLength;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final m in _presets[widget.kind] ?? lessonLengths)
            LengthChip('$m min', on: minutes == m, key: ValueKey('length-$m'), onTap: () => setState(() {
              minutes = m;
              ctl.text = '$m';
            })),
        ],
      ),
      const SizedBox(height: 16),
      Field(
        label: 'Or any number of minutes',
        hint: valid || minutes == null ? 'From $minLength to $maxLength.' : null,
        child: ExTextField(
          key: const ValueKey('length-minutes'),
          controller: ctl,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(3)],
          decoration: box(hint: 'Minutes'),
          onChanged: (v) => setState(() => minutes = int.tryParse(v)),
          onSubmitted: (_) => valid ? widget.onDone(minutes!) : null,
        ),
      ),
      if (!valid && minutes != null) Padding(padding: const EdgeInsets.only(bottom: 10), child: Text('A slot lasts from $minLength to $maxLength minutes.', style: Ex.text(size: 13, color: Ex.redInk))),
      const SizedBox(height: 4),
      FilledButton(
        key: const ValueKey('length-done'),
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
        onPressed: valid ? () => widget.onDone(minutes!) : null,
        child: Text(widget.action),
      ),
    ],
  );
}

/// A choice chip (the app's own look, as in the time wheels).
class LengthChip extends StatelessWidget {
  const LengthChip(this.label, {super.key, required this.on, required this.onTap});
  final String label;
  final bool on;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: on,
    child: Material(
      color: on ? Ex.ink : Ex.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Rad.chip), side: BorderSide(color: on ? Ex.ink : Ex.line)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          child: Text(label, style: Ex.text(size: 14, color: on ? Colors.white : Ex.ink)),
        ),
      ),
    ),
  );
}

// ---------- changing a slot ----------

class _SlotEdit {
  const _SlotEdit(this.slot, this.remove);
  final BSlot? slot;
  final bool remove;
}

class _SlotForm extends StatefulWidget {
  const _SlotForm({required this.slot, required this.autoName});
  final BSlot slot;
  final String autoName;
  @override
  State<_SlotForm> createState() => _SlotFormState();
}

class _SlotFormState extends State<_SlotForm> {
  late int? minutes = widget.slot.minutes;
  late final length = TextEditingController(text: '${widget.slot.minutes}');
  late final name = TextEditingController(text: widget.slot.name ?? '');
  late int gap = widget.slot.gap;

  @override
  void dispose() {
    length.dispose();
    name.dispose();
    super.dispose();
  }

  bool get valid => minutes != null && minutes! >= minLength && minutes! <= maxLength;

  void _save() {
    final n = name.text.trim();
    final s = widget.slot;
    // a name left empty, or the one the app gives, stays the app's own (it renumbers by itself)
    final custom = n.isEmpty || n == widget.autoName && s.name == null ? null : n;
    Navigator.of(context).pop(_SlotEdit(BSlot(s.kind, minutes!, name: custom, gap: gap), false));
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text('Length', style: Ex.text(size: 13, weight: FontWeight.w600, color: kBody)),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final m in _presets[widget.slot.kind] ?? lessonLengths)
            LengthChip('$m min', on: minutes == m, key: ValueKey('length-$m'), onTap: () => setState(() {
              minutes = m;
              length.text = '$m';
            })),
        ],
      ),
      const SizedBox(height: 12),
      ExTextField(
        key: const ValueKey('length-minutes'),
        controller: length,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(3)],
        decoration: box(hint: 'Minutes, $minLength to $maxLength'),
        onChanged: (v) => setState(() => minutes = int.tryParse(v)),
      ),
      if (!valid && minutes != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text('A slot lasts from $minLength to $maxLength minutes.', style: Ex.text(size: 13, color: Ex.redInk))),
      const SizedBox(height: 16),
      Field(
        label: 'Name',
        hint: 'Leave it empty to use ${widget.autoName}.',
        child: ExTextField(key: const ValueKey('slot-name'), controller: name, maxLength: 60, decoration: box(hint: widget.autoName).copyWith(counterText: '')),
      ),
      if (gap != 0)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(
            children: [
              Expanded(child: Text(gap > 0 ? '$gap minutes empty before it.' : 'It starts ${-gap} minutes before the one before ends.', style: Ex.text(size: 13.5, color: kMuted))),
              _SmallButton(label: 'No gap', icon: Icons.close, onTap: () => setState(() => gap = 0)),
            ],
          ),
        ),
      FilledButton(
        key: const ValueKey('slot-save'),
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
        onPressed: valid ? _save : null,
        child: const Text('Save'),
      ),
      const SizedBox(height: 8),
      OutlinedButton(
        key: const ValueKey('slot-remove'),
        style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48), foregroundColor: Ex.redInk, side: const BorderSide(color: kCardBorder)),
        onPressed: () => Navigator.of(context).pop(const _SlotEdit(null, true)),
        child: const Text('Remove'),
      ),
    ],
  );
}
