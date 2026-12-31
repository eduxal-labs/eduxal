// The live classroom. Phone: the picture on top, chat or people under it, the controls at the bottom;
// on its side the picture fills the screen. Desktop: the picture on the left, chat and people on the
// right. The teacher begins and ends the lesson, lets students speak and can take someone out.

import 'dart:async';
import 'dart:io' show Platform;

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:eduxal_school/ui/icons.dart';
import 'package:flutter/services.dart' show DeviceOrientation, SystemChrome;
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:wakelock_plus/wakelock_plus.dart';

import '../session.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'live.dart';
import '../screens/children_pay.dart' show openPay;
import 'online_data.dart';
import 'pay.dart' show billOf;

final _phone = Platform.isAndroid || Platform.isIOS;

/// Opens the lesson's classroom; `student` for a parent letting their child in.
void openClassroom(BuildContext context, Lesson l, {String? student}) {
  final s = School.of(context);
  final room = Classroom(
    url: Classroom.address(s.id, l.id, student == s.access.self ? null : student),
    token: () async {
      final t = session.tokens.value;
      if (t != null && t.expires > 0 && t.expires < DateTime.now().millisecondsSinceEpoch + 60000) await session.school(s.id).onTokenExpired?.call();
      return session.tokens.value?.access ?? '';
    },
  );
  Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(
      builder: (page) => ClassroomPage(
        room: room,
        title: l.subject.name,
        topic: l.topic,
        starts: l.starts,
        onPay: student == null
            ? null
            : () {
                Navigator.of(page).pop();
                if (context.mounted) openPay(context, invoice: billOf(s.db, student, l.subject.id)?.id);
              },
      ),
    ),
  );
}

class ClassroomPage extends StatefulWidget {
  const ClassroomPage({super.key, required this.room, required this.title, this.topic = '', this.starts = 0, this.onPay, this.join = true});
  final Classroom room;
  final String title;
  final String topic;
  final int starts;

  /// Opens the bill that keeps a student out.
  final VoidCallback? onPay;
  @visibleForTesting
  final bool join;
  @override
  State<ClassroomPage> createState() => _ClassroomPageState();
}

enum _Side { chat, people }

class _ClassroomPageState extends State<ClassroomPage> {
  _Side _side = _Side.chat;
  int _read = 0;
  bool _busy = false;

  /// The picture fills the screen (phones turn on their side for it).
  bool _full = false;

  /// On a full screen the controls leave after a moment; a tap brings them back.
  bool _shown = true;
  Timer? _hide;
  void _show() {
    _hide?.cancel();
    _hide = Timer(const Duration(seconds: 4), () => mounted ? setState(() => _shown = false) : null);
    if (!_shown) setState(() => _shown = true);
  }

  Classroom get r => widget.room;

  @override
  void initState() {
    super.initState();
    if (widget.join) {
      unawaited(r.join());
      unawaited(WakelockPlus.enable().catchError((_) {}));
      if (_phone) unawaited(Helper.setSpeakerphoneOn(true).catchError((_) {}));
    }
  }

  @override
  void dispose() {
    _hide?.cancel();
    if (_full && _phone) unawaited(SystemChrome.setPreferredOrientations(const []));
    if (widget.join) unawaited(WakelockPlus.disable().catchError((_) {}));
    r.dispose();
    super.dispose();
  }

  Future<void> _do(Future<void> Function() run) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await run();
    } on Refusal catch (e) {
      toast(switch (e.why) {
        'video_failed' => 'The live service did not answer. Try again.',
        'cannot_begin' => 'This lesson cannot begin now.',
        'not_here' => 'They have left.',
        'lost' => 'The connection dropped. Try again in a moment.',
        _ => 'That did not work. Try again.',
      }, bad: true);
    } catch (_) {
      toast('This device did not allow it. Check its settings for Eduxal.', bad: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _toggle(String name) => _do(() async {
    if (r.sending(name)) return r.stop(name);
    if (name != 'screen') return r.start(name);
    final source = await _pickScreen(context);
    if (source != null) await r.start(name, source: source);
  });

  void _fill() {
    setState(() => _full = !_full);
    if (_phone) unawaited(SystemChrome.setPreferredOrientations(_full ? const [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight] : const []));
  }

  Future<void> _leave() async {
    if (r.state != RoomState.out && r.teaching && r.live) {
      final what = await pickOne<bool>(
        context,
        title: 'Leave the lesson?',
        options: const [(true, 'End it for everyone', null), (false, 'Leave for now', 'Students stay, and you can come back')],
      );
      if (what == null) return;
      if (what) {
        await _do(() async => r.ask({'do': 'end'}));
        return;
      }
    }
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (did, _) {
      if (!did) _leave();
    },
    child: ListenableBuilder(
      listenable: r,
      builder: (context, _) {
        if (_side == _Side.chat) _read = r.lines.length;
        if (r.state == RoomState.out) return _Out(why: r.why ?? 'ended', teaching: r.teaching, starts: widget.starts, onPay: widget.onPay);
        final size = MediaQuery.sizeOf(context), wide = isWide(context), onSide = _full || (!wide && size.width > size.height);
        final stage = _Stage(room: r, full: _full, onFull: _fill);
        if (onSide) {
          if (_shown && !(_hide?.isActive ?? false)) _show();
          return Scaffold(
            backgroundColor: Colors.black,
            body: Stack(
              children: [
                Positioned.fill(
                  child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: () => _shown ? setState(() => _shown = false) : _show(), child: stage),
                ),
                Positioned(
                  left: 60,
                  right: 60,
                  bottom: 8,
                  child: IgnorePointer(
                    ignoring: !_shown,
                    child: AnimatedOpacity(
                      opacity: _shown ? 1 : 0,
                      duration: const Duration(milliseconds: 200),
                      child: SafeArea(child: _controls()),
                    ),
                  ),
                ),
              ],
            ),
          );
        }
        final side = _panel(context);
        return Scaffold(
          appBar: AppBar(
            leadingWidth: 68,
            leading: Padding(
              padding: const EdgeInsets.only(left: 14),
              child: Center(child: BackSquare(onPressed: _leave)),
            ),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.title, style: Ex.heading(size: 17)),
                if (widget.topic.isNotEmpty)
                  Text(
                    widget.topic,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Ex.text(size: 12.5, color: kMuted),
                  ),
              ],
            ),
            actions: [
              if (r.live) Pill(r.record ? 'Recording' : 'Live', tint: Tint.red),
              if (r.teaching && r.state == RoomState.inside)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: r.live
                      ? OutlinedButton(onPressed: _busy ? null : _leave, child: const Text('End'))
                      : FilledButton(onPressed: _busy ? null : () => _do(() async => r.ask({'do': 'begin'})), child: const Text('Begin')),
                )
              else
                const SizedBox(width: 14),
            ],
          ),
          body: SafeArea(
            child: wide
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: Column(
                            children: [
                              Expanded(
                                child: ClipRRect(borderRadius: BorderRadius.circular(20), child: stage),
                              ),
                              const SizedBox(height: 12),
                              _controls(),
                            ],
                          ),
                        ),
                        const SizedBox(width: 20),
                        SizedBox(width: 340, child: side),
                      ],
                    ),
                  )
                : Column(
                    children: [
                      // the picture gives way to the keyboard, so the chat stays in view
                      if (MediaQuery.viewInsetsOf(context).bottom == 0) AspectRatio(aspectRatio: 16 / 9, child: stage),
                      Expanded(
                        child: Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 0), child: side),
                      ),
                      if (MediaQuery.viewInsetsOf(context).bottom == 0) Padding(padding: const EdgeInsets.symmetric(vertical: 10), child: _controls()),
                    ],
                  ),
          ),
        );
      },
    ),
  );

  Widget _panel(BuildContext context) {
    final fresh = r.lines.length - _read, hands = r.people.values.where((p) => p.hand).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Segments<_Side>(
          items: [
            (_Side.chat, fresh > 0 ? 'Chat ($fresh)' : 'Chat'),
            (_Side.people, hands > 0 && r.teaching ? 'People · ${plural(hands, 'hand')} up' : 'People (${r.people.length})'),
          ],
          value: _side,
          onChanged: (v) => setState(() => _side = v),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: _side == _Side.chat ? _Chat(room: r, run: _do) : _People(room: r, run: _do),
        ),
      ],
    );
  }

  Widget _controls() {
    final inside = r.state == RoomState.inside && !_busy;
    Widget button(IconData icon, String tip, bool on, VoidCallback tap, {bool warn = false}) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 7),
      child: IconButton(
        tooltip: tip,
        onPressed: inside ? tap : null,
        style: IconButton.styleFrom(
          fixedSize: const Size(52, 52),
          backgroundColor: on ? (warn ? const Color(0xFFE0A100) : Ex.ink) : Ex.white,
          foregroundColor: on ? Colors.white : Ex.ink,
          disabledBackgroundColor: Ex.white.withValues(alpha: .7),
          side: const BorderSide(color: kCardBorder),
        ),
        icon: Icon(icon, size: 22),
      ),
    );
    final mic = r.sending('mic'), camera = r.sending('camera'), screen = r.sending('screen'), hand = r.me?.hand ?? false;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (r.maySpeak) button(mic ? LucideIcons.mic : LucideIcons.micOff, mic ? 'Turn the microphone off' : 'Turn the microphone on', mic, () => _toggle('mic')),
        if (r.teaching) ...[
          button(camera ? LucideIcons.video : LucideIcons.videoOff, camera ? 'Turn the camera off' : 'Turn the camera on', camera, () => _toggle('camera')),
          if (camera && _phone) button(LucideIcons.switchCamera, 'Turn the camera around', false, () => _do(r.flipCamera)),
          if (!_phone) button(LucideIcons.screenShare, screen ? 'Stop sharing the screen' : 'Share the screen', screen, () => _toggle('screen')),
        ],
        if (r.role == 'student' && !r.maySpeak)
          button(LucideIcons.hand, hand ? 'Put your hand down' : 'Raise your hand', hand, () => _do(() async => r.ask({'do': 'hand', 'up': !hand})), warn: true),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 7),
          child: IconButton(
            tooltip: 'Leave',
            onPressed: _leave,
            style: IconButton.styleFrom(fixedSize: const Size(52, 52), backgroundColor: Ex.red, foregroundColor: Colors.white),
            icon: const Icon(LucideIcons.logOut, size: 21),
          ),
        ),
      ],
    );
  }
}

/// The screen or window to share; null when the person changes their mind.
Future<String?> _pickScreen(BuildContext context) async {
  final all = await desktopCapturer.getSources(types: [SourceType.Screen, SourceType.Window]);
  if (all.isEmpty) throw StateError('nothing to share');
  final screens = all.where((s) => s.type == SourceType.Screen).toList();
  if (all.length == 1) return all.first.id;
  if (!context.mounted) return null;
  return pickOne<String>(
    context,
    title: 'What to share?',
    options: [
      for (final (i, s) in screens.indexed) (s.id, screens.length == 1 ? 'The whole screen' : 'Screen ${i + 1}', null),
      for (final s in all.where((s) => s.type == SourceType.Window && s.name.isNotEmpty)) (s.id, s.name, null),
    ],
  );
}

// ---------- the picture ----------

class _Stage extends StatelessWidget {
  const _Stage({required this.room, required this.full, required this.onFull});
  final Classroom room;
  final bool full;
  final VoidCallback onFull;
  @override
  Widget build(BuildContext context) {
    final screen = room.picture('screen'), camera = room.picture('camera'), main = screen ?? camera;
    final teacher = room.teacher;
    final speaking = [
      for (final p in room.people.values)
        if (p.student && p.sends.contains('mic')) firstWord(p.name),
    ];
    return ColoredBox(
      color: const Color(0xFF10131F),
      child: Stack(
        children: [
          if (main != null)
            Positioned.fill(
              child: RTCVideoView(
                main.renderer,
                key: ObjectKey(main.renderer),
                mirror: main.name == 'camera' && main.person == room.you,
                objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitContain,
              ),
            )
          else
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (teacher != null) ...[Face(teacher.name, size: 64), const SizedBox(height: 12)],
                  Text(
                    _words(teacher),
                    textAlign: TextAlign.center,
                    style: Ex.text(size: 15, color: Colors.white),
                  ),
                ],
              ),
            ),
          if (screen != null && camera != null)
            Positioned(
              right: 10,
              top: 10,
              width: 120,
              height: 68,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: RTCVideoView(
                  camera.renderer,
                  key: ObjectKey(camera.renderer),
                  mirror: camera.person == room.you,
                  objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
                ),
              ),
            ),
          if (main != null)
            Positioned(
              right: 6,
              bottom: 6,
              child: IconButton(
                tooltip: full ? 'Make the picture smaller' : 'Fill the screen',
                onPressed: onFull,
                style: IconButton.styleFrom(backgroundColor: Colors.black.withValues(alpha: .55), foregroundColor: Colors.white),
                icon: Icon(full ? LucideIcons.minimize : LucideIcons.maximize, size: 18),
              ),
            ),
          if (speaking.isNotEmpty) Positioned(left: 10, bottom: 10, child: _Tag(LucideIcons.mic, speaking.join(', '))),
          if (room.state == RoomState.lost) const Positioned(left: 10, top: 10, child: _Tag(LucideIcons.wifiOff, 'Connecting again…')),
        ],
      ),
    );
  }

  String _words(Person? teacher) => switch (room.state) {
    RoomState.joining => 'Coming in…',
    RoomState.lost => 'Connecting again…',
    _ =>
      room.teaching
          ? (room.live ? 'Your camera is off' : 'Turn on your camera, then begin')
          : teacher == null
          ? 'Waiting for the teacher'
          : room.live
          ? (teacher.sends.contains('mic') ? teacher.name : '${teacher.name} is here')
          : 'The lesson begins soon',
  };
}

String firstWord(String name) => name.split(' ').first;

class _Tag extends StatelessWidget {
  const _Tag(this.icon, this.text);
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(color: Colors.black.withValues(alpha: .55), borderRadius: BorderRadius.circular(Rad.badge)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: Colors.white),
        const SizedBox(width: 6),
        Text(text, style: Ex.text(size: 12.5, color: Colors.white)),
      ],
    ),
  );
}

// ---------- chat and people ----------

typedef _Run = Future<void> Function(Future<void> Function() run);

class _Chat extends StatefulWidget {
  const _Chat({required this.room, required this.run});
  final Classroom room;
  final _Run run;
  @override
  State<_Chat> createState() => _ChatState();
}

class _ChatState extends State<_Chat> {
  final _text = TextEditingController(), _focus = FocusNode();
  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _send() {
    final t = _text.text.trim();
    if (t.isEmpty) return;
    widget.run(() async {
      await widget.room.ask({'do': 'say', 'text': t});
      _text.clear();
    });
    _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.room, open = r.chat || r.teaching;
    return Column(
      children: [
        Expanded(
          child: r.lines.isEmpty
              ? Center(
                  child: Text(open ? 'No messages yet' : 'The teacher turned the chat off', style: Ex.text(size: 14, color: kMuted)),
                )
              : ListView.builder(
                  reverse: true,
                  itemCount: r.lines.length,
                  itemBuilder: (context, i) {
                    final l = r.lines[r.lines.length - 1 - i], mine = l.id == r.you;
                    return Align(
                      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
                        constraints: const BoxConstraints(maxWidth: 270),
                        decoration: BoxDecoration(
                          color: mine ? Tint.teal.bg : Ex.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: mine ? Tint.teal.bg : kCardBorder),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (!mine)
                              Text(
                                l.name,
                                style: Ex.text(size: 12, weight: FontWeight.w600, color: kMuted),
                              ),
                            Text(l.text, style: Ex.text(size: 14.5)),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            if (r.teaching)
              IconButton(
                tooltip: r.chat ? 'Turn the chat off for students' : 'Turn the chat on for students',
                onPressed: () => widget.run(() async => r.ask({'do': 'chat', 'on': !r.chat})),
                icon: Icon(r.chat ? LucideIcons.messageCircle : LucideIcons.messageCircleOff, size: 20, color: r.chat ? Ex.ink : Ex.redInk),
              ),
            Expanded(
              child: ExTextField(
                controller: _text,
                focusNode: _focus,
                enabled: open,
                maxLength: 500,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _send(),
                decoration: const InputDecoration(hintText: 'Write a message', counterText: '', isDense: true),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              tooltip: 'Send',
              onPressed: open && r.state == RoomState.inside ? _send : null,
              style: IconButton.styleFrom(backgroundColor: Ex.ink, foregroundColor: Colors.white),
              icon: const Icon(LucideIcons.sendHorizontal, size: 19),
            ),
          ],
        ),
        const SizedBox(height: 4),
      ],
    );
  }
}

class _People extends StatelessWidget {
  const _People({required this.room, required this.run});
  final Classroom room;
  final _Run run;
  @override
  Widget build(BuildContext context) {
    int rank(Person p) => p.teacher
        ? 0
        : p.hand
        ? 1
        : p.speak
        ? 2
        : p.student
        ? 3
        : 4;
    final all = [...room.people.values]..sort((a, b) => rank(a) != rank(b) ? rank(a) - rank(b) : a.name.compareTo(b.name));
    return ListView(
      padding: const EdgeInsets.only(bottom: 12),
      children: [
        CardList([
          for (final p in all)
            Item(
              icon: Icons.person_outline,
              leading: Face(p.name, size: 34),
              title: p.id == room.you ? '${p.name} (you)' : p.name,
              tag: p.teacher
                  ? 'Teacher'
                  : p.hand
                  ? 'Hand up'
                  : p.speak
                  ? (p.sends.contains('mic') ? 'Speaking' : 'May speak')
                  : null,
              tagTint: p.hand ? Tint.amber : Tint.teal,
              trailing: !room.teaching || !p.student
                  ? null
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: p.speak ? 'Stop ${firstWord(p.name)} speaking' : 'Let ${firstWord(p.name)} speak',
                          onPressed: () => run(() async => room.ask({'do': 'speak', 'person': p.id, 'on': !p.speak})),
                          icon: Icon(p.speak ? LucideIcons.micOff : LucideIcons.mic, size: 19),
                        ),
                        IconButton(
                          tooltip: 'Take ${firstWord(p.name)} out',
                          onPressed: () async {
                            if (await confirm(context, title: 'Take ${p.name} out?', body: 'They leave this lesson.', yes: 'Remove', danger: true))
                              await run(() async => room.ask({'do': 'remove', 'person': p.id}));
                          },
                          icon: const Icon(LucideIcons.userX, size: 19, color: Ex.redInk),
                        ),
                      ],
                    ),
            ),
        ]),
      ],
    );
  }
}

// ---------- after, or never in ----------

class _Out extends StatelessWidget {
  const _Out({required this.why, required this.teaching, required this.starts, this.onPay});
  final String why;
  final bool teaching;
  final int starts;
  final VoidCallback? onPay;
  @override
  Widget build(BuildContext context) {
    final (icon, title, body) = switch (why) {
      'ended' => (LucideIcons.circleCheckBig, 'The lesson has ended', ''),
      'removed' => (LucideIcons.userX, 'The teacher took you out of this lesson', ''),
      'elsewhere' => (LucideIcons.monitorSmartphone, 'The lesson is open on another device', 'Only one at a time can be in the room.'),
      'too_early' => (LucideIcons.clock, 'It is too early', 'The door opens 15 minutes before ${whenWords(starts)}.'),
      'no_teacher' => (LucideIcons.userSearch, 'Still finding a teacher for this lesson', ''),
      'lesson_over' => (LucideIcons.circleCheckBig, 'This lesson is over', ''),
      'unpaid' => (Icons.account_balance_wallet_outlined, 'This month is not paid yet', 'The lessons open as soon as it is.'),
      'room_full' => (LucideIcons.users, 'The room is full', ''),
      _ => (LucideIcons.circleAlert, 'You cannot open this lesson', ''),
    };
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 40, color: Tint.teal.fg),
                const SizedBox(height: 16),
                Text(title, textAlign: TextAlign.center, style: Ex.heading(size: 21)),
                if (body.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    body,
                    textAlign: TextAlign.center,
                    style: Ex.text(size: 14.5, color: kMuted),
                  ),
                ],
                const SizedBox(height: 22),
                if (why == 'unpaid' && onPay != null) ...[
                  FilledButton(onPressed: onPay, child: const Text('Pay')),
                  const SizedBox(height: 8),
                  TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Close')),
                ] else
                  FilledButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Close')),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
