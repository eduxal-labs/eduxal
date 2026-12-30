// Transfers between schools (transfers, resource 14). The student keeps the same id at both
// schools and each school has its own row: way 0 leaving, 1 arriving. At the school they leave:
// release (held while fees are owed, status 1; someone who can lifts the hold), a guardian approves
// and chooses whether health and discipline records go, the school prepares the package and the row
// becomes ready (3) with the code, which shows only then. The new school claims with the code (and
// a class), and both rows become completed. Cancel stops the code; codes expire after 30 days.
//
// This file: the shared words and actions, the office pages (one transfer, receive a student) and
// the Students area's list. The guardian's page is in children_pay.dart.

import 'dart:convert';
import 'dart:io';

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../api.dart';
import '../data/access.dart';
import '../data/db.dart';
import '../data/ids.dart';
import '../env.dart';
import '../proto/actions.pb.dart';
import '../ui/kit.dart';
import '../ui/lists.dart';
import '../ui/person_row.dart';
import '../ui/scope.dart';
import 'office_a_common.dart' show waitingIds;
import 'office_a_students.dart' show classChoices;

const transferTables = {'transfers', 'students', 'invoices', 'settlements', 'changes', 'users', 'streams', 'grades', 'placements'};

/// One transfers row, with the student's name.
class Transfer {
  Transfer(this.row, this.name, this.waiting);
  final Map<String, Object?> row;
  final String name;

  /// Made on this device, not yet confirmed by the school.
  final bool waiting;

  String get id => hexOf(row['id']);
  String get student => hexOf(row['student']);
  int get way => (row['way'] as int?) ?? 0;
  int get status => (row['status'] as int?) ?? 0;
  bool get open => status <= 3;
  bool get leaving => way == 0;
  String? get school => (row['school'] as String?)?.trim().isEmpty == true ? null : row['school'] as String?;
  String? get code => (row['code'] as String?)?.trim().isEmpty == true ? null : row['code'] as String?;
  bool get health => row['health'] == 1 || row['health'] == true;
  bool get incidents => row['incidents'] == 1 || row['incidents'] == true;
  int get expires => (row['expires'] as int?) ?? 0;
  int get created => (row['created'] as int?) ?? 0;
  int get updated => (row['updated'] as int?) ?? created;
  String get first => name.split(' ').first;
}

const _sql = 'SELECT t.*, st.name AS sname FROM transfers t LEFT JOIN students st ON st.id = t.student';

Transfer _of(Map<String, Object?> r, Set<String> wait) => Transfer(r, (r['sname'] as String?) ?? 'A student', wait.contains(hexOf(r['id'])));

/// The student's latest transfer away from this school: the open one first, else the last one.
Transfer? transferFor(Db db, String student) {
  if (!db.hasTable('transfers')) return null;
  final r = db.first('$_sql WHERE t.student = ? AND t.way = 0 ORDER BY t.status <= 3 DESC, t.created DESC LIMIT 1', [bytesOf(student)]);
  return r == null ? null : _of(r, waitingIds(db, 'transfers'));
}

/// Transfers in progress, then those that ended in the last two weeks.
List<Transfer> transfersList(Db db) {
  if (!db.hasTable('transfers')) return const [];
  final wait = waitingIds(db, 'transfers');
  final since = DateTime.now().millisecondsSinceEpoch - 14 * 86400000;
  return [
    for (final r in db.select('$_sql WHERE t.status <= 3 OR t.updated > ? ORDER BY t.status > 3, t.status = 1 DESC, t.updated DESC', [since])) _of(r, wait),
  ];
}

/// The status in plain words.
String transferState(Transfer t) => switch (t.status) {
  0 => 'Waiting for a guardian to approve',
  1 => 'Held: fees are owed',
  2 => 'Approved · preparing the records',
  3 => t.leaving ? 'Ready · the code is waiting for the new school' : 'Ready',
  4 => t.leaving ? 'Completed · moved to ${t.school ?? 'the new school'}' : 'Arrived from ${t.school ?? 'another school'}',
  5 => 'Cancelled',
  _ => 'Expired · the code stopped working',
};

Tint transferTint(int status) => switch (status) {
  1 => Tint.red,
  0 || 2 => Tint.amber,
  3 || 4 => Tint.teal,
  _ => Tint.muted,
};

String goingWith(bool health, bool incidents) =>
    ['school records', if (health) 'health records', if (incidents) 'discipline records'].join(', ').replaceFirst(RegExp(r', (?=[^,]*$)'), ' and ');

int _now() => DateTime.now().millisecondsSinceEpoch;

/// What a student owes (invoices less waivers, less what was paid against them).
int owedBy(Db db, String student) =>
    (db.value(
          'SELECT (SELECT coalesce(sum(i.total - coalesce(i.waived, 0)), 0) FROM invoices i WHERE i.student = ?1 AND i.status != 3) - '
          '(SELECT coalesce(sum(se.amount), 0) FROM settlements se JOIN invoices i ON i.id = se.invoice WHERE i.student = ?1 AND i.status != 3)',
          [bytesOf(student)],
        )
        as int?) ??
    0;

// ---------- actions ----------

/// transfers.release: starts a transfer away from this school. Held when fees are owed.
void releaseTransfer(SchoolCtx s, {required String student, required String name, required bool health, required bool incidents}) {
  final id = newId();
  final now = _now();
  final owed = owedBy(s.db, student) > 0;
  s.sync.act(
    'transfers',
    'release',
    TransfersRelease(student: bytesOf(student), health: health, incidents: incidents, id: id),
    what: 'Release $name for a transfer',
    local: (l) => l.put('transfers', {
      'id': id,
      'student': bytesOf(student),
      'way': 0,
      'school': null,
      'code': null,
      'health': health ? 1 : 0,
      'incidents': incidents ? 1 : 0,
      'status': owed ? 1 : 0,
      'user': s.meBytes,
      'expires': now + 30 * 86400000,
      'created': now,
      'updated': now,
    }),
  );
}

void overrideTransfer(SchoolCtx s, Transfer t) => s.sync.act(
  'transfers',
  'override',
  TransfersOverride(transfer: bytesOf(t.id)),
  what: 'Lift the fee hold on ${t.first}\'s transfer',
  local: (l) => l.put('transfers', {'id': bytesOf(t.id), 'status': 0, 'updated': _now()}),
);

void approveTransfer(SchoolCtx s, Transfer t, {required bool health, required bool incidents}) => s.sync.act(
  'transfers',
  'approve',
  TransfersApprove(transfer: bytesOf(t.id), health: health, incidents: incidents),
  what: 'Approve ${t.first}\'s transfer',
  local: (l) => l.put('transfers', {'id': bytesOf(t.id), 'status': 2, 'health': health ? 1 : 0, 'incidents': incidents ? 1 : 0, 'updated': _now()}),
);

void cancelTransfer(SchoolCtx s, Transfer t) => s.sync.act(
  'transfers',
  'cancel',
  TransfersCancel(transfer: bytesOf(t.id)),
  what: 'Cancel ${t.first}\'s transfer',
  local: (l) => l.put('transfers', {'id': bytesOf(t.id), 'status': 5, 'updated': _now()}),
);

/// Codes typed at this school that are still in the outbox (transfers.claim has no local row:
/// the student and their records arrive from the school once it accepts the code).
List<({String code, String? stream})> pendingClaims(Db db) {
  final out = <({String code, String? stream})>[];
  for (final c in db.select('SELECT "values" FROM changes WHERE status IN (0, 1)')) {
    try {
      final v = jsonDecode((c['values'] as String?) ?? '{}') as Map;
      if (v['resource'] != 'transfers' || v['name'] != 'claim') continue;
      final a = TransfersClaim.fromBuffer(base64.decode(v['args'] as String));
      out.add((code: a.code, stream: a.hasStream() ? hexOf(a.stream) : null));
    } catch (_) {}
  }
  return out;
}

/// Why the school refused a transfer action, in plain words (codes from the protocol).
const transferReasons = {
  'code_invalid': 'That code is not right. Check it against the letter from the other school.',
  'code_used': 'That code was already used. The student has moved.',
  'code_expired': 'That code has expired. Ask the other school for a new transfer.',
  'transfer_not_ready': 'The other school has not finished the transfer yet. Try again once the family has approved it.',
  'own_transfer': 'That code is for a transfer away from this school, so it cannot be used here.',
  'student_exists': 'This student is already at this school.',
};

/// Saves the transfer package (the student's records as JSON) where the user chooses.
Future<void> savePackage(BuildContext context, Transfer t) async {
  final s = School.of(context);
  if (demoMode) return toast('Saving the records works when connected. This demo has no server.');
  if (!s.sync.online) return toast('Saving the records needs a connection. Try again when online.', bad: true);
  try {
    final j = await api.transferPackage(s.id, t.id);
    final bytes = Uint8List.fromList(utf8.encode(const JsonEncoder.withIndent('  ').convert(j)));
    final file = 'transfer-${t.name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-')}.json';
    final path = await FilePicker.platform.saveFile(dialogTitle: 'Save ${t.first}\'s records', fileName: file, bytes: bytes);
    if (path == null) return;
    final f = File(path);
    if (!await f.exists() || await f.length() == 0) await f.writeAsBytes(bytes);
    done('${t.first}\'s records saved.');
  } on ApiError catch (e) {
    toast(e.status == 403 ? 'You cannot download these records.' : errorText(e), bad: true);
  } catch (e) {
    toastError(e);
  }
}

// ---------- pieces ----------

/// The code for the new school, large and easy to read out, with Copy.
class TransferCode extends StatelessWidget {
  const TransferCode({super.key, required this.code, required this.expires, required this.first});
  final String code;
  final int expires;
  final String first;
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: 14),
    padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
    decoration: BoxDecoration(
      color: Tint.teal.bg,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: Tint.teal.fg.withValues(alpha: 0.25)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Code for the new school',
          style: Ex.text(size: 13, weight: FontWeight.w600, color: Tint.teal.fg),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: SelectableText(
                code,
                style: Ex.text(size: 28, weight: FontWeight.w800, color: Tint.teal.fg).copyWith(letterSpacing: 2, fontFeatures: const [FontFeature.tabularFigures()]),
              ),
            ),
            IconButton(
              tooltip: 'Copy the code',
              icon: Icon(Icons.copy_outlined, color: Tint.teal.fg),
              onPressed: () {
                Clipboard.setData(ClipboardData(text: code));
                toast('Code copied.');
              },
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Give it to the new school: they type it to receive $first. It works once${expires > 0 ? ', until ${date(expires)}' : ''}.',
          style: Ex.text(size: 13.5, color: Tint.teal.fg, height: 1.45),
        ),
      ],
    ),
  );
}

/// Two switches: health records, discipline records (school records always go).
class RecordsChoice extends StatelessWidget {
  const RecordsChoice({super.key, required this.first, required this.health, required this.incidents, required this.onHealth, required this.onIncidents, this.top = 22});
  final String first;
  final bool health;
  final bool incidents;
  final ValueChanged<bool>? onHealth;
  final ValueChanged<bool>? onIncidents;
  final double top;
  @override
  Widget build(BuildContext context) {
    Widget check(String title, String meta, bool value, ValueChanged<bool>? onChanged) => Item(
      icon: Icons.folder_outlined,
      title: title,
      meta: meta,
      trailing: Switch(value: value, onChanged: onChanged),
      onTap: onChanged == null ? null : () => onChanged(!value),
    );
    return Group(
      title: 'What goes with $first',
      top: top,
      children: [
        check('Report cards, results and attendance', 'Always included', true, null),
        check('Health records', 'Conditions and sick-bay visits', health, onHealth),
        check('Discipline records', 'Incidents and decisions', incidents, onIncidents),
      ],
    );
  }
}

// ---------- office: release ----------

/// "Transfer to another school" on a student's page: choose the records, then release.
Future<void> openRelease(BuildContext context, {required String student, required String name}) async {
  final s = School.of(context);
  final owed = owedBy(s.db, student);
  final r = await openSheet<(bool, bool)>(
    context,
    title: 'Transfer $name to another school',
    builder: (c) => _ReleaseSheet(name: name, owed: owed == 0 ? null : s.cash(owed)),
  );
  if (r == null) return;
  releaseTransfer(s, student: student, name: name, health: r.$1, incidents: r.$2);
  done(owed > 0 ? 'Transfer started. It is held until the fees are settled or the hold is lifted.' : 'Transfer started. A guardian approves it next.', offline: !s.sync.online);
}

class _ReleaseSheet extends StatefulWidget {
  const _ReleaseSheet({required this.name, required this.owed});
  final String name;
  final String? owed;
  @override
  State<_ReleaseSheet> createState() => _ReleaseSheetState();
}

class _ReleaseSheetState extends State<_ReleaseSheet> {
  bool _health = true;
  bool _incidents = false;
  @override
  Widget build(BuildContext context) {
    final first = widget.name.split(' ').first;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'A guardian approves next and can change what goes. Then the school gets a code to give the new school. $first keeps the same records there.',
          style: Ex.text(size: 14, color: kMuted, height: 1.45),
        ),
        if (widget.owed != null) ...[
          const SizedBox(height: 12),
          Note(
            '$first owes ${widget.owed}. The transfer is held until the fees are settled, or until someone who can lifts the hold.',
            tint: Tint.amber,
            icon: Icons.warning_amber_rounded,
          ),
        ],
        RecordsChoice(
          first: first,
          health: _health,
          incidents: _incidents,
          onHealth: (v) => setState(() => _health = v),
          onIncidents: (v) => setState(() => _incidents = v),
          top: 14,
        ),
        const SizedBox(height: 18),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          onPressed: () => Navigator.of(context).pop((_health, _incidents)),
          child: Text('Release'),
        ),
      ],
    );
  }
}

/// The transfer group on a student's staff page (nothing when there is no transfer).
Widget? transferGroup(BuildContext context, Transfer? t, List<Place> chain) {
  if (t == null || (!t.open && _now() - t.updated > 30 * 86400000)) return null;
  final s = School.of(context);
  final a = s.access;
  final canOverride = t.status == 1 && a.can('transfers', 'override', chain);
  return Group(
    title: 'Transfer',
    children: [
      Item(
        icon: Icons.swap_horiz,
        tint: transferTint(t.status),
        title: transferState(t),
        waiting: t.waiting,
        meta: t.status == 3 && t.code != null ? 'Code ${t.code} · works until ${date(t.expires)}' : 'Started ${date(t.created)} · ${goingWith(t.health, t.incidents)}',
        trailing: canOverride ? Tip(icon: LucideIcons.lockOpen, label: 'Lift the hold', size: 16, onPressed: () => liftHold(context, t)) : null,
        onTap: () => go(context, TransferOfficePage(transfer: t.id)),
      ),
    ],
  );
}

Future<void> liftHold(BuildContext context, Transfer t) async {
  final s = School.of(context);
  final owed = owedBy(s.db, t.student);
  final ok = await confirm(
    context,
    title: 'Lift the fee hold?',
    body:
        '${t.first}${owed > 0 ? ' still owes ${s.cash(owed)}' : '\'s fees are settled'}. Lifting the hold lets a guardian approve the transfer. What is owed stays on ${t.first}\'s account here.',
    yes: 'Lift',
  );
  if (!ok) return;
  overrideTransfer(s, t);
  done('Hold lifted. A guardian approves next.', offline: !s.sync.online);
}

Future<void> _cancel(BuildContext context, Transfer t) async {
  final s = School.of(context);
  final ok = await confirm(
    context,
    title: 'Cancel ${t.first}\'s transfer?',
    body: t.status == 3
        ? 'The code stops working, and ${t.first} stays at ${s.name}. Start again if they still move.'
        : '${t.first} stays at ${s.name}. Start again if they still move.',
    yes: 'Withdraw',
    no: 'Keep',
    danger: true,
  );
  if (!ok) return;
  cancelTransfer(s, t);
  done('Transfer cancelled.', offline: !s.sync.online);
}

Future<void> _approveForFamily(BuildContext context, Transfer t) async {
  final s = School.of(context);
  final ok = await confirm(
    context,
    title: 'Approve for the family?',
    body: 'Guardians usually approve in the app. Approve only if a guardian asked you to. Going with ${t.first}: ${goingWith(t.health, t.incidents)}.',
    yes: 'Approve',
  );
  if (!ok) return;
  approveTransfer(s, t, health: t.health, incidents: t.incidents);
  done('Approved. The code shows here once the records are ready.', offline: !s.sync.online);
}

/// One transfer (staff view): where it is, what goes, the code once ready, and what can be done.
class TransferOfficePage extends StatelessWidget {
  const TransferOfficePage({super.key, required this.transfer});
  final String transfer;
  @override
  Widget build(BuildContext context) => SchoolWatch<Transfer?>(
    tables: transferTables,
    query: (db, s) {
      final r = db.first('$_sql WHERE t.id = ?', [bytesOf(transfer)]);
      return r == null ? null : _of(r, waitingIds(db, 'transfers'));
    },
    builder: (context, t) {
      if (t == null) {
        return const DrillPage(
          title: 'Transfer',
          children: [Note('This transfer is no longer on this device.', tint: Tint.muted)],
        );
      }
      final s = School.of(context);
      final a = s.access;
      final chain = <Place>[(scope: Scope.student, object: t.student)];
      final canCancel = t.open && t.leaving && a.can('transfers', 'cancel', chain);
      final canOverride = t.status == 1 && a.can('transfers', 'override', chain);
      final canApprove = t.status == 0 && a.can('transfers', 'approve', chain);
      final canSave = t.status >= 3 && t.status != 5 && a.can('transfers', 'download', chain);
      final owed = owedBy(s.db, t.student);
      final who = (s.db.value('SELECT name FROM users WHERE id = ?', [t.row['user']]) as String?) ?? 'Someone';
      return DetailPage(
        kind: 'Transfer',
        hero: DetailHero(
          leading: PersonPhoto(kind: PersonKind.student, id: hexOf(t.student), name: t.name, size: isWide(context) ? 56 : 72),
          title: t.name,
          subtitle: t.leaving ? 'Moving to ${t.school ?? 'a school not known yet'}' : 'Arrived from ${t.school ?? 'another school'}',
          chips: [
            if (t.status != 1 && t.status != 6) Pill(transferState(t), tint: transferTint(t.status)),
            if (t.waiting) const Pill('Waiting to sync', tint: Tint.amber),
          ],
          closeRoom: false,
        ),
        attention: [
          if (t.status == 1) (text: '${t.first} owes ${s.cash(owed)}: the transfer waits until the fees are settled', tone: Tone.bad),
          if (t.status == 6) (text: 'The code expired before the new school used it. Start a new transfer if the student still moves', tone: Tone.wait),
        ],
        actions: [
          if (canOverride) Tip(icon: LucideIcons.lockOpen, label: 'Lift', primary: true, onPressed: () => liftHold(context, t)),
          if (canApprove) Tip(icon: Icons.check, label: 'Approve', primary: true, onPressed: () => _approveForFamily(context, t)),
          if (canSave) Tip(icon: Icons.download_outlined, label: 'Download', onPressed: () => savePackage(context, t)),
          if (canCancel) Tip(icon: Icons.cancel_outlined, label: 'Withdraw', danger: true, onPressed: () => _cancel(context, t)),
        ],
        facts: [
          if (t.leaving) KeyFact('Owed to the school', s.cash(owed), tone: owed > 0 ? Tone.bad : Tone.ok),
          KeyFact('Last change', ago(t.updated)),
          if (!t.leaving) KeyFact('Received', date(t.updated)),
        ],
        details: [
          (t.leaving ? 'To' : 'From', t.school ?? (t.leaving ? 'Filled in when the new school uses the code' : 'Another school')),
          ('Going with ${t.first}', goingWith(t.health, t.incidents)),
          ('Started by', who),
          ('Started', date(t.created)),
          if (t.status == 3 && t.expires > 0) ('Code works until', '${date(t.expires)} (codes last 30 days)'),
        ],
        children: [
          if (t.status == 3 && t.leaving && t.code != null)
            Padding(
              padding: const EdgeInsets.only(top: 18),
              child: TransferCode(code: t.code!, expires: t.expires, first: t.first),
            ),
        ],
      );
    },
  );
}

// ---------- office: Students area list and receiving ----------

/// Transfers in progress (and lately ended) for the Students area, with Receive a student.
class TransfersGroup extends StatelessWidget {
  const TransfersGroup({super.key, this.top = 22, this.all = false});
  final double top;

  /// The whole list, with filters and actions on several (the Transfers page); else the latest few.
  final bool all;
  @override
  Widget build(BuildContext context) => SchoolWatch<(List<Transfer>, int)>(
    tables: transferTables,
    query: (db, s) => (transfersList(db), pendingClaims(db).length),
    builder: (context, v) {
      final (list, claims) = v;
      final s = School.of(context);
      final canClaim = s.access.anywhere('transfers', 'claim');
      if (list.isEmpty && claims == 0 && !canClaim) return const SizedBox.shrink();
      final open = list.where((t) => t.open).length;
      Widget row(Transfer t) => SelectableItem(
        id: t.id,
        item: Item(
          icon: t.leaving ? Icons.logout : Icons.login,
          leading: studentFace(t.student, t.name),
          tint: transferTint(t.status),
          title: t.name,
          waiting: t.waiting,
          tag: t.leaving ? 'Leaving' : 'Arriving',
          tagTint: Tint.muted,
          meta: '${transferState(t)} · ${ago(t.updated)}',
          onTap: () => go(context, TransferOfficePage(transfer: t.id)),
        ),
      );
      final extra = <Widget>[
        if (claims > 0)
          Item(
            icon: Icons.hourglass_empty,
            tint: Tint.amber,
            title: plural(claims, 'code'),
            waiting: true,
            meta: 'Typed here, the student arrives once the school accepts',
            onTap: () => openReceive(context),
          ),
        if (canClaim) Item(icon: Icons.login, tint: Tint.teal, title: 'Receive a student', meta: 'Type the code from their old school', onTap: () => openReceive(context)),
      ];
      final title = open > 0 ? 'Transfers · $open in progress' : 'Transfers';
      return ManagedList<Transfer>(
        id: all ? 'transfers' : 'transfers-latest',
        what: 'transfers',
        specs: all
            ? [
                const FilterSpec('way', 'Way', [('leaving', 'Leaving'), ('arriving', 'Arriving')]),
                const FilterSpec('state', 'State', [('open', 'In progress'), ('4', 'Completed'), ('5', 'Cancelled'), ('6', 'Expired'), ('1', 'Held for fees')]),
              ]
            : const [],
        rowsFor: (f) => [
          for (final t in (all ? list : list.take(8)))
            if ((f['way'] == null || (f['way'] == 'leaving') == t.leaving) && (f['state'] == null || (f['state'] == 'open' ? t.open : '${t.status}' == f['state']))) t,
        ],
        keyOf: (t) => t.id,
        actions: all
            ? [
                if (s.access.anywhere('transfers', 'cancel'))
                  BulkAction<Transfer>(
                    icon: Icons.cancel_outlined,
                    label: 'Withdraw',
                    danger: true,
                    done: 'withdrawn',
                    reason: (t) => !(t.open && t.leaving) ? 'only a transfer that is leaving and still going can be withdrawn' : (s.access.can('transfers', 'cancel', <Place>[(scope: Scope.student, object: t.student)]) ? null : 'you may not withdraw it'),
                    ask: BulkAsk(title: 'Withdraw these transfers?', yes: 'Withdraw', names: (t) => t.name),
                    run: (t) async {
                      cancelTransfer(s, t);
                      return null;
                    },
                  ),
              ]
            : const [],
        builder: (context, rows, sel) => Group(title: title, top: top, empty: 'No transfers in progress.', children: [for (final t in rows) row(t), ...extra]),
      );
    },
  );
}

void openReceive(BuildContext context) => go(context, const ReceivePage());

/// All transfers on one page, opened from the icon button on Students.
class TransfersPage extends StatelessWidget {
  const TransfersPage({super.key});
  @override
  Widget build(BuildContext context) => const DrillPage(title: 'Transfers', children: [TransfersGroup(top: 8, all: true)]);
}

/// Students' icon button for transfers; a dot counts the ones in progress.
class TransfersButton extends StatelessWidget {
  const TransfersButton({super.key});
  @override
  Widget build(BuildContext context) => SchoolWatch<(int, bool)>(
    tables: transferTables,
    query: (db, s) {
      final list = transfersList(db);
      return (list.where((t) => t.open).length + pendingClaims(db).length, list.isNotEmpty || s.access.anywhere('transfers', 'claim'));
    },
    builder: (context, v) {
      final (open, shown) = v;
      if (!shown) return const SizedBox.shrink();
      return IconButton.outlined(
        tooltip: open > 0 ? 'Transfers · $open in progress' : 'Transfers',
        onPressed: () => go(context, const TransfersPage()),
        icon: Badge(isLabelVisible: open > 0, label: Text('$open'), backgroundColor: Ex.tealInk, child: const Icon(LucideIcons.arrowLeftRight, size: 20)),
      );
    },
  );
}

/// The arriving school types the code from the old school and picks a class.
class ReceivePage extends StatefulWidget {
  const ReceivePage({super.key});
  @override
  State<ReceivePage> createState() => _ReceivePageState();
}

class _ReceivePageState extends State<ReceivePage> {
  final _code = TextEditingController();
  String? _stream;
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _submit() {
    final s = School.of(context);
    final code = _code.text.trim();
    final bare = code.replaceAll(RegExp(r'[\s-]'), '');
    if (bare.length < 6) return setState(() => _error = 'Type the whole code as printed on the letter.');
    if (pendingClaims(s.db).any((c) => c.code.replaceAll(RegExp(r'[\s-]'), '').toUpperCase() == bare.toUpperCase())) {
      return setState(() => _error = 'This code is already waiting to be sent.');
    }
    s.sync.act(
      'transfers',
      'claim',
      TransfersClaim(code: code, stream: _stream == null ? null : bytesOf(_stream!)),
      what: 'Receive a student with code ${code.toUpperCase()}',
    );
    _code.clear();
    setState(() {
      _error = null;
    });
    done('Code sent. The student and their records arrive here once the school accepts it.', offline: !s.sync.online);
  }

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final classes = classChoices(s.db);
    return SchoolWatch<(List<({String code, String? stream})>, List<Transfer>, List<Map<String, Object?>>)>(
      tables: transferTables,
      query: (db, s) => (
        pendingClaims(db),
        [
          for (final t in transfersList(db))
            if (!t.leaving) t,
        ],
        db.select('SELECT id, "values", error, code FROM changes WHERE status = 3 AND "values" LIKE \'%"name":"claim"%\' ORDER BY created DESC LIMIT 3'),
      ),
      builder: (context, v) {
        final (claims, arrived, refused) = v;
        return DrillPage(
          title: 'Receive a student',
          subtitle: 'With the code from their old school',
          actions: [
            Padding(
              padding: EdgeInsets.only(right: isWide(context) ? 0 : 12),
              child: Tip(icon: LucideIcons.download, label: 'Receive the student', primary: true, onPressed: _submit),
            ),
          ],
          children: formWidth([
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Ex.white,
                border: Border.all(color: kCardBorder),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _code,
                    textCapitalization: TextCapitalization.characters,
                    autocorrect: false,
                    style: Ex.text(size: 18, weight: FontWeight.w700).copyWith(letterSpacing: 1.5),
                    decoration: InputDecoration(
                      labelText: 'Transfer code',
                      hintText: 'As printed, for example K7QM-3XRP',
                      errorText: _error,
                      prefixIcon: const Icon(Icons.qr_code, size: 20),
                    ),
                    onChanged: (_) => _error == null ? null : setState(() => _error = null),
                    onSubmitted: (_) => _submit(),
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String?>(
                    initialValue: _stream,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Class', helperText: 'Optional · you can place them later', prefixIcon: Icon(Icons.groups_outlined, size: 20)),
                    items: [
                      const DropdownMenuItem(value: null, child: Text('Choose later')),
                      for (final c in classes) DropdownMenuItem(value: c.$1, child: Text(c.$2)),
                    ],
                    onChanged: (v) => setState(() => _stream = v),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            const Note(
              'The student arrives with their school records, guardians (invited here), marked work and whatever the family chose to send. They get the next admission number, or their old one if they were here before.',
              tint: Tint.muted,
            ),
            if (claims.isNotEmpty)
              Group(
                title: 'Sent',
                children: [
                  for (final c in claims)
                    Item(
                      icon: Icons.hourglass_empty,
                      tint: Tint.amber,
                      title: 'Code ${c.code.toUpperCase()}',
                      waiting: true,
                      meta: c.stream == null
                          ? 'Waiting for the school'
                          : 'Into ${classes.where((x) => x.$1 == c.stream).firstOrNull?.$2.split(' · ').first ?? 'a class'} · waiting for the school',
                    ),
                ],
              ),
            if (refused.isNotEmpty)
              Group(
                title: 'Not accepted',
                children: [
                  for (final r in refused)
                    Item(
                      icon: Icons.error_outline,
                      tint: Tint.red,
                      title: RegExp(r'code ([^"]+)"').firstMatch((r['values'] as String?) ?? '')?.group(1) ?? 'A code',
                      meta: transferReasons[r['code']] ?? (r['error'] as String?) ?? 'The school refused it.',
                      trailing: Tip(icon: LucideIcons.x, label: 'Clear', size: 16, onPressed: () => s.sync.discard(hexOf(r['id']))),
                    ),
                ],
              ),
            if (arrived.isNotEmpty)
              Group(
                title: 'Arrived lately',
                children: [
                  for (final t in arrived)
                    Item(
                      icon: Icons.login,
                      leading: studentFace(t.student, t.name),
                      tint: Tint.teal,
                      title: t.name,
                      meta: '${transferState(t)} · ${ago(t.updated)}',
                      onTap: () => go(context, TransferOfficePage(transfer: t.id)),
                    ),
                ],
              ),
          ]),
        );
      },
    );
  }
}
