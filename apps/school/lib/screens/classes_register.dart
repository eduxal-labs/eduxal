// Register for one stream today. Everyone starts as present; the teacher marks only late or
// absent (attendance stores exceptions), and an absent student gets a reason: sick, excused, or
// not known yet. Saving offline is allowed and says so ("Save on this phone").
// Phone: full screen, 44 px P / L / A buttons, save fixed at the bottom.
// Desktop: a table with status and reason columns, keyboard keys, save at the top right.
// Leaving with unsaved marks asks first. Action: registers.take (RegistersTake), with the
// registers and attendance rows written locally at once.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:protobuf/protobuf.dart' show GeneratedMessage;
import 'package:eduxal_school/ui/icons.dart';

import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/kit.dart';
import '../ui/person_row.dart';
import '../ui/scope.dart';
import '../ui/today_items.dart' show dayStart;
import 'classes.dart' show streamChain;
import 'classes_data.dart';
import 'office_b_common.dart' show inform;

/// Status on the register: 0 present, 1 late, 2 absent.
const _labels = ['Present', 'Late', 'Absent'];
const _reasons = ['Sick', 'Excused', 'Not known yet'];
const _segColors = [(Color(0xFFE0F5F1), Color(0xFF00695C)), (Color(0xFFFFF4E0), Color(0xFF8A5300)), (Color(0xFFFDECEA), Color(0xFFB42318))];

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key, required this.stream, this.marks = const {}});
  final String stream;

  /// Marks to start with: student hex to (1 late, 2 absent; reason 0 sick, 1 excused, 2 not known).
  final Map<String, (int, int)> marks;
  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  bool _loaded = false;
  late String _name;
  late List<Pupil> _kids;
  final Map<String, int> _status = {};
  final Map<String, int> _reason = {};

  /// Taken already today (read only), with who took it.
  ({int created, String staff, int late, int absent})? _taken;
  bool _canTake = true;
  bool _saved = false;

  /// Changing marks on a register already taken: attendance.mark / excuse / clear per student.
  bool _correcting = false;
  bool _canCorrect = false;
  bool _canReopen = false;
  final Map<String, int> _origStatus = {};
  final Map<String, int> _origReason = {};

  /// Students with an attendance row today (including left early).
  final Set<String> _hasRow = {};
  int _focus = 0;
  final _keys = <String, GlobalKey>{};
  final _focusNode = FocusNode();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    _loaded = true;
    final s = School.of(context);
    _name = streamName(s.db, widget.stream);
    _kids = pupils(s.db, s.access, widget.stream);
    _taken = registerToday(s.db, widget.stream);
    final chain = streamChain(widget.stream);
    _canTake = s.access.can('registers', 'take', chain);
    _canCorrect = ['mark', 'excuse', 'clear'].any((x) => s.access.can('attendance', x, chain));
    _canReopen = s.access.can('registers', 'reopen', chain);
    for (final e in widget.marks.entries) {
      _status[e.key] = e.value.$1;
      if (e.value.$1 == 2) _reason[e.key] = e.value.$2;
    }
    if (_taken != null) {
      for (final r in s.db.select('SELECT a.student, a.status, a.reason FROM attendance a JOIN placements p ON p.student = a.student AND p.stream = ? WHERE a.day = ?', [
        bytesOf(widget.stream),
        dayStart(),
      ])) {
        final id = hexOf(r['student']);
        final st = r['status'] as int? ?? 0;
        _hasRow.add(id);
        if (st == Att.leftEarly) continue; // was present when the register was taken
        _status[id] = st == 1 ? 1 : 2;
        if (st != 1) {
          _reason[id] = st == 3
              ? 0
              : st == 2
              ? 1
              : 2;
        }
      }
      _origStatus.addAll(_status);
      _origReason.addAll(_reason);
    }
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  bool get _readOnly => _taken != null ? !_correcting : !_canTake;
  bool get _dirty => !_readOnly && !_saved && (_correcting ? _corrections.isNotEmpty : _status.isNotEmpty);

  /// Students whose mark differs from the register as taken.
  List<String> get _corrections => [
    for (final k in _kids)
      if ((_status[k.id] ?? 0) != (_origStatus[k.id] ?? 0) || ((_status[k.id] ?? 0) == 2 && (_reason[k.id] ?? 2) != (_origReason[k.id] ?? 2))) k.id,
  ];
  int get _late => _status.values.where((v) => v == 1).length;
  int get _absent => _status.values.where((v) => v == 2).length;
  String get _summary => '${_kids.length - _late - _absent} present · $_late late · $_absent absent';

  void _set(String id, int v) {
    if (_readOnly) return;
    setState(() {
      if (v == 0) {
        _status.remove(id);
        _reason.remove(id);
      } else {
        _status[id] = v;
        if (v != 2) _reason.remove(id);
      }
    });
  }

  void _setReason(String id, int r) {
    if (_readOnly) return;
    setState(() => _reason[id] = r);
  }

  Future<void> _leave() async {
    final nav = Navigator.of(context);
    if (!_dirty) {
      nav.pop();
      return;
    }
    final ok = await confirm(
      context,
      title: 'Close without saving?',
      body: _correcting
          ? 'The changes you made will be lost. The register stays as it was taken.'
          : 'The late and absent marks you made will be lost. The register will still be waiting on Today.',
      yes: 'Discard',
      no: 'Keep',
      danger: true,
    );
    if (ok && mounted) {
      setState(() => _saved = true);
      nav.pop();
    }
  }

  void _save() {
    if (_readOnly) return;
    if (_correcting) {
      _saveCorrections();
      return;
    }
    final s = School.of(context);
    final day = dayStart();
    final now = DateTime.now().millisecondsSinceEpoch;
    int code(String id) => _status[id] == 1
        ? Att.late
        : switch (_reason[id] ?? 2) {
            0 => Att.sick,
            1 => Att.excused,
            _ => Att.absent,
          };
    String? why(String id) => _status[id] == 1
        ? null
        : switch (_reason[id] ?? 2) {
            0 => 'Sick',
            1 => 'Excused',
            _ => null,
          };
    final args = RegistersTake(
      stream: bytesOf(widget.stream),
      day: Int64(day),
      absent: [for (final id in _status.keys) RegistersTake_AbsentItem(student: bytesOf(id), status: Int64(code(id)), reason: why(id))],
    );
    s.sync.act(
      'registers',
      'take',
      args,
      what: 'Took the $_name register',
      local: (l) {
        l.put('registers', {'stream': bytesOf(widget.stream), 'day': day, 'staff': s.meBytes, 'created': now});
        for (final id in _status.keys) {
          l.put('attendance', {'student': bytesOf(id), 'day': day, 'status': code(id), 'reason': why(id), 'staff': s.meBytes, 'updated': now});
        }
      },
    );
    setState(() => _saved = true);
    done('$_name register saved.', offline: !s.sync.online);
    Navigator.of(context).pop();
  }

  /// Sends one attendance action per changed student: mark (late, absent with no reason),
  /// excuse (sick, excused) or clear (back to present).
  Future<void> _saveCorrections() async {
    final s = School.of(context);
    final ids = _corrections;
    if (ids.isEmpty) {
      setState(() => _correcting = false);
      return;
    }
    final day = dayStart();
    final now = DateTime.now().millisecondsSinceEpoch;
    String act(String id) => switch (_status[id] ?? 0) {
      0 => 'clear',
      1 => 'mark',
      _ => (_reason[id] ?? 2) == 2 ? 'mark' : 'excuse',
    };
    final chain = streamChain(widget.stream);
    final missing = {for (final id in ids) act(id)}.where((x) => !s.access.can('attendance', x, chain)).toList();
    if (missing.isNotEmpty) {
      final what = missing
          .map(
            (x) => switch (x) {
              'clear' => 'mark a student present again',
              'excuse' => 'excuse an absence',
              _ => 'mark late or absent',
            },
          )
          .join(' or ');
      return inform(context, title: 'You cannot save these changes', body: 'You are not allowed to $what in $_name. Ask the class teacher or the office.');
    }
    var n = 0;
    for (final id in ids) {
      final k = _kids.firstWhere((x) => x.id == id);
      final a = act(id);
      if (a == 'clear') {
        if (!_hasRow.contains(id)) continue;
        s.sync.act(
          'attendance',
          'clear',
          AttendanceClear(student: bytesOf(id), day: Int64(day)),
          what: 'Marked ${k.name} present',
          local: (l) => l.remove('attendance', {'student': bytesOf(id), 'day': day}),
        );
      } else {
        final code = _status[id] == 1
            ? Att.late
            : switch (_reason[id] ?? 2) {
                0 => Att.sick,
                1 => Att.excused,
                _ => Att.absent,
              };
        final why = _status[id] == 1
            ? null
            : switch (_reason[id] ?? 2) {
                0 => 'Sick',
                1 => 'Excused',
                _ => null,
              };
        final label = _status[id] == 1 ? 'late' : (why?.toLowerCase() ?? 'absent');
        final GeneratedMessage args = a == 'mark'
            ? AttendanceMark(student: bytesOf(id), day: Int64(day), status: Int64(code), reason: why)
            : AttendanceExcuse(student: bytesOf(id), day: Int64(day), status: Int64(code), reason: why);
        s.sync.act(
          'attendance',
          a,
          args,
          what: 'Marked ${k.name} $label',
          local: (l) {
            l.put('attendance', {'student': bytesOf(id), 'day': day, 'status': code, 'reason': why, 'staff': s.meBytes, 'updated': now});
          },
        );
      }
      n++;
    }
    setState(() => _saved = true);
    done(n == 0 ? 'Nothing to change.' : '${plural(n, 'mark')} changed on the $_name register.', offline: !s.sync.online);
    if (mounted) Navigator.of(context).pop();
  }

  /// registers.reopen, and every mark of the day cleared, so the register is taken again from scratch.
  Future<void> _startAgain() async {
    final s = School.of(context);
    final chain = streamChain(widget.stream);
    if (_hasRow.isNotEmpty && !s.access.can('attendance', 'clear', chain)) {
      return inform(context, title: 'You cannot take this register again', body: 'Today\'s marks would have to be cleared first, and you are not allowed to clear them in $_name.');
    }
    final ok = await confirm(
      context,
      title: 'Take the $_name register again?',
      body: _hasRow.isEmpty
          ? 'The register goes back to waiting on Today.'
          : 'The ${plural(_hasRow.length, 'mark')} made today are cleared and the register goes back to waiting on Today.',
      yes: 'Retake',
    );
    if (!ok || !mounted) return;
    final day = dayStart();
    s.sync.act(
      'registers',
      'reopen',
      RegistersReopen(stream: bytesOf(widget.stream), day: Int64(day)),
      what: 'Reopened the $_name register',
      local: (l) {
        l.remove('registers', {'stream': bytesOf(widget.stream), 'day': day});
      },
    );
    for (final id in _hasRow) {
      s.sync.act(
        'attendance',
        'clear',
        AttendanceClear(student: bytesOf(id), day: Int64(day)),
        what: 'Cleared a mark on the $_name register',
        local: (l) {
          l.remove('attendance', {'student': bytesOf(id), 'day': day});
        },
      );
    }
    setState(() {
      _taken = null;
      _correcting = false;
      _status.clear();
      _reason.clear();
      _hasRow.clear();
    });
    done('The $_name register is open again.', offline: !s.sync.online);
  }

  /// App bar buttons on a register already taken.
  List<Widget> _takenActions() => [
    if (_taken != null && !_correcting && _canCorrect)
      IconButton(tooltip: 'Correct marks', onPressed: () => setState(() => _correcting = true), icon: const Icon(Icons.edit_outlined, size: 20)),
    if (_taken != null && !_correcting && _canReopen)
      PopupMenuButton<String>(
        tooltip: 'More',
        icon: const Icon(LucideIcons.ellipsisVertical, size: 20),
        onSelected: (_) => _startAgain(),
        itemBuilder: (_) => const [PopupMenuItem(value: 'again', child: Text('Retake'))],
      ),
  ];

  String _saveLabel(BuildContext context) {
    if (_correcting) {
      final n = _corrections.length;
      return n == 0 ? 'Unchanged' : 'Save';
    }
    // One word; whether it waits for the internet shows in the toast after saving.
    return 'Save';
  }

  KeyEventResult _key(FocusNode _, KeyEvent e) {
    if (e is! KeyDownEvent && e is! KeyRepeatEvent) return KeyEventResult.ignored;
    if (_kids.isEmpty) return KeyEventResult.ignored;
    final k = e.logicalKey;
    final ctrl = HardwareKeyboard.instance.isControlPressed || HardwareKeyboard.instance.isMetaPressed;
    if (ctrl && k == LogicalKeyboardKey.keyS) {
      _save();
      return KeyEventResult.handled;
    }
    void move(int d) {
      setState(() => _focus = (_focus + d).clamp(0, _kids.length - 1));
      final c = _keys[_kids[_focus].id]?.currentContext;
      if (c != null) Scrollable.ensureVisible(c, alignment: 0.5, duration: const Duration(milliseconds: 120));
    }

    final id = _kids[_focus].id;
    if (k == LogicalKeyboardKey.arrowDown || k == LogicalKeyboardKey.keyJ) {
      move(1);
    } else if (k == LogicalKeyboardKey.arrowUp || k == LogicalKeyboardKey.keyK) {
      move(-1);
    } else if (k == LogicalKeyboardKey.keyP) {
      _set(id, 0);
      move(1);
    } else if (k == LogicalKeyboardKey.keyL) {
      _set(id, 1);
      move(1);
    } else if (k == LogicalKeyboardKey.keyA) {
      _set(id, 2);
    } else if (k == LogicalKeyboardKey.keyS && _status[id] == 2) {
      _setReason(id, 0);
    } else if (k == LogicalKeyboardKey.keyE && _status[id] == 2) {
      _setReason(id, 1);
    } else if (k == LogicalKeyboardKey.keyN && _status[id] == 2) {
      _setReason(id, 2);
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: wide ? _desktop(context) : _phone(context),
    );
  }

  Widget? _readOnlyNote() {
    if (_taken != null && _correcting) {
      return const Note('Correcting the register: change only the students whose mark was wrong.', tint: Tint.amber, icon: Icons.edit_outlined);
    }
    if (_taken != null) {
      final who = _taken!.staff.isEmpty ? '' : ' by ${_taken!.staff}';
      return Note('Taken at ${time(_taken!.created)}$who. Days with no mark mean present.', tint: Tint.teal, icon: Icons.check_circle_outline);
    }
    if (!_canTake) return const Note('You can see this register but not take it.', tint: Tint.muted);
    return null;
  }

  // ---------- phone ----------

  Widget _phone(BuildContext context) {
    final note = _readOnlyNote();
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(tooltip: 'Close without saving', onPressed: _leave, icon: const Icon(Icons.close)),
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$_name register', style: Ex.heading(size: 16)),
            Text('${longDay(DateTime.now().millisecondsSinceEpoch)} · ${plural(_kids.length, 'student')}', style: Ex.text(size: 12.5, color: kMuted)),
          ],
        ),
        actions: [..._takenActions(), const SizedBox(width: 6)],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: [
                if (note != null) ...[note, const SizedBox(height: 12)],
                if (!_readOnly && !_correcting)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text.rich(
                      TextSpan(
                        style: Ex.text(size: 14, color: kBody, height: 1.45),
                        children: [
                          const TextSpan(text: 'Everyone starts as present. Tap '),
                          TextSpan(
                            text: 'L',
                            style: Ex.text(size: 14, weight: FontWeight.w700, color: kBody),
                          ),
                          const TextSpan(text: ' for late or '),
                          TextSpan(
                            text: 'A',
                            style: Ex.text(size: 14, weight: FontWeight.w700, color: kBody),
                          ),
                          const TextSpan(text: ' for absent, only for those who need it.'),
                        ],
                      ),
                    ),
                  ),
                if (_kids.isEmpty) const Note('No students are placed in this stream yet.', tint: Tint.muted) else CardList([for (final k in _kids) _phoneRow(k)]),
              ],
            ),
          ),
          if (!_readOnly)
            Container(
              decoration: const BoxDecoration(
                color: Ex.white,
                border: Border(top: BorderSide(color: kCardBorder)),
              ),
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      _summary,
                      textAlign: TextAlign.center,
                      style: Ex.text(size: 13.5, weight: FontWeight.w600, color: kBody),
                    ),
                    const SizedBox(height: 8),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(54),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: _correcting && _corrections.isEmpty ? null : _save,
                      child: Text(
                        _saveLabel(context),
                        style: Ex.text(size: 17, weight: FontWeight.w700, color: Ex.white),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Color _rowBg(String id) => switch (_status[id]) {
    2 => const Color(0xFFFFF8F7),
    1 => const Color(0xFFFFFBF2),
    _ => Ex.white,
  };

  Widget _phoneRow(Pupil k) {
    final m = _status[k.id] ?? 0;
    return Container(
      color: _rowBg(k.id),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              PersonPhoto(kind: PersonKind.student, id: k.id, name: k.name, size: 34),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      k.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Ex.text(size: 15, weight: FontWeight.w600),
                    ),
                    const SizedBox(height: 1),
                    Row(
                      children: [
                        Text('Adm ${k.number}', style: Ex.text(size: 12.5, color: kMuted)),
                        if (k.mine) ...[const SizedBox(width: 8), const Pill('Your child', tint: Tint.teal)],
                      ],
                    ),
                  ],
                ),
              ),
              for (var v = 0; v < 3; v++) ...[
                if (v > 0) const SizedBox(width: 6),
                _Seg(label: _labels[v][0], tooltip: _labels[v], on: m == v, colors: _segColors[v], width: 44, height: 44, size: 15, onTap: _readOnly ? null : () => _set(k.id, v)),
              ],
            ],
          ),
          if (m == 2) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [for (var r = 0; r < 3; r++) _Chip(label: _reasons[r], on: (_reason[k.id] ?? 2) == r, onTap: _readOnly ? null : () => _setReason(k.id, r))],
            ),
          ],
        ],
      ),
    );
  }

  // ---------- desktop ----------

  Widget _desktop(BuildContext context) {
    final note = _readOnlyNote();
    final head = Ex.text(size: 12, weight: FontWeight.w700, color: kMuted).copyWith(letterSpacing: 0.72);
    return Scaffold(
      body: Focus(
        focusNode: _focusNode,
        autofocus: true,
        onKeyEvent: _key,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(36, 24, 36, 48),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1000),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Classes / $_name',
                              style: Ex.text(size: 13, weight: FontWeight.w500, color: kMuted),
                            ),
                            const SizedBox(height: 2),
                            Text('Register · ${longDay(DateTime.now().millisecondsSinceEpoch)}', style: Ex.heading(size: 24, weight: FontWeight.w800)),
                          ],
                        ),
                      ),
                      if (!_readOnly) ...[
                        Text(
                          _summary,
                          style: Ex.text(size: 14, weight: FontWeight.w600, color: kBody),
                        ),
                        const SizedBox(width: 16),
                        IconButton.outlined(tooltip: 'Close without saving', onPressed: _leave, icon: const Icon(Icons.close, size: 20)),
                        const SizedBox(width: 8),
                        FilledButton(onPressed: _correcting && _corrections.isEmpty ? null : _save, child: Text(_saveLabel(context))),
                      ] else ...[
                        ..._takenActions(),
                        const SizedBox(width: 8),
                        IconButton.outlined(tooltip: 'Back', onPressed: _leave, icon: const Icon(Icons.arrow_back, size: 20)),
                      ],
                    ],
                  ),
                  const SizedBox(height: 14),
                  if (note != null) ...[note, const SizedBox(height: 12)],
                  if (!_readOnly && !_correcting)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        'Everyone starts as present. Change only those who are late or absent. Arrow keys move between students; P, L and A set the status; S, E and N set the reason.',
                        style: Ex.text(size: 14, color: kBody, height: 1.45),
                      ),
                    ),
                  Container(
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: Ex.white,
                      border: Border.all(color: kCardBorder),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          color: const Color(0xFFF6F5EF),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                          child: Row(
                            children: [
                              SizedBox(width: 36, child: Text('NO', style: head)),
                              Expanded(flex: 5, child: Text('STUDENT', style: head)),
                              SizedBox(width: 110, child: Text('ADMISSION', style: head)),
                              SizedBox(width: 260, child: Text('STATUS', style: head)),
                              SizedBox(width: 300, child: Text('REASON', style: head)),
                            ],
                          ),
                        ),
                        for (var i = 0; i < _kids.length; i++) _deskRow(i, _kids[i]),
                        if (_kids.isEmpty)
                          Padding(
                            padding: const EdgeInsets.all(16),
                            child: Text('No students are placed in this stream yet.', style: Ex.text(size: 14, color: kMuted)),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _deskRow(int i, Pupil k) {
    final m = _status[k.id] ?? 0;
    final focused = i == _focus && !_readOnly;
    return GestureDetector(
      key: _keys.putIfAbsent(k.id, GlobalKey.new),
      behavior: HitTestBehavior.opaque,
      onTap: () {
        setState(() => _focus = i);
        _focusNode.requestFocus();
      },
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
        decoration: BoxDecoration(
          color: focused && m == 0 ? const Color(0xFFF4F5FA) : _rowBg(k.id),
          border: Border(
            top: const BorderSide(color: kLine),
            left: BorderSide(color: focused ? Ex.ink : Colors.transparent, width: 3),
          ),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 33,
              child: Text('${i + 1}', style: Ex.text(size: 13, color: kMuted)),
            ),
            Expanded(
              flex: 5,
              child: Wrap(
                spacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  PersonPhoto(kind: PersonKind.student, id: k.id, name: k.name, size: 30),
                  Text(k.name, style: Ex.text(size: 14.5, weight: FontWeight.w600)),
                  if (k.mine) const Pill('Your child', tint: Tint.teal),
                ],
              ),
            ),
            SizedBox(
              width: 110,
              child: Text('Adm ${k.number}', style: Ex.text(size: 13.5, color: kMuted)),
            ),
            SizedBox(
              width: 260,
              child: Row(
                children: [
                  for (var v = 0; v < 3; v++) ...[
                    if (v > 0) const SizedBox(width: 6),
                    _Seg(
                      label: _labels[v],
                      tooltip: '${_labels[v]} (${_labels[v][0]})',
                      on: m == v,
                      colors: _segColors[v],
                      height: 32,
                      size: 13,
                      onTap: _readOnly ? null : () => _set(k.id, v),
                    ),
                  ],
                ],
              ),
            ),
            SizedBox(
              width: 300,
              child: m == 2
                  ? Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [for (var r = 0; r < 3; r++) _Chip(label: _reasons[r], on: (_reason[k.id] ?? 2) == r, onTap: _readOnly ? null : () => _setReason(k.id, r))],
                    )
                  : const SizedBox(height: 32),
            ),
          ],
        ),
      ),
    );
  }
}

/// One of the P / L / A buttons.
class _Seg extends StatelessWidget {
  const _Seg({required this.label, required this.tooltip, required this.on, required this.colors, this.width, required this.height, required this.size, this.onTap});
  final String label;
  final String tooltip;
  final bool on;
  final (Color, Color) colors;
  final double? width;
  final double height;
  final double size;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: Semantics(
      button: true,
      selected: on,
      label: tooltip,
      child: Material(
        color: on ? colors.$1 : Ex.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: on ? colors.$2 : const Color(0xFFDAD7CD)),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Container(
            width: width,
            height: height,
            padding: width == null ? const EdgeInsets.symmetric(horizontal: 14) : null,
            child: Center(
              widthFactor: width == null ? 1 : null,
              child: Text(
                label,
                style: Ex.text(size: size, weight: FontWeight.w700, color: on ? colors.$2 : const Color(0xFF8A8FA6)),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// A reason chip (sick, excused, not known yet).
class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.on, this.onTap});
  final String label;
  final bool on;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: on ? Ex.ink : Ex.white,
    shape: StadiumBorder(side: BorderSide(color: on ? Ex.ink : const Color(0xFFD5D2C8))),
    child: InkWell(
      customBorder: const StadiumBorder(),
      onTap: onTap,
      child: Container(
        height: 32,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Center(
          widthFactor: 1,
          child: Text(
            label,
            style: Ex.text(size: 13, weight: FontWeight.w600, color: on ? Ex.white : kBody),
          ),
        ),
      ),
    ),
  );
}
