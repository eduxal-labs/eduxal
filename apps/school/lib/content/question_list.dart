// A topic's or a lesson's questions as cards: the platform's and the school's own side by side (the school's carry the label
// "School"), with the small label "Not reviewed" in a Test school, the Comment button for teachers, and Edit, Archive, Restore and
// Delete for the author, heads and owners. Used by the topic page, the lesson page and the pickers' previews.

import 'dart:async';

import 'package:eduxal_core/content.dart';
import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;

import '../data/access.dart' show Place;
import '../data/db.dart' show Db;
import '../data/ids.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'checked_by_ai.dart';
import 'comments.dart';
import 'own_questions.dart';
import 'reasons.dart';
import 'question_editor.dart';
import 'store.dart';
import 'unreviewed.dart';

/// The questions to list for a topic: the topic list's, with the school's own questions as this device knows them (one written
/// offline is here at once; one archived or deleted is gone, even before the topic list is fetched again).
List<Published> questionsOf(Db db, TopicContent c, String topic) {
  final own = {for (final r in _ownRows(db, topic)) r.id: r};
  final out = <Published>[];
  for (final q in c.questions) {
    if (!q.school) {
      out.add(q);
    } else if (own[q.id] != null && !own[q.id]!.archived) {
      out.add(_published(own[q.id]!));
    }
  }
  for (final r in own.values) {
    if (!r.archived && !out.any((q) => q.id == r.id)) out.add(_published(r));
  }
  return out;
}

Published _published(OwnRow r) => Published(id: r.id, version: r.version, lesson: r.lesson, kind: r.kind, marks: r.marks, difficulty: r.difficulty, school: true, author: r.author, stem: r.stem);

List<OwnRow> _ownRows(Db db, String topic) => !db.hasTable('own_questions') || !db.hasTable('lessons') ? const [] : [
  for (final r in db.select('SELECT o.* FROM own_questions o JOIN lessons l ON l.id = o.lesson WHERE l.topic = ? ORDER BY o.created', [bytesOf(topic)])) OwnRow.of(r),
];

/// The school's own questions of a topic that are archived (for those who may restore them).
List<OwnRow> archivedOf(Db db, String topic) => [for (final r in _ownRows(db, topic)) if (r.archived) r];

/// The cards for [questions], numbered from 1.
class QuestionCards extends StatelessWidget {
  const QuestionCards({super.key, required this.store, required this.questions, required this.lessonNames, required this.answers, this.empty});
  final ContentStore store;
  final List<Published> questions;
  final Map<String, String> lessonNames;
  final bool answers;
  final String? empty;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (questions.isEmpty && empty != null)
        Padding(padding: const EdgeInsets.only(top: 16), child: Note(empty!, tint: Tint.muted)),
      for (final (i, q) in questions.indexed) QuestionCard(key: ValueKey('q:${q.id}'), store: store, p: q, number: i + 1, lessonName: lessonNames[q.lesson], answers: answers),
    ],
  );
}

class QuestionCard extends StatelessWidget {
  const QuestionCard({super.key, required this.store, required this.p, required this.number, this.lessonName, required this.answers});
  final ContentStore store;
  final Published p;
  final int number;
  final String? lessonName;
  final bool answers;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return Container(
      constraints: const BoxConstraints(maxWidth: 760),
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      decoration: BoxDecoration(color: Ex.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: kCardBorder)),
      child: FutureBuilder<Question>(
        future: store.question(p.id, p.version),
        builder: (context, snap) {
          final q = snap.data;
          final chain = p.school && p.lesson != null ? lessonChain(s, p.lesson!) : const <Place>[];
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Text('QUESTION $number', style: Ex.text(size: 12, weight: FontWeight.w700, color: kMuted).copyWith(letterSpacing: 0.6)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(lessonName == null ? '' : '· $lessonName', maxLines: 1, overflow: TextOverflow.ellipsis, style: Ex.text(size: 12, color: kMuted)),
                  ),
                  Pill(const ['Easy', 'Medium', 'Hard'][p.difficulty.clamp(0, 2)], tint: const [Tint.teal, Tint.ink, Tint.amber][p.difficulty.clamp(0, 2)]),
                ],
              ),
              if (p.school || showUnreviewed(s, p.unreviewed) || showCheckedByAi(s, p.checkedByAi))
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      if (p.school) const Pill('School', tint: Tint.teal),
                      UnreviewedPill(unreviewed: p.unreviewed),
                      CheckedByAiPill(checked: p.checkedByAi),
                      CommentsBadge(item: p.id),
                    ],
                  ),
                )
              else
                Align(alignment: Alignment.centerLeft, child: CommentsBadge(item: p.id)),
              const SizedBox(height: 10),
              if (q == null)
                snap.hasError ? Text('Not on this device yet.', style: Ex.text(size: 14, color: kMuted)) : const LinearProgressIndicator(minHeight: 2)
              else
                QuestionView(q: q, lesson: p.lesson, load: store.media, answers: answers),
              if (q != null) _Actions(store: store, p: p, q: q, chain: chain),
              CommentsLine(item: p.id),
            ],
          );
        },
      ),
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions({required this.store, required this.p, required this.q, required this.chain});
  final ContentStore store;
  final Published p;
  final Question q;
  final List<Place> chain;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final author = p.author ?? '';
    final mine = p.school;
    final edit = mine && mayChangeOwn(s, 'edit', chain, author);
    final archive = mine && mayChangeOwn(s, 'archive', chain, author);
    final delete = mine && mayChangeOwn(s, 'delete', chain, author);
    final row = mine ? s.db.first('SELECT used FROM own_questions WHERE id = ?', [bytesOf(p.id)]) : null;
    final used = row != null && ((row['used'] as int?) ?? 0) != 0;
    final children = <Widget>[
      if (p.lesson != null) CommentButton(kind: 1, lesson: p.lesson!, item: p.id, version: p.version, parts: [for (final x in q.parts) ?x.label]),
      if (edit)
        _Small('Edit', LucideIcons.pencil, () => openQuestionEditor(context, store: store, topic: topicOfLesson(s, p.lesson), existing: p)),
      if (archive) _Small('Archive', LucideIcons.archive, () => _archive(context, s)),
      if (delete && !used) _Small('Delete', LucideIcons.trash2, () => _delete(context, s), danger: true),
    ];
    if (children.isEmpty) return const SizedBox.shrink();
    return Padding(padding: const EdgeInsets.only(top: 8), child: Wrap(spacing: 4, runSpacing: 0, children: children));
  }

  Future<void> _archive(BuildContext context, SchoolCtx s) async {
    final ok = await confirm(context, title: 'Archive this question?', body: 'It is no longer offered for papers, homework or practice. Work that used it keeps it. You can restore it later.', yes: 'Archive');
    if (!ok) return;
    archiveOwn(s, p.id);
    done('Archived.', offline: !s.sync.online);
  }

  Future<void> _delete(BuildContext context, SchoolCtx s) async {
    final ok = await confirm(context, title: 'Delete this question?', body: 'It is removed for good. This only works for a question nobody used yet.', yes: 'Delete', danger: true);
    if (!ok) return;
    deleteOwn(s, p.id);
    final out = await outcomeOf(s, 'own_questions', 'delete');
    if (out == 'in_use' && context.mounted) {
      // It was used already: the school refused, and the question is back. Offer Archive instead.
      final archive = await confirm(context, title: 'This question was used', body: ownReasons['in_use']!, yes: 'Archive');
      if (archive) {
        archiveOwn(s, p.id);
        done('Archived.', offline: !s.sync.online);
      }
    } else {
      done('Deleted.', offline: !s.sync.online);
    }
  }
}


class _Small extends StatelessWidget {
  const _Small(this.label, this.icon, this.onTap, {this.danger = false});
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool danger;
  @override
  Widget build(BuildContext context) => TextButton.icon(
    key: Key('own:$label'),
    style: TextButton.styleFrom(visualDensity: VisualDensity.compact, foregroundColor: danger ? Ex.redInk : kBody, padding: const EdgeInsets.symmetric(horizontal: 10)),
    onPressed: onTap,
    icon: Icon(icon, size: 16),
    label: Text(label),
  );
}

/// The archived questions of a topic, each with Restore for those who may.
class ArchivedQuestions extends StatelessWidget {
  const ArchivedQuestions({super.key, required this.topic});
  final String topic;
  @override
  Widget build(BuildContext context) => SchoolWatch<List<OwnRow>>(
    tables: const {'own_questions'},
    query: (db, s) => archivedOf(db, topic),
    builder: (context, rows) {
      final s = School.of(context);
      final shown = [for (final r in rows) if (mayChangeOwn(s, 'restore', lessonChain(s, r.lesson), r.author)) r];
      if (shown.isEmpty) return const SizedBox.shrink();
      return Group(
        title: 'Archived school questions',
        children: [
          for (final r in shown)
            Item(
              icon: LucideIcons.archive,
              title: r.stem.isEmpty ? 'Question' : r.stem.replaceAll(RegExp(r'\s+'), ' '),
              meta: '${questionKinds[r.kind.clamp(0, 4)]} · ${plural(r.marks, 'mark')}',
              tag: 'School',
              tagTint: Tint.teal,
              action: 'Restore',
              onAction: () {
                restoreOwn(s, r.id);
                done('Restored.', offline: !s.sync.online);
              },
            ),
        ],
      );
    },
  );
}

/// How the screens learn what the school said to a change; tests replace it.
Future<String?> Function(SchoolCtx s, String table, String action) outcomeOf = changeOutcome;

/// What came of the last change of this kind: null when it was applied (or nobody answered in time), else the school's refusal
/// code. Waits a few seconds, only while the school is reachable.
Future<String?> changeOutcome(SchoolCtx s, String table, String action, {Duration wait = const Duration(seconds: 6)}) async {
  final t = s.access.catalogue.table(table), a = t?.action(action);
  if (t == null || a == null) return null;
  final end = DateTime.now().add(wait);
  while (true) {
    final c = s.db.first('SELECT status, code FROM changes WHERE "table" = ? AND action = ? ORDER BY created DESC LIMIT 1', [t.id, a.id]);
    if (c != null && c['status'] == 3) return (c['code'] as String?) ?? 'refused';
    if (c != null && c['status'] == 2) return null;
    if (!s.sync.online || DateTime.now().isAfter(end)) return null;
    await Future<void>.delayed(const Duration(milliseconds: 200));
  }
}
