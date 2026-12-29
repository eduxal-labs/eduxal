// Comments to System about a lesson or a question (services school/docs/protocol.md, "comments"). A teacher (anyone who may send
// comments) taps Comment on a lesson or a question, picks a reason, says which part it is about and writes up to 1,000
// characters. Send queues `comments.send` like any other action, so it works offline. The sender sees the state of each comment
// (Sent, Seen, Accepted, Fixed, Declined) with the reply; a colleague sees that one exists, so it is not sent twice.
// Students and guardians have no comment rows and no right, so none of this shows for them.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:flutter/services.dart' show LengthLimitingTextInputFormatter;
import 'package:material_ui/material_ui.dart' hide Icons;

import '../data/ids.dart';
import 'reasons.dart';
import '../proto/actions.pb.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';

const commentReasons = ['Wrong answer', 'Unclear', 'Typing mistake', 'Wrong level', 'Rubric', 'Other'];
const commentStates = ['Sent', 'Seen', 'Accepted', 'Fixed', 'Declined'];
const commentMax = 1000;
const commentsPerDay = 20;

/// A comment as one row of the device's table.
class CommentRow {
  CommentRow(this.id, this.kind, this.item, this.version, this.part, this.reason, this.body, this.sender, this.state, this.reply, this.created);
  final String id;
  final int kind;
  final String item;
  final String version;
  final String? part;
  final int reason;
  final String body;
  final String sender;
  final int state;
  final String? reply;
  final int created;

  String get stateWords => commentStates[state.clamp(0, 4)];
  String get reasonWords => commentReasons[reason.clamp(0, 5)];

  factory CommentRow.of(Map<String, Object?> r) => CommentRow(
    hexOf(r['id']),
    (r['kind'] as int?) ?? 0,
    hexOf(r['item']),
    hexOf(r['version']),
    r['part'] as String?,
    (r['reason'] as int?) ?? 0,
    (r['body'] as String?) ?? '',
    hexOf(r['sender']),
    (r['state'] as int?) ?? 0,
    r['reply'] as String?,
    (r['created'] as int?) ?? 0,
  );
}

/// Whoever may send comments (teachers, heads and owners). A student or guardian holds nothing here, so nothing shows.
bool mayComment(SchoolCtx s) => s.access.anywhere('comments', 'send');

List<CommentRow> commentsOn(SchoolCtx s, String item) => [for (final r in s.db.select('SELECT * FROM comments WHERE item = ? ORDER BY created DESC', [bytesOf(item)])) CommentRow.of(r)];

/// The tint of a state: amber while it waits, teal once it is dealt with, muted when declined.
Tint stateTint(int state) => switch (state) {
  2 || 3 => Tint.teal,
  4 => Tint.muted,
  _ => Tint.amber,
};

/// Why this comment cannot be sent, in plain words, or null. Checks what the device can know; the school checks the rest.
String? commentProblem(SchoolCtx s, {required String item, required String? part, required String body, int? reason}) {
  if (reason == null) return 'Pick what the comment is about.';
  if (body.trim().isEmpty) return 'Write your comment.';
  if (body.length > commentMax) return commentReasonsWords['body_too_long'];
  final mine = commentsOn(s, item).where((c) => c.sender == s.me).toList();
  if (mine.any((c) => c.state <= 1 && c.part == part)) return 'You already sent a comment about this${part == null ? '' : ' part'}. It is ${mine.firstWhere((c) => c.state <= 1 && c.part == part).stateWords.toLowerCase()} and waiting for System.';
  final dayAgo = DateTime.now().millisecondsSinceEpoch - 86400000;
  final today = s.db.count('SELECT count(*) FROM comments WHERE sender = ? AND created > ?', [s.meBytes, dayAgo]);
  if (today >= commentsPerDay) return commentReasonsWords['enough_today'];
  return null;
}

/// Queues the comment (sent at once when online).
void sendComment(SchoolCtx s, {required int kind, required String lesson, required String item, required String version, String? part, required int reason, required String body}) {
  final id = newId(), now = DateTime.now().millisecondsSinceEpoch;
  s.sync.act(
    'comments',
    'send',
    CommentsSend(id: id, kind: Int64(kind), lesson: bytesOf(lesson), item: bytesOf(item), version: bytesOf(version), part: part, reason: Int64(reason), body: body.trim()),
    what: 'Sent a comment about a ${kind == 0 ? 'lesson' : 'question'}',
    local: (l) => l.put('comments', {
      'id': id,
      'kind': kind,
      'lesson': bytesOf(lesson),
      'item': bytesOf(item),
      'version': bytesOf(version),
      'part': part,
      'reason': reason,
      'body': body.trim(),
      'sender': s.meBytes,
      'state': 0,
      'reply': null,
      'test': s.access.test ? 1 : 0,
      'delivered': 0,
      'created': now,
      'updated': now,
    }),
  );
}

/// The one-word button.
class CommentButton extends StatelessWidget {
  const CommentButton({super.key, required this.kind, required this.lesson, required this.item, required this.version, this.parts = const []});
  final int kind;
  final String lesson;
  final String item;
  final String version;

  /// The labels of the question's parts, to choose which one the comment is about (none for a lesson or a question without parts).
  final List<String> parts;

  @override
  Widget build(BuildContext context) {
    if (!mayComment(School.of(context))) return const SizedBox.shrink();
    return TextButton.icon(
      key: Key('comment:$item'),
      style: TextButton.styleFrom(visualDensity: VisualDensity.compact, foregroundColor: kBody, padding: const EdgeInsets.symmetric(horizontal: 10)),
      onPressed: () => openComment(context, kind: kind, lesson: lesson, item: item, version: version, parts: parts),
      icon: const Icon(LucideIcons.messageSquare, size: 16),
      label: const Text('Comment'),
    );
  }
}

Future<void> openComment(BuildContext context, {required int kind, required String lesson, required String item, required String version, List<String> parts = const []}) {
  final s = School.of(context);
  return openSheet<void>(
    context,
    title: 'Comment',
    builder: (c) => CommentForm(
      parts: parts,
      kind: kind,
      problem: (reason, part, body) => commentProblem(s, item: item, part: part, body: body, reason: reason),
      onSend: (reason, part, body) {
        sendComment(s, kind: kind, lesson: lesson, item: item, version: version, part: part, reason: reason, body: body);
        Navigator.of(c).pop();
        done('Comment sent.', offline: !s.sync.online);
      },
    ),
  );
}

/// The sheet's form: reason, the part, the words with a counter, and Send.
class CommentForm extends StatefulWidget {
  const CommentForm({super.key, required this.parts, required this.kind, required this.problem, required this.onSend});
  final List<String> parts;
  final int kind;
  final String? Function(int? reason, String? part, String body) problem;
  final void Function(int reason, String? part, String body) onSend;
  @override
  State<CommentForm> createState() => _CommentFormState();
}

class _CommentFormState extends State<CommentForm> {
  int? _reason;
  String? _part;
  final _text = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _send() {
    final p = widget.problem(_reason, _part, _text.text);
    if (p != null) return setState(() => _error = p);
    widget.onSend(_reason!, _part, _text.text);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text('This goes to the people who look after the lessons and questions. They answer here.', style: Ex.text(size: 13.5, color: kMuted, height: 1.4)),
      const SizedBox(height: 14),
      Text('What is it about?', style: Ex.text(size: 13.5, weight: FontWeight.w600, color: kBody)),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final (i, r) in commentReasons.indexed)
            ChoiceChip(
              key: Key('reason:$i'),
              label: Text(r),
              selected: _reason == i,
              selectedColor: Ex.ink,
              labelStyle: Ex.text(size: 13.5, weight: FontWeight.w600, color: _reason == i ? Ex.white : kBody),
              showCheckmark: false,
              onSelected: (_) => setState(() => (_reason = i, _error = null)),
            ),
        ],
      ),
      if (widget.parts.isNotEmpty) ...[
        const SizedBox(height: 16),
        Text('Which part?', style: Ex.text(size: 13.5, weight: FontWeight.w600, color: kBody)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final p in [null, ...widget.parts])
              ChoiceChip(
                key: Key('part:${p ?? 'whole'}'),
                label: Text(p == null ? 'Whole question' : 'Part $p'),
                selected: _part == p,
                selectedColor: Ex.ink,
                labelStyle: Ex.text(size: 13.5, weight: FontWeight.w600, color: _part == p ? Ex.white : kBody),
                showCheckmark: false,
                onSelected: (_) => setState(() => (_part = p, _error = null)),
              ),
          ],
        ),
      ],
      const SizedBox(height: 16),
      TextField(
        key: const Key('commentText'),
        controller: _text,
        minLines: 4,
        maxLines: 8,
        inputFormatters: [LengthLimitingTextInputFormatter(commentMax)],
        maxLength: commentMax,
        onChanged: (_) => setState(() => _error = null),
        decoration: InputDecoration(
          hintText: widget.kind == 0 ? 'What should change in this lesson?' : 'What should change in this question?',
          filled: true,
          fillColor: Ex.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFFD5D2C8))),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFFD5D2C8))),
        ),
      ),
      if (_error != null)
        Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 4),
          child: Text(_error!, key: const Key('commentError'), style: Ex.text(size: 13.5, color: Ex.redInk)),
        ),
      const SizedBox(height: 8),
      FilledButton(style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)), onPressed: _send, child: const Text('Send')),
    ],
  );
}

/// What is known about the comments on a lesson or question: yours with their state and the reply, a colleague's so nobody sends
/// the same one twice. Nothing for someone who may not comment, and nothing when there are none.
class CommentsLine extends StatelessWidget {
  const CommentsLine({super.key, required this.item});
  final String item;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    if (!mayComment(s)) return const SizedBox.shrink();
    return SchoolWatch<List<CommentRow>>(
      tables: const {'comments'},
      query: (db, s) => commentsOn(s, item),
      builder: (context, rows) {
        if (rows.isEmpty) return const SizedBox.shrink();
        final mine = rows.where((c) => c.sender == s.me).toList(), others = rows.where((c) => c.sender != s.me).toList();
        return Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final c in mine) _Mine(c),
              if (others.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    'A colleague already sent a comment about this: ${others.first.stateWords.toLowerCase()}.',
                    key: Key('colleague:$item'),
                    style: Ex.text(size: 13, color: kMuted, height: 1.4),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _Mine extends StatelessWidget {
  const _Mine(this.c);
  final CommentRow c;
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: 6),
    padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
    decoration: BoxDecoration(color: Ex.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: kCardBorder)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text('Your comment', style: Ex.text(size: 12.5, weight: FontWeight.w600, color: kMuted)),
            Pill(c.stateWords, tint: stateTint(c.state)),
            Text('${c.reasonWords}${c.part == null ? '' : ' · part ${c.part}'}', style: Ex.text(size: 12.5, color: kMuted)),
          ],
        ),
        const SizedBox(height: 4),
        Text(c.body, style: Ex.text(size: 14, color: kBody, height: 1.4)),
        if (c.reply != null && c.reply!.trim().isNotEmpty) ...[
          const SizedBox(height: 6),
          Text('Reply: ${c.reply}', key: Key('reply:${c.id}'), style: Ex.text(size: 14, weight: FontWeight.w600, height: 1.4)),
        ],
      ],
    ),
  );
}

/// A small line under a question or lesson when comments exist (for lists), e.g. "2 comments".
class CommentsBadge extends StatelessWidget {
  const CommentsBadge({super.key, required this.item});
  final String item;
  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    if (!mayComment(s)) return const SizedBox.shrink();
    return SchoolWatch<int>(
      tables: const {'comments'},
      query: (db, s) => db.count('SELECT count(*) FROM comments WHERE item = ?', [bytesOf(item)]),
      builder: (context, n) => n == 0 ? const SizedBox.shrink() : Pill(n == 1 ? '1 comment' : '$n comments', tint: Tint.muted),
    );
  }
}
