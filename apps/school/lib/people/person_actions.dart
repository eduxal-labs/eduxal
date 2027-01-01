// What is done to a person from their page: the job title, the status, the teaching licence, the colour, ownership, and taking them off the
// teachers or out of the school. Each asks first where it cannot be undone, and is written on the device at once.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../screens/office_b_common.dart' show inform;
import '../screens/office_people.dart' show staffStatus;
import '../screens/records_words.dart' show used, jobTitles;
import '../ui/kit.dart';
import '../ui/scope.dart';
import '../ui/select_field.dart';
import '../ui/swatches.dart';

Future<void> changeColour(BuildContext context, String user, String name) async {
  final s = School.of(context);
  final all = Colours.of(s.db).teacher;
  final mine = all[user];
  final v = await pickColour(context, value: mine, taken: {for (final e in all.entries) if (e.key != user) e.value}, title: 'Colour of $name');
  if (v == null) return;
  s.sync.act(
    'teachers',
    'colour',
    TeachersColour(user: bytesOf(user), colour: Int64(v)),
    what: 'Change the colour of $name',
    local: (l) => l.put('teachers', {'user': bytesOf(user), 'colour': v}),
  );
  done('Colour saved.', offline: !s.sync.online);
}

Future<void> changeLicense(BuildContext context, String user, String name, String? license, String? issuer) async {
  final s = School.of(context);
  await openForm(
    context,
    title: 'Teaching licence of $name',
    submit: 'Save',
    fields: [
      FieldSpec('license', 'Teaching licence number', required: true, value: license ?? '', max: 40, hint: 'As on their teaching certificate'),
      wordField('issuer', 'Issued by', value: issuer, options: const ['TSC'], used: used(s.db, 'teachers', 'issuer'), hint: 'The body that registers teachers'),
    ],
    onSubmit: (v) async {
      s.sync.act(
        'teachers',
        'license',
        TeachersLicense(user: bytesOf(user), license: v.text('license'), issuer: v.text('issuer')),
        what: 'Change $name\'s teaching licence',
        local: (l) => l.put('teachers', {'user': bytesOf(user), 'license': v.text('license'), 'issuer': v.text('issuer')}),
      );
      done('Licence saved.', offline: !s.sync.online);
    },
  );
}

/// Stops being a teacher (they stay staff). The engine refuses while they still teach a class.
Future<void> stopTeaching(BuildContext context, String user, String name, int classes) async {
  final s = School.of(context);
  if (classes > 0) {
    await inform(
      context,
      title: '$name still teaches',
      body: 'Give their ${classes == 1 ? 'subject' : '$classes subjects'} to another teacher first, under each class\'s Subjects. Then they can stop being a teacher.',
    );
    return;
  }
  final ok = await confirm(
    context,
    title: '$name is no longer a teacher?',
    body: 'They stay on the staff with their job title and roles. Their teaching licence is taken off.',
    yes: 'Remove',
    danger: true,
  );
  if (!ok || !context.mounted) return;
  s.sync.act(
    'teachers',
    'remove',
    TeachersRemove(user: bytesOf(user)),
    what: '$name is no longer a teacher',
    local: (l) => l.remove('teachers', {'user': bytesOf(user)}),
  );
  done('$name is no longer a teacher.', offline: !s.sync.online);
}

Future<void> makeOwner(BuildContext context, String user, String name) async {
  final s = School.of(context);
  final ok = await confirm(context, title: 'Make $name an owner?', body: 'Owners can do everything at ${s.name}, including adding and removing other owners.', yes: 'Confirm');
  if (!ok || !context.mounted) return;
  s.sync.act(
    'memberships',
    'own',
    MembershipsOwn(user: bytesOf(user)),
    what: 'Make $name an owner',
    local: (l) => l.put('memberships', {'user': bytesOf(user), 'owner': 1, 'updated': DateTime.now().millisecondsSinceEpoch}),
  );
  done('$name is now an owner.', offline: !s.sync.online);
}

Future<void> removeOwner(BuildContext context, String user, String name, int owners) async {
  final s = School.of(context);
  if (owners <= 1) {
    await inform(context, title: '${s.name} needs an owner', body: '$name is the only owner. Make someone else an owner first.');
    return;
  }
  final me = user == s.me;
  final ok = await confirm(
    context,
    title: me ? 'Stop being an owner?' : 'Remove $name as an owner?',
    body: me ? 'You keep the roles you were given, but no longer do everything here.' : 'They stay at the school with the roles they were given.',
    yes: 'Remove',
    danger: true,
  );
  if (!ok || !context.mounted) return;
  s.sync.act(
    'memberships',
    'disown',
    MembershipsDisown(user: bytesOf(user)),
    what: 'Remove $name as an owner',
    local: (l) => l.put('memberships', {'user': bytesOf(user), 'owner': 0, 'updated': DateTime.now().millisecondsSinceEpoch}),
  );
  done(me ? 'You are no longer an owner.' : '$name is no longer an owner.', offline: !s.sync.online);
}

Future<void> changeTitle(BuildContext context, String user, String name, String? title) async {
  final s = School.of(context);
  await openForm(
    context,
    title: 'Job title for $name',
    submit: 'Save',
    fields: [wordField('title', 'Job title', required: true, value: title, options: jobTitles, used: used(s.db, 'staff', 'title'))],
    onSubmit: (v) async {
      s.sync.act(
        'staff',
        'title',
        StaffTitle(user: bytesOf(user), title: v.text('title')),
        what: 'Change $name\'s job title',
        local: (l) => l.put('staff', {'user': bytesOf(user), 'title': v.text('title'), 'updated': DateTime.now().millisecondsSinceEpoch}),
      );
      done('Job title saved.', offline: !s.sync.online);
    },
  );
}

Future<void> changeStaffStatus(BuildContext context, String user, String name, int now) async {
  final s = School.of(context);
  final pick = await pickOne<int>(
    context,
    title: '$name is',
    options: [
      for (final e in staffStatus.entries)
        if (e.key != now) (e.key, e.value, null),
    ],
  );
  if (pick == null) return;
  s.sync.act(
    'staff',
    'status',
    StaffStatus(user: bytesOf(user), status: Int64(pick)),
    what: 'Mark $name as ${staffStatus[pick]!.toLowerCase()}',
    local: (l) => l.put('staff', {'user': bytesOf(user), 'status': pick, 'updated': DateTime.now().millisecondsSinceEpoch}),
  );
  done('$name is now ${staffStatus[pick]!.toLowerCase()}.', offline: !s.sync.online);
}

Future<void> removeFromSchool(BuildContext context, String user, String name) async {
  final s = School.of(context);
  final ok = await confirm(
    context,
    title: 'Remove $name from ${s.name}?',
    body: 'They lose access at once and the school leaves their app. Work they recorded stays.',
    yes: 'Remove',
    danger: true,
  );
  if (!ok || !context.mounted) return;
  s.sync.act(
    'memberships',
    'revoke',
    MembershipsRevoke(user: bytesOf(user)),
    what: 'Remove $name from the school',
    local: (l) => l.put('memberships', {'user': bytesOf(user), 'status': 3, 'updated': DateTime.now().millisecondsSinceEpoch}),
  );
  done('$name removed.', offline: !s.sync.online);
  Navigator.of(context).maybePop();
}

/// Sends the invite of somebody who has not accepted it yet once more (after asking).
Future<void> resendInviteTo(BuildContext context, String user, String name, String? phone) async {
  final s = School.of(context);
  final ok = await confirm(
    context,
    title: 'Resend the invite?',
    body: '$name${phone == null || phone.isEmpty ? '' : ' ($phone)'} will see it again in their app when they sign in with this number. The invite expires in 7 days.',
    yes: 'Resend',
  );
  if (!ok) return;
  s.sync.act(
    'memberships',
    'resend',
    MembershipsResend(user: bytesOf(user)),
    what: 'Resend the invite to $name',
    local: (l) => l.put('memberships', {'user': bytesOf(user), 'updated': DateTime.now().millisecondsSinceEpoch}),
  );
  done('Invite sent again to $name.', offline: !s.sync.online);
}
