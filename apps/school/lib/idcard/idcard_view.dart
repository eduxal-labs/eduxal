// A student's digital ID card: a card in 3D with real perspective and light. Tap it, or drag it sideways, to turn it over. When the device asks
// for reduced motion it does not turn: the two sides fade into each other. Works offline: the card is drawn from the data on the device, and a
// photo or logo that cannot be had shows initials instead.

import 'dart:math' as math;

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;

import '../data/access.dart' show Place, Scope;
import '../data/ids.dart';
import '../screens/file_queue.dart' show queueChanged;
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'idcard_data.dart';
import 'idcard_faces.dart';
import 'idcard_pdf.dart';

/// Whether this person may open this student's card: a teacher or office person who may see the student. Guardians and students
/// (who may see their own record) get no button; they are not who the card is made for here.
bool mayShowIdCard(SchoolCtx s, String student, List<Place> chain) =>
    s.access.can('students', 'view', chain) &&
    (s.access.owner || s.access.anywhere('staff', 'list'));

/// A card that turns. [back] starts it on its back; [onTurn] hears each turn (true = now showing the back).
class IdCardFlip extends StatefulWidget {
  const IdCardFlip({
    super.key,
    required this.card,
    required this.setting,
    this.design,
    this.back = false,
    this.onTurn,
    this.flat = false,
    this.maxWidth = idCardScreenWide,
  });
  final IdCard card;
  final IdSetting setting;

  /// A design to show instead of the school's own (the settings page tries designs this way).
  final int? design;
  final bool back;
  final ValueChanged<bool>? onTurn;

  /// No tilt and no shadow: a card lying flat (small previews).
  final bool flat;

  /// The widest the card is drawn: a real card on a screen is about 324 pixels wide; only the enlarged view asks for more.
  final double maxWidth;

  @override
  State<IdCardFlip> createState() => IdCardFlipState();
}

class IdCardFlipState extends State<IdCardFlip>
    with SingleTickerProviderStateMixin {
  late final AnimationController _turn = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
    value: widget.back ? 1 : 0,
  );
  bool _fade = false;
  bool _showBack = false;
  double _drag = 0;
  bool _startedBack = false;

  /// 0 front, 1 back.
  @visibleForTesting
  double get turned => _turn.value;
  bool get showingBack => _fade ? _showBack : _turn.value > 0.5;

  bool _sideShown = false;

  @override
  void initState() {
    super.initState();
    _showBack = widget.back;
    _sideShown = widget.back;
    // The side facing us changes half way round: say so (the label read aloud follows it).
    _turn.addListener(() {
      final b = _turn.value > 0.5;
      if (b != _sideShown && mounted) setState(() => _sideShown = b);
    });
  }

  @override
  void dispose() {
    _turn.dispose();
    super.dispose();
  }

  void flip() => _to(!showingBack);

  void _to(bool back) {
    if (_fade) {
      setState(() => _showBack = back);
    } else {
      _turn.animateTo(
        back ? 1 : 0,
        duration: const Duration(milliseconds: 650),
        curve: Curves.easeInOutCubicEmphasized,
      );
    }
    widget.onTurn?.call(back);
  }

  void _dragUpdate(DragUpdateDetails d, double width) {
    if (_fade) {
      _drag += d.delta.dx;
      return;
    }
    // Dragging the width of the card turns it half way round (a quarter of a turn per half width, so a short drag is enough).
    _turn.value = (_turn.value - d.delta.dx / width * 0.9).clamp(0.0, 1.0);
  }

  void _dragEnd(DragEndDetails d) {
    if (_fade) {
      if (_drag.abs() > 40) _to(!_showBack);
      _drag = 0;
      return;
    }
    final v = (d.primaryVelocity ?? 0);
    final back = v.abs() > 500 ? v < 0 : _turn.value > 0.5;
    _turn.animateTo(
      back ? 1 : 0,
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOutCubic,
    );
    if (back != _startedBack) widget.onTurn?.call(back);
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduce != _fade) {
      _fade = reduce;
      if (reduce) _showBack = _turn.value > 0.5;
    }
    final design = widget.design ?? widget.setting.design;
    // Each face is its own layer, drawn once: turning moves the layers, it does not draw them again (smooth on a cheap phone).
    final front = RepaintBoundary(
      child: IdFace(
        card: widget.card,
        setting: widget.setting,
        design: design,
        side: IdSide.front,
      ),
    );
    final back = RepaintBoundary(
      child: IdFace(
        card: widget.card,
        setting: widget.setting,
        design: design,
        side: IdSide.back,
      ),
    );
    return LayoutBuilder(
      builder: (context, box) {
        // The card is its real size, or what the room allows, and always exactly 85.60 : 53.98.
        final w = box.maxWidth.isFinite
            ? math.min(box.maxWidth, widget.maxWidth)
            : widget.maxWidth;
        final radius = idCardRadius / idCardWide * w;
        final Widget body;
        if (_fade) {
          body = AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: KeyedSubtree(
              key: ValueKey(_showBack),
              child: _showBack ? back : front,
            ),
          );
        } else {
          body = AnimatedBuilder(
            animation: _turn,
            builder: (context, _) {
              final t = _turn.value, angle = t * math.pi;
              final isBack = angle > math.pi / 2;
              // The side facing us; the other side is only ever seen mirrored, so it is turned half a turn to read the right way.
              final face = isBack
                  ? Transform(
                      alignment: Alignment.center,
                      transform: Matrix4.rotationY(math.pi),
                      child: back,
                    )
                  : front;
              final edge = math.sin(angle).abs();
              // Light comes from above left: a band of sheen slides across the card as it turns, and the card darkens towards edge-on.
              final sheen = ((isBack ? 1 - t : t) * 2 - 0.5).clamp(-0.3, 1.3);
              return Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, widget.flat ? 0 : 0.0011)
                  ..rotateY(angle),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(radius),
                    boxShadow: widget.flat
                        ? null
                        : [
                            BoxShadow(
                              color: const Color(
                                0xFF000000,
                              ).withValues(alpha: 0.2 - 0.08 * edge),
                              blurRadius: 8 + 6 * edge,
                              offset: Offset(
                                -4 * math.sin(angle),
                                2 + 2 * edge,
                              ),
                            ),
                          ],
                  ),
                  child: Stack(
                    children: [
                      face,
                      if (!widget.flat)
                        Positioned.fill(
                          child: IgnorePointer(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(radius),
                              child: DecoratedBox(
                                position: DecorationPosition.foreground,
                                decoration: BoxDecoration(
                                  color: const Color(
                                    0xFF0B1020,
                                  ).withValues(alpha: 0.38 * edge * edge),
                                ),
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [
                                        const Color(
                                          0xFFFFFFFF,
                                        ).withValues(alpha: 0),
                                        const Color(
                                          0xFFFFFFFF,
                                        ).withValues(alpha: 0.16 + 0.1 * edge),
                                        const Color(
                                          0xFFFFFFFF,
                                        ).withValues(alpha: 0),
                                      ],
                                      stops: [
                                        (sheen - 0.22).clamp(0.0, 1.0),
                                        sheen.clamp(0.0, 1.0),
                                        (sheen + 0.22).clamp(0.0, 1.0),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          );
        }
        return Semantics(
          container: true,
          button: true,
          label:
              'Student ID card of ${widget.card.name}, ${showingBack ? 'back' : 'front'}. Tap to turn it over.',
          onTap: flip,
          excludeSemantics: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: flip,
            onHorizontalDragStart: (_) => _startedBack = showingBack,
            onHorizontalDragUpdate: (d) => _dragUpdate(d, w),
            onHorizontalDragEnd: _dragEnd,
            child: ExcludeSemantics(
              child: Padding(
                padding: widget.flat
                    ? EdgeInsets.zero
                    : const EdgeInsets.symmetric(vertical: 10),
                child: Center(
                  child: SizedBox(
                    width: w,
                    height: w * idCardHigh / idCardWide,
                    child: body,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

extension on Widget {
  /// This widget in a box [width] wide that takes only the room it has.
  Widget sized(double width) => Flexible(
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: width),
      child: this,
    ),
  );
}

/// The card enlarged, for checking its details: as wide as the screen allows (up to 720), still exactly 85.60 : 53.98.
Future<void> openBigIdCard(
  BuildContext context,
  IdCard card,
  IdSetting setting, {
  bool back = false,
  int? design,
}) => Navigator.of(context, rootNavigator: true).push(
  MaterialPageRoute<void>(
    builder: (_) => Scaffold(
      backgroundColor: const Color(0xFF111827),
      appBar: AppBar(
        backgroundColor: const Color(0xFF111827),
        foregroundColor: Colors.white,
        leading: const CloseButton(),
        title: Text(card.name),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: IdCardFlip(
            card: card,
            setting: setting,
            design: design,
            back: back,
            maxWidth: 720,
          ),
        ),
      ),
    ),
  ),
);

/// A student's card on its own page, with Turn over and PDF.
class StudentIdPage extends StatefulWidget {
  const StudentIdPage({super.key, required this.student, this.back = false});
  final String student;
  final bool back;
  @override
  State<StudentIdPage> createState() => _StudentIdPageState();
}

class _StudentIdPageState extends State<StudentIdPage> {
  final _flip = GlobalKey<IdCardFlipState>();
  final _flipBack = GlobalKey<IdCardFlipState>();
  Future<IdCard?>? _card;
  String _key = '';
  bool _back = false;

  @override
  void initState() {
    super.initState();
    _back = widget.back;
  }

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    // a photo waiting on this device (or taken away) is on the card at once
    return ValueListenableBuilder<int>(
      valueListenable: queueChanged,
      builder: (context, queued, _) => _watch(context, s, queued),
    );
  }

  Widget _watch(BuildContext context, SchoolCtx s, int queued) {
    return SchoolWatch<(IdSetting, IdCard?)>(
      tables: const {'idcard', 'students', 'placements', 'streams', 'terms'},
      query: (db, s) {
        final set = readIdSetting(db, s.name);
        return (
          set,
          readIdCard(
            db,
            schoolId: s.id,
            schoolName: s.name,
            student: widget.student,
            contact: set.contact,
          ),
        );
      },
      builder: (context, v) {
        final (setting, text) = v;
        if (text == null) {
          return const DrillPage(
            title: 'Student ID',
            children: [
              Note(
                'This student is no longer on this device.',
                tint: Tint.muted,
              ),
            ],
          );
        }
        // The pictures are fetched once per change of the facts; the card shows at once with initials and fills in.
        final key =
            '${text.name}|${text.number}|${text.klass}|${text.born}|${text.validUntil}|${text.contact}|$queued';
        if (key != _key) {
          _key = key;
          _card = loadIdCard(
            s.db,
            schoolId: s.id,
            schoolName: s.name,
            student: widget.student,
            contact: text.contact,
            sync: s.sync,
          );
        }
        return FutureBuilder<IdCard?>(
          future: _card,
          initialData: text,
          builder: (context, snap) {
            final card = snap.data ?? text;
            final wide = isWide(context);
            return DrillPage(
              title: 'Student ID',
              subtitle: card.name,
              actions: [
                Tip(
                  icon: LucideIcons.rotateCw,
                  label: 'Turn over',
                  onPressed: () {
                    _flip.currentState?.flip();
                    _flipBack.currentState?.flip();
                  },
                ),
                Tip(
                  icon: LucideIcons.maximize2,
                  label: 'Bigger',
                  onPressed: () =>
                      openBigIdCard(context, card, setting, back: _back),
                ),
                Tip(
                  icon: LucideIcons.fileDown,
                  label: 'PDF',
                  onPressed: () =>
                      saveIdCards(context, [card], setting, name: card.name),
                ),
              ],
              children: [
                // A real card lying on the page: 85.60 x 53.98 mm is about 324 x 204 pixels. Front and back side by side when there is room.
                LayoutBuilder(
                  builder: (context, box) {
                    final both = box.maxWidth >= 2 * idCardScreenWide + 40;
                    return Padding(
                      padding: EdgeInsets.only(top: wide ? 24 : 16, bottom: 12),
                      child: both
                          ? Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                IdCardFlip(
                                  key: _flip,
                                  card: card,
                                  setting: setting,
                                  onTurn: (b) => setState(() => _back = b),
                                ).sized(idCardScreenWide),
                                const SizedBox(width: 28),
                                IdCardFlip(
                                  key: _flipBack,
                                  card: card,
                                  setting: setting,
                                  back: true,
                                ).sized(idCardScreenWide),
                              ],
                            )
                          : Center(
                              child: IdCardFlip(
                                key: _flip,
                                card: card,
                                setting: setting,
                                back: widget.back,
                                onTurn: (b) => setState(() => _back = b),
                              ),
                            ),
                    );
                  },
                ),
                LayoutBuilder(
                  builder: (context, box) =>
                      box.maxWidth >= 2 * idCardScreenWide + 40
                      ? Center(
                          child: Text(
                            'Front and back. Tap a card to turn it over.',
                            textAlign: TextAlign.center,
                            style: Ex.text(size: 13, color: Ex.muted),
                          ),
                        )
                      : Column(
                          children: [
                            Center(
                              child: Text(
                                _back
                                    ? 'Back of the card'
                                    : 'Front of the card',
                                style: Ex.text(
                                  size: 13,
                                  weight: FontWeight.w600,
                                  color: Ex.muted,
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Center(
                              child: Text(
                                'Tap the card, or drag it sideways, to turn it over.',
                                textAlign: TextAlign.center,
                                style: Ex.text(size: 13, color: Ex.muted),
                              ),
                            ),
                          ],
                        ),
                ),
                if (text.contact == null && s.access.anywhere('idcard', 'set'))
                  const Padding(
                    padding: EdgeInsets.only(top: 16),
                    child: Note(
                      'The back has no school contact yet. Add one under Administration, Settings, Student ID.',
                      tint: Tint.muted,
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }
}

/// The cards of a class as one PDF, for the students this person may see.
Future<void> printClassIdCards(
  BuildContext context,
  String stream,
  String className,
) async {
  final s = School.of(context);
  final setting = readIdSetting(s.db, s.name);
  final rows = s.db.select(
    'SELECT p.student FROM placements p JOIN students st ON st.id = p.student WHERE p.stream = ? AND p."left" IS NULL AND st.status = 0 ORDER BY st.name',
    [bytesOf(stream)],
  );
  toast('Making the cards…');
  final cards = <IdCard>[];
  for (final r in rows) {
    final id = hexOf(r['student']);
    if (!s.access.can('students', 'view', [
      (scope: Scope.student, object: id),
      (scope: Scope.stream, object: stream),
    ]))
      continue;
    final c = await loadIdCard(
      s.db,
      schoolId: s.id,
      schoolName: s.name,
      student: id,
      contact: setting.contact,
      sync: s.sync,
    );
    if (c != null) cards.add(c);
  }
  if (!context.mounted) return;
  await saveIdCards(context, cards, setting, name: className);
}
