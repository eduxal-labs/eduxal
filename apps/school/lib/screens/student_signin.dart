// A student's own sign-in (students.user, Geek Dec 23): with a phone of their own a student is
// invited and signs in like anyone else, and sees only their own records (role Student, "I am the
// student"). Set or change the number with students.account { id, phone, name }, remove it with
// students.release. The engine refuses a guardian's number (phone_is_guardian) and one another
// student here uses (phone_in_use).

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/access.dart' show Place;
import '../data/db.dart';
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/find_person.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';

/// The student's account, when they have one: phone, and membership status (null none, 0 invited, 1 joined).
({String phone, int? member})? studentAccount(Db db, Object? user) {
  if (user == null) return null;
  final r = db.first('SELECT u.phone, m.status FROM users u LEFT JOIN memberships m ON m.user = u.id WHERE u.id = ?', [user]);
  return r == null ? null : (phone: (r['phone'] as String?) ?? '', member: r['status'] as int?);
}

/// The "Signs in" row on the student's page.
Item? signInItem(BuildContext context, {required String student, required String name, required Object? user, required List<Place> chain}) {
  final s = School.of(context);
  final canSet = s.access.can('students', 'account', chain);
  final canRelease = s.access.can('students', 'release', chain);
  final acc = studentAccount(s.db, user);
  if (acc == null && !canSet) return null;
  if (acc == null) {
    return Item(
      icon: Icons.smartphone_outlined,
      tint: Tint.muted,
      title: 'No sign-in',
      meta: 'With a phone of their own, $name can see their work and results',
      trailing: Tip(icon: LucideIcons.plus, label: 'Add a sign-in phone', size: 16, onPressed: () => setStudentPhone(context, student, name)),
    );
  }
  return Item(
    icon: Icons.smartphone_outlined,
    tint: acc.member == 1 ? Tint.teal : Tint.amber,
    title: acc.phone,
    meta: acc.member == 1 ? 'Signs in to see their own records' : 'Invited · signs in with this number',
    onTap: canSet || canRelease
        ? () async {
            final what = await pickOne<String>(
              context,
              title: '$name\'s sign-in',
              options: [if (canSet) ('change', 'Change the number', 'The old number loses access'), if (canRelease) ('remove', 'Remove the sign-in', 'Guardians keep theirs')],
            );
            if (!context.mounted) return;
            if (what == 'change') setStudentPhone(context, student, name);
            if (what == 'remove') {
              final ok = await confirm(context, title: 'Remove $name\'s sign-in?', body: '${acc.phone} can no longer open $name\'s records here.', yes: 'Remove', danger: true);
              if (!ok) return;
              s.sync.act(
                'students',
                'release',
                StudentsRelease(id: bytesOf(student)),
                what: 'Remove $name\'s sign-in',
                local: (l) => l.put('students', {'id': bytesOf(student), 'user': null}),
              );
              done('$name\'s sign-in removed.', offline: !s.sync.online);
            }
          }
        : null,
  );
}

Future<void> setStudentPhone(BuildContext context, String student, String name) async {
  final s = School.of(context);
  Found? found;
  await openSheet<void>(
    context,
    title: '$name\'s phone',
    action: 'Save',
    builder: (c) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FindPerson(label: 'The student\'s own phone number', onChanged: (g) => found = g),
        const SizedBox(height: 10),
        Text('They get an invitation and sign in like anyone else. A guardian\'s number cannot be used.', style: Ex.mutedSmall),
      ],
    ),
    onAction: (c) async {
      final g = found;
      if (g == null) {
        toast('Type the student\'s phone number.', bad: true);
        return null;
      }
      s.sync.act(
        'students',
        'account',
        StudentsAccount(id: bytesOf(student), phone: g.phone, name: g.exists ? '' : name),
        what: 'Set $name\'s sign-in',
      );
      done('$name is invited to sign in.', offline: !s.sync.online);
      return null;
    },
  );
}
