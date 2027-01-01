// The head of a person's page: picture, name, what they are, phone and state; and the actions as icons with a word, the most used first
// (the rest go under More, a danger one last). Each action is there only when the viewer may do it.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:url_launcher/url_launcher.dart';
import 'package:eduxal_school/ui/icons.dart';

import '../screens/office_a_grant.dart';
import '../screens/office_people.dart' show staffStatus;
import '../ui/kit.dart';
import '../ui/photo.dart' show UserPhoto;
import '../ui/scope.dart';
import 'person_actions.dart';
import 'person_facts.dart';

/// "Owner · Mathematics teacher", "Guardian of 2 children", "Teacher · Guardian of 1 child": what they are, in a line.
String personLine(PersonFacts f) {
  final parts = <String>[
    if (f.owner) 'Owner',
    if (f.isTeacher || f.isStaff) (f.title.isNotEmpty ? f.title : (f.isTeacher ? 'Teacher' : (f.owner ? '' : 'Staff'))),
    if (f.isGuardian) 'Guardian of ${plural(f.kids, 'child', 'children')}',
    if (f.isMember && !f.owner) 'Member of the school',
  ]..removeWhere((x) => x.isEmpty);
  return parts.join(' · ');
}

Widget personHero(BuildContext context, PersonFacts f) {
  final wide = isWide(context);
  final phone = f.phone;
  return DetailHero(
    leading: UserPhoto(user: f.user, name: f.name, stamp: f.p?['photo'] as int?, size: wide ? 56 : 72),
    title: f.name,
    subtitle: personLine(f),
    lines: [if (phone != null && phone.isNotEmpty) Text(phone)],
    chips: [
      if (f.isStaff && f.status != 0) Pill(staffStatus[f.status]!, tint: f.status == 1 ? Tint.amber : Tint.muted),
      if (f.waitingInvite) const Pill('Not in the app yet', tint: Tint.amber),
    ],
    closeRoom: false,
  );
}

/// Asks, then opens the phone app to call (calls are not made through Eduxal).
Future<void> callPerson(BuildContext context, String name, String phone) async {
  final ok = await confirm(context, title: 'Call $name?', body: '$phone\n\nThis opens your phone app. Calls are not made through Eduxal.', yes: 'Call');
  if (ok) await launchUrl(Uri.parse('tel:${phone.replaceAll(' ', '')}'));
}

List<Tip> personActions(BuildContext context, SchoolCtx s, PersonFacts f) {
  final a = s.access, user = f.user, name = f.name, p = f.p!;
  final self = user == s.me;
  final phone = f.phone;
  final canGive = a.anywhere('relations', 'assign') && giveableRoles(s).isNotEmpty;
  final teacherRow = p['teacher'] != null;
  final iOwn = a.owner;
  return [
    if (!self && phone != null && phone.isNotEmpty) Tip(icon: Icons.call_outlined, label: 'Call', hint: 'Call $name', onPressed: () => callPerson(context, name, phone)),
    if (f.waitingInvite && a.anywhere('memberships', 'resend')) Tip(icon: LucideIcons.send, label: 'Send invite', hint: 'Send the invite to $name again', onPressed: () => resendInviteTo(context, user, name, phone)),
    if (canGive) Tip(icon: Icons.key_outlined, label: 'Role', primary: true, onPressed: () => go(context, GrantPage(holder: user))),
    if (f.isStaff && a.anywhere('staff', 'title')) Tip(icon: Icons.edit_outlined, label: 'Title', onPressed: () => changeTitle(context, user, name, p['title'] as String?)),
    if (f.isStaff && a.anywhere('staff', 'status')) Tip(icon: Icons.event_busy_outlined, label: 'Status', onPressed: () => changeStaffStatus(context, user, name, f.status)),
    if (teacherRow && a.anywhere('teachers', 'license')) Tip(icon: LucideIcons.idCard, label: 'Licence', onPressed: () => changeLicense(context, user, name, p['license'] as String?, p['issuer'] as String?)),
    if (teacherRow && a.anywhere('teachers', 'colour')) Tip(icon: Icons.palette_outlined, label: 'Colour', onPressed: () => changeColour(context, user, name)),
    if (iOwn && f.works && !f.owner && p['member'] == 1) Tip(icon: LucideIcons.shieldCheck, label: 'Owner', onPressed: () => makeOwner(context, user, name)),
    if (iOwn && f.owner) Tip(icon: LucideIcons.shieldOff, label: 'Disown', onPressed: () => removeOwner(context, user, name, f.owners)),
    if (teacherRow && a.anywhere('teachers', 'remove')) Tip(icon: LucideIcons.bookX, label: 'Unassign', danger: true, onPressed: () => stopTeaching(context, user, name, f.teachesNow)),
    if (f.works && a.anywhere('memberships', 'revoke') && !f.owner && !self) Tip(icon: Icons.person_remove_outlined, label: 'Remove', danger: true, onPressed: () => removeFromSchool(context, user, name)),
  ];
}
