// What a teacher can do with a question wherever they see it: correct it (an edit button), read its history, and tell Eduxal about a fault. The history lists
// every version (who, when, what changed); an older one can be made current again as a new version, and for a question of Eduxal's the school can go back to
// Eduxal's version, or stay with its own when Eduxal publishes a later one. Nothing is ever changed or removed there.

import 'package:eduxal_core/content.dart' show QuestionView;
import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import '../content/corrections.dart';
import '../content/store.dart';
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../screens/classes_data.dart' show longDay;
import '../screens/classes_ui.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'question_editor.dart';
import 'question_news.dart';
import 'widgets.dart';

/// The buttons of one question: edit, history and tell Eduxal. A button is there only when this person may do it. [version] is the version being looked at.
class QuestionTools extends StatelessWidget {
  const QuestionTools({super.key, required this.question, required this.lesson, required this.version, this.published, this.onSaved, this.item, this.report = true});
  final String question;
  final String? lesson;
  final String version;
  final Published? published;

  /// Called after a new version was saved (a page showing the old one can look again).
  final VoidCallback? onSaved;

  /// The work this question is seen in: after a correction its teacher is asked at once which version this work uses.
  final String? item;

  /// Offer to tell Eduxal about a fault (a page that has its own way to do that leaves it out).
  final bool report;

  @override
  Widget build(BuildContext context) => SchoolWatch<({bool edit, bool history, bool report})>(
    tables: const {'question_versions', 'question_fixes', 'own_questions', 'permissions', 'relations'},
    query: (db, s) {
      final stand = standOf(db, question, lesson: lesson);
      final seen = maySeeVersions(s, lesson) && (stand.isOwn || stand.fix != null || historyOf(db, question).isNotEmpty);
      return (edit: mayCorrect(s, lesson), history: seen, report: report && lesson != null && !stand.isOwn && s.access.anywhere('comments', 'send'));
    },
    builder: (context, can) {
      if (!can.edit && !can.history && !can.report) return const SizedBox.shrink();
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (can.edit)
            IconBtn(
              key: Key('edit-$question'),
              icon: LucideIcons.pencil,
              label: 'Correct',
              hint: 'Correct this question',
              onPressed: () async {
                if (!await editQuestion(context, question: question, lesson: lesson!, version: version, published: published) || !context.mounted) return;
                final at = item;
                // The one who corrected it is asked at once, about their own work.
                if (at != null && askedAbout(School.of(context).db, at) > 0 && mayChoose(School.of(context), at)) await go(context, QuestionNewsPage(item: at));
                onSaved?.call();
              },
            ),
          if (can.history) ...[
            if (can.edit) const SizedBox(width: 6),
            IconBtn(key: Key('history-$question'), icon: LucideIcons.history, label: 'History', hint: 'Versions of this question', onPressed: () => go(context, QuestionHistoryPage(question: question, lesson: lesson!, shown: version, published: published))),
          ],
          if (can.report) ...[
            if (can.edit || can.history) const SizedBox(width: 6),
            IconBtn(key: Key('report-$question'), icon: LucideIcons.flag, label: 'Report', hint: 'Tell Eduxal about a fault in this question', onPressed: () => reportFault(context, question: question, lesson: lesson!, version: version)),
          ],
        ],
      );
    },
  );
}

/// Sends a fault in one of Eduxal's questions to the people who write them (the school's comments; nothing about students goes).
Future<void> reportFault(BuildContext context, {required String question, required String lesson, required String version}) async {
  final s = School.of(context);
  var reason = 0;
  final body = TextEditingController();
  const reasons = ['A wrong answer', 'It is unclear', 'A typing mistake', 'Wrong level', 'The marking points', 'Something else'];
  final sent = await openSheet<bool>(
    context,
    title: 'Tell Eduxal about a fault',
    builder: (c) => StatefulBuilder(
      builder: (c, set) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('This goes to the people who write the questions. Nothing about students is sent.', style: Ex.text(size: 13.5, color: kMuted, height: 1.45)),
          const SizedBox(height: 12),
          for (final (i, r) in reasons.indexed) OptionTile(title: r, on: reason == i, onTap: () => set(() => reason = i)),
          const SizedBox(height: 4),
          ExTextField(controller: body, minLines: 2, maxLines: 5, maxLength: 1000, decoration: const InputDecoration(labelText: 'What is wrong')),
        ],
      ),
    ),
    action: 'Send',
    onAction: (c) async {
      if (body.text.trim().isEmpty) {
        toast('Say what is wrong.', bad: true);
        return null;
      }
      return true;
    },
  );
  final text = body.text.trim();
  body.dispose();
  if (sent != true) return;
  s.sync.act('comments', 'send', CommentsSend(id: newId(), kind: Int64(1), lesson: bytesOf(lesson), item: bytesOf(question), version: bytesOf(version), reason: Int64(reason), body: text), what: 'Reported a fault in a question');
  done('Sent. Thank you.', offline: !s.sync.online);
}

/// The versions of one question.
class QuestionHistoryPage extends StatelessWidget {
  const QuestionHistoryPage({super.key, required this.question, required this.lesson, required this.shown, this.published});
  final String question;
  final String lesson;
  final String shown;
  final Published? published;

  @override
  Widget build(BuildContext context) => SchoolWatch<(Stand, List<VersionLine>)>(
    tables: const {'question_versions', 'question_fixes', 'own_questions', 'users'},
    query: (db, s) => (standOf(db, question, lesson: lesson), historyOf(db, question)),
    builder: (context, v) {
      final (stand, lines) = v;
      final s = School.of(context);
      if (!maySeeVersions(s, lesson)) {
        return const DrillPage(title: 'Versions', children: [SizedBox(height: 16), Note('You may not see the versions of this question.', tint: Tint.muted)]);
      }
      final may = mayCorrect(s, lesson);
      final current = stand.version;
      final eduxal = stand.fix == null ? null : (stand.fix!['base'] == null ? null : hexOf(stand.fix!['base']));
      return DrillPage(
        title: 'Versions',
        subtitle: stand.isOwn ? 'The school\'s own question' : (stand.corrected ? 'Corrected by the school' : 'A question of Eduxal\'s'),
        children: [
          const SizedBox(height: 12),
          if (stand.newer != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Note('Eduxal published a later version of this question. The school keeps its own until you choose.', tint: Tint.amber, key: Key('eduxalNewer')),
                  const SizedBox(height: 8),
                  if (may) ...[
                    OutlinedButton(key: const Key('readEduxalNewer'), style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)), onPressed: () => go(context, VersionView(question: question, version: stand.newer!, lesson: lesson, title: 'Eduxal\'s later version')), child: const Text('Read Eduxal\'s later version')),
                    const SizedBox(height: 8),
                    FilledButton(key: const Key('keepOwn'), style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)), onPressed: () => keepOwn(s, question: question, lesson: lesson), child: const Text('Keep the school\'s version')),
                    const SizedBox(height: 8),
                    OutlinedButton(key: const Key('goBack'), style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)), onPressed: () => _goBack(context, s), child: const Text('Use Eduxal\'s version')),
                  ],
                ],
              ),
            )
          else if (stand.corrected && may)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: OutlinedButton(key: const Key('goBack'), style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)), onPressed: () => _goBack(context, s), child: const Text('Go back to Eduxal\'s version')),
            ),
          if (stand.fix != null && !stand.corrected) const Padding(padding: EdgeInsets.only(bottom: 12), child: Note('The school uses Eduxal\'s version again. Its own corrections are kept below.', tint: Tint.muted, key: Key('usingEduxal'))),
          Group(
            title: 'Versions · ${lines.length}',
            empty: 'No version of this question was saved here yet.',
            children: [
              for (final h in lines)
                Item(
                  key: Key('version-${h.version}'),
                  icon: h.backToEduxal ? LucideIcons.undo2 : LucideIcons.fileText,
                  title: '${h.who}, ${longDay(h.at)}',
                  meta: '${changesWords(h.changes)}${h.restored != null ? ' (a copy of an older version)' : ''} · ${plural(h.marks, 'mark')}',
                  right: h.version == current ? 'In use' : (h.backToEduxal && !stand.corrected && h.version == eduxal ? 'In use' : null),
                  rightTint: Tint.teal,
                  onTap: () => go(context, VersionView(question: question, version: h.version, lesson: lesson, title: h.backToEduxal ? 'Eduxal\'s version' : '${h.who}, ${longDay(h.at)}', makeCurrent: may && !h.backToEduxal && h.version != current && (stand.isOwn || stand.fix != null))),
                ),
              if (eduxal != null)
                Item(key: const Key('version-eduxal'), icon: LucideIcons.bookOpen, title: 'Eduxal\'s version', meta: 'The one this school started from. Never changed.', onTap: () => go(context, VersionView(question: question, version: eduxal, lesson: lesson, title: 'Eduxal\'s version'))),
            ],
          ),
        ],
      );
    },
  );

  Future<void> _goBack(BuildContext context, SchoolCtx s) async {
    final ok = await confirm(context, title: 'Use Eduxal\'s version?', body: 'Work that holds the school\'s version is asked which one to use. The school\'s corrections stay in the history.', yes: 'Use Eduxal\'s');
    if (!ok || !context.mounted) return;
    useEduxal(s, question: question, lesson: lesson);
    done('Eduxal\'s version is used.', offline: !s.sync.online);
  }
}

/// One version of a question, read as it is, with the way to make it current again when it is an older one.
class VersionView extends StatelessWidget {
  const VersionView({super.key, required this.question, required this.version, required this.lesson, required this.title, this.makeCurrent = false});
  final String question;
  final String version;
  final String lesson;
  final String title;
  final bool makeCurrent;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final store = contentStoreFor(s.id);
    return DrillPage(
      title: title, named: true,
      subtitle: 'Read only',
      action: makeCurrent ? 'Make this the version in use' : null,
      onAction: makeCurrent ? () => _restore(context, s) : null,
      children: [
        const SizedBox(height: 12),
        FutureBuilder(
          future: store.question(question, version),
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) return const Padding(padding: EdgeInsets.all(32), child: Center(child: ExSpinner()));
            if (snap.hasError || snap.data == null) return const Note('This version is not on this device yet. Connect to the internet once and open it again.', tint: Tint.amber);
            return Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: Ex.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFE3E6EE))),
              child: QuestionView(q: snap.data!, lesson: lesson, load: store.media, answers: true, spaces: false),
            );
          },
        ),
      ],
    );
  }

  Future<void> _restore(BuildContext context, SchoolCtx s) async {
    final ok = await confirm(context, title: 'Make this version current?', body: 'It is saved again as a new version, and used from now on. Work that holds another version is asked which to use. Nothing is lost.', yes: 'Make current');
    if (!ok || !context.mounted) return;
    final why = await restoreVersion(s, question: question, lesson: lesson, old: version);
    if (!context.mounted) return;
    if (why != null) return toast(why, bad: true);
    done('Saved as a new version.', offline: !s.sync.online);
    Navigator.of(context).pop();
  }
}
