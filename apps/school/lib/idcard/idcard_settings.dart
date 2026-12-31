// School, Settings, Student ID: pick one of the designs from real previews (with the school's own name and logo and a sample student), the school's
// colours (up to three, checked for how well they read), and the line printed on the back. Saved for the school and shared with every device; only
// people who may change the school's settings see the controls. Everyone else sees the card as it is.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:flutter/services.dart';

import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../screens/office_b_common.dart' show Field, SheetButtons, box, sheet;
import '../ui/switch_row.dart' show tellIfRefused;
import '../ui/icons.dart';
import '../ui/kit.dart';
import '../ui/logo.dart' show schoolLogoBytes;
import '../ui/scope.dart';
import 'idcard_data.dart';
import 'idcard_faces.dart';
import 'idcard_view.dart';

bool mayChangeIdCard(SchoolCtx s) =>
    s.access.owner || s.access.anywhere('idcard', 'set');

/// A made-up student for previews. Never a real one.
IdCard sampleStudentCard(String school, Uint8List? logo, String? contact) =>
    IdCard(
      school: school,
      logo: logo,
      name: 'Amina Wanjiru Kamau',
      number: 1042,
      code: idCardCode('0' * 24, '0' * 24),
      klass: 'Form 3 East',
      born: '14 Mar 2009',
      sex: 'Female',
      validUntil: '30 Nov 2027',
      contact: contact,
    );

/// The colour choices offered, as swatches.
const idSwatches = <int>[
  0xFF1F4E8C,
  0xFF0B3D91,
  0xFF14532D,
  0xFF0B6E4F,
  0xFF00695C,
  0xFF7A1F2B,
  0xFFB91C1C,
  0xFF5B2A86,
  0xFF1E293B,
  0xFF111827,
  0xFFF2B705,
  0xFFFACC15,
  0xFFEA580C,
  0xFF0EA5E9,
  0xFF22A06B,
  0xFFE11D74,
  0xFFFFFFFF,
  0xFFE5E7EB,
];

class IdCardSettingsPage extends StatefulWidget {
  const IdCardSettingsPage({super.key});
  @override
  State<IdCardSettingsPage> createState() => _IdCardSettingsPageState();
}

class _IdCardSettingsPageState extends State<IdCardSettingsPage> {
  int? _design;
  List<Color>? _colors;
  String? _contact;
  Uint8List? _logo;
  bool _logoAsked = false;
  final _flip = GlobalKey<IdCardFlipState>();
  late final TextEditingController _contactField = TextEditingController();
  bool _contactSeen = false;

  @override
  void dispose() {
    _contactField.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    if (!_logoAsked) {
      _logoAsked = true;
      schoolLogoBytes(s.id).then((b) {
        if (mounted && b != null) setState(() => _logo = b);
      });
    }
    return SchoolWatch<IdSetting>(
      tables: const {'idcard'},
      query: (db, s) => readIdSetting(db, s.name),
      builder: (context, saved) {
        final can = mayChangeIdCard(s);
        final design = _design ?? saved.design;
        final colors = _colors ?? saved.colors;
        final contact = _contact ?? saved.contact ?? '';
        if (!_contactSeen) {
          _contactSeen = true;
          _contactField.text = contact;
        }
        final now = IdSetting(
          design: design,
          colors: colors,
          contact: contact.isEmpty ? null : contact,
          chosen: true,
        );
        final changed =
            _design != null && _design != saved.design ||
            _colors != null &&
                colorsText(_colors!) != colorsText(saved.colors) ||
            _contact != null && (_contact!.trim()) != (saved.contact ?? '');
        final card = sampleStudentCard(s.name, _logo, now.contact);
        final wide = isWide(context);
        final preview = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // a real card on the page: 85.60 x 53.98 mm is about 324 x 204 pixels
            Center(
              child: IdCardFlip(key: _flip, card: card, setting: now),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(LucideIcons.pointer, size: 14, color: Ex.muted),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    'A sample student. Tap the card to see the back.',
                    style: Ex.text(size: 12.5, color: Ex.muted),
                  ),
                ),
              ],
            ),
          ],
        );
        final controls = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Group(
              title: 'Design',
              top: wide ? 0 : 18,
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: LayoutBuilder(
                    builder: (context, box) {
                      final cols = box.maxWidth >= 760
                          ? 4
                          : (box.maxWidth >= 470
                                ? 3
                                : (box.maxWidth >= 300 ? 2 : 1));
                      final w =
                          ((box.maxWidth - 12 * (cols - 1)) / cols)
                              .floorToDouble() -
                          1;
                      return Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          for (final d in idDesigns)
                            _DesignTile(
                              width: w,
                              name: d.name,
                              selected: d.n == design,
                              enabled: can,
                              card: card,
                              setting: now,
                              design: d.n,
                              onTap: () => setState(() => _design = d.n),
                            ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
            Group(
              title: 'Colours',
              top: 18,
              children: [
                for (var i = 0; i < 3; i++)
                  if (i < colors.length || (i == colors.length && can))
                    _ColorRow(
                      label: [
                        'Main colour',
                        'Second colour',
                        'Third colour',
                      ][i],
                      color: i < colors.length ? colors[i] : null,
                      can: can,
                      onTap: () async {
                        final c = await _pickColor(
                          context,
                          ['Main colour', 'Second colour', 'Third colour'][i],
                          i < colors.length ? colors[i] : null,
                        );
                        if (c != null)
                          setState(
                            () => _colors = [
                              ...colors.take(i),
                              c,
                              ...colors.skip(i + 1),
                            ],
                          );
                      },
                      onRemove: i > 0 && i == colors.length - 1 && can
                          ? () => setState(
                              () => _colors = colors.take(i).toList(),
                            )
                          : null,
                    ),
              ],
            ),
            if (can)
              Group(
                title: 'On the back',
                top: 18,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(14),
                    child: Field(
                      label: 'School contact',
                      hint:
                          'Optional. A phone number or an address for whoever finds a card.',
                      child: ExTextField(
                        controller: _contactField,
                        maxLength: 120,
                        inputFormatters: [
                          FilteringTextInputFormatter.deny(RegExp(r'[\r\n]')),
                        ],
                        onChanged: (v) => setState(() => _contact = v),
                        decoration: box(
                          hint: '0712 345 678 · PO Box 12, Nyeri',
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            if (can) ...[
              if (saved.chosen)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: TextButton(
                    onPressed: () => _reset(context),
                    child: const Text('Use the standard card'),
                  ),
                ),
            ] else
              const Padding(
                padding: EdgeInsets.only(top: 16),
                child: Note(
                  'Only people who may change the school\'s settings can change the card.',
                  tint: Tint.muted,
                ),
              ),
          ],
        );
        final body = wide
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 5, child: preview),
                  const SizedBox(width: 32),
                  Expanded(flex: 5, child: controls),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [preview, controls],
              );
        return DrillPage(
          title: 'Student ID',
          subtitle: 'The card every student gets',
          action: can ? 'Save' : null,
          onAction: changed ? () => _save(context, now) : null,
          children: [body],
        );
      },
    );
  }

  void _save(BuildContext context, IdSetting now) {
    final s = School.of(context);
    final contact = (now.contact ?? '').replaceAll(RegExp(r'\s+'), ' ').trim();
    final colors = colorsText(now.colors);
    s.sync.act(
      'idcard',
      'set',
      IdcardSet(
        design: Int64(now.design),
        colors: colors,
        contact: contact.isEmpty ? null : contact,
      ),
      what: 'Student ID: ${idDesigns[now.design].name}',
      local: (l) => l.put('idcard', {
        'id': bytesOf(s.id),
        'design': now.design,
        'colors': colors,
        'updated': DateTime.now().millisecondsSinceEpoch,
        'contact': contact.isEmpty ? null : contact,
      }),
    );
    tellIfRefused(
      s.sync,
      'The school did not allow that. The card stays as it was.',
    );
    setState(() {
      _design = null;
      _colors = null;
      _contact = null;
    });
    done('Student ID saved.', offline: !s.sync.online);
  }

  Future<void> _reset(BuildContext context) async {
    final s = School.of(context);
    if (!await confirm(
      context,
      title: 'Use the standard card?',
      body:
          'The school goes back to the first design and its own colours. Cards on every device change.',
      yes: 'Use it',
    ))
      return;
    s.sync.act(
      'idcard',
      'reset',
      IdcardReset(),
      what: 'Student ID: the standard card',
      local: (l) => l.remove('idcard', {'id': bytesOf(s.id)}),
    );
    tellIfRefused(
      s.sync,
      'The school did not allow that. The card stays as it was.',
    );
    if (!mounted) return;
    setState(() {
      _design = null;
      _colors = null;
      _contact = null;
      _contactField.text = '';
    });
    done('Back to the standard card.', offline: !s.sync.online);
  }
}

/// One design, drawn for real, to choose by.
class _DesignTile extends StatelessWidget {
  const _DesignTile({
    required this.width,
    required this.name,
    required this.selected,
    required this.enabled,
    required this.card,
    required this.setting,
    required this.design,
    required this.onTap,
  });
  final double width;
  final String name;
  final bool selected, enabled;
  final IdCard card;
  final IdSetting setting;
  final int design;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final w = width;
    return Semantics(
      button: true,
      selected: selected,
      label: '$name design${selected ? ', chosen' : ''}',
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: enabled ? onTap : null,
        child: Container(
          width: w,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? Ex.tealInk : Ex.line3,
              width: selected ? 2.5 : 1,
            ),
            color: selected ? Tint.teal.bg : null,
          ),
          child: Column(
            children: [
              ExcludeSemantics(
                child: IdFace(
                  card: card,
                  setting: setting,
                  design: design,
                  side: IdSide.front,
                ),
              ),
              const SizedBox(height: 6),
              ExcludeSemantics(
                child: IdFace(
                  card: card,
                  setting: setting,
                  design: design,
                  side: IdSide.back,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (selected) ...[
                    Icon(Icons.check_circle, size: 16, color: Ex.tealInk),
                    const SizedBox(width: 4),
                  ],
                  Flexible(
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Ex.text(size: 13.5, weight: FontWeight.w700),
                    ),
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

class _ColorRow extends StatelessWidget {
  const _ColorRow({
    required this.label,
    required this.color,
    required this.can,
    required this.onTap,
    this.onRemove,
  });
  final String label;
  final Color? color;
  final bool can;
  final VoidCallback onTap;
  final VoidCallback? onRemove;
  @override
  Widget build(BuildContext context) {
    final c = color;
    if (c == null) {
      return Item(
        icon: Icons.add_circle_outline,
        tint: Tint.muted,
        title: 'Add a colour',
        meta: 'Up to three. The first leads.',
        chevron: true,
        onTap: onTap,
      );
    }
    final check = checkColor(c);
    return Item(
      icon: LucideIcons.palette,
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: c,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Ex.line3),
        ),
      ),
      title: '$label · ${hexOfColor(c)}',
      meta: check.note,
      tint: check.readable ? Tint.ink : Tint.amber,
      tag: check.readable ? 'Readable' : 'Adjusted',
      tagTint: check.readable ? Tint.teal : Tint.amber,
      chevron: can,
      onTap: can ? onTap : null,
      trailing: onRemove == null
          ? null
          : Tip(
              icon: LucideIcons.x,
              label: 'Remove',
              size: 16,
              onPressed: onRemove,
            ),
    );
  }
}

/// Choose a colour from the swatches, or type its six-digit code. Null when closed.
Future<Color?> _pickColor(BuildContext context, String title, Color? now) =>
    sheet<Color>(
      context,
      title: title,
      builder: (c) => _ColorPicker(now: now),
    );

class _ColorPicker extends StatefulWidget {
  const _ColorPicker({this.now});
  final Color? now;
  @override
  State<_ColorPicker> createState() => _ColorPickerState();
}

class _ColorPickerState extends State<_ColorPicker> {
  late Color? _color = widget.now;
  late final TextEditingController _hex = TextEditingController(
    text: widget.now == null ? '' : hexOfColor(widget.now!),
  );

  @override
  void dispose() {
    _hex.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _color;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final v in idSwatches)
              Semantics(
                button: true,
                selected: c != null && c.toARGB32() == v,
                label: 'Colour ${hexOfColor(Color(v))}',
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => setState(() {
                    _color = Color(v);
                    _hex.text = hexOfColor(Color(v));
                  }),
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Color(v),
                      border: Border.all(
                        color: c != null && c.toARGB32() == v
                            ? Ex.ink
                            : Ex.line3,
                        width: c != null && c.toARGB32() == v ? 3 : 1,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Field(
          label: 'Or type its code',
          hint: 'Six letters and digits, such as 1F4E8C',
          child: ExTextField(
            controller: _hex,
            maxLength: 7,
            autocorrect: false,
            textCapitalization: TextCapitalization.characters,
            onChanged: (v) => setState(() => _color = colorOfHex(v)),
            decoration: box(hint: '1F4E8C', prefix: '#'),
          ),
        ),
        if (c != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Note(
              checkColor(c).note,
              tint: checkColor(c).readable ? Tint.teal : Tint.amber,
            ),
          ),
        SheetButtons(
          primary: 'Use this colour',
          onPrimary: c == null ? null : () => Navigator.of(context).pop(c),
        ),
      ],
    );
  }
}
