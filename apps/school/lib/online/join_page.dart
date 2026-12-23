// Joining the online school from Home: nobody there adds students, so an adult joins by themselves and
// a parent signs up a child (POST /schools/{id}/join). Then the school opens like any other.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;

import '../api.dart';
import '../env.dart';
import '../session.dart';
import '../ui/kit.dart';
import '../ui/shell.dart';

/// The online schools open to everyone (kept while the app runs; none in demo mode or offline).
final onlineSchools = ValueNotifier<List<Json>>(const []);
Future<void> loadOnlineSchools() async {
  if (demoMode) {
    onlineSchools.value = [{'id': '64b000000000000000000009', 'name': 'Eduxal Online School', 'country': 'KE'}];
    return;
  }
  try {
    onlineSchools.value = await api.onlineSchools();
  } catch (_) {
    // offline: Home simply does not offer it
  }
}

/// Home's row for an online school the user does not belong to yet.
class OnlineSchoolCard extends StatefulWidget {
  const OnlineSchoolCard({super.key, required this.mine});
  final Set<String> mine;
  @override
  State<OnlineSchoolCard> createState() => _OnlineSchoolCardState();
}

class _OnlineSchoolCardState extends State<OnlineSchoolCard> {
  @override
  void initState() {
    super.initState();
    loadOnlineSchools();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: onlineSchools,
    builder: (context, all, _) => Group(
      title: 'Learn online',
      children: [
        for (final s in all)
          if (!widget.mine.contains(s.str('id')))
            Item(icon: LucideIcons.video, tint: Tint.teal, title: s.str('name'), meta: 'Live lessons at the times that suit you', action: 'Join', primary: true, onAction: () => joinOnline(context, s.str('id'), s.str('name'))),
      ],
    ),
  );
}

/// Who it is for, then their details.
Future<void> joinOnline(BuildContext context, String school, String name) async {
  final who = await pickOne<bool>(
    context,
    title: 'Who will learn?',
    options: const [(false, 'My child', 'You sign them up and follow their lessons'), (true, 'Me', 'For adults, 18 and over')],
  );
  if (who == null || !context.mounted) return;
  await signUp(context, school, self: who);
  if (!context.mounted || session.user.school(school)?['membership'] != 1) return;
  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => SchoolShell(schoolId: school, initialSection: 'lessons')));
}

/// The details form. Used again from inside the school to add another child.
Future<bool> signUp(BuildContext context, String school, {required bool self}) => openForm(
  context,
  title: self ? 'About you' : 'About your child',
  submit: 'Join',
  fields: [
    if (!self) const FieldSpec('name', 'Child\'s full name', required: true, max: 80),
    const FieldSpec('born', 'Date of birth', type: FieldType.date, required: true),
    const FieldSpec('gender', 'Gender', type: FieldType.select, required: true, options: [('1', 'Female'), ('0', 'Male')]),
    if (!self) const FieldSpec('kind', 'You are their', type: FieldType.select, required: true, options: [('0', 'Mother'), ('1', 'Father'), ('2', 'Guardian'), ('3', 'Other relative')]),
  ],
  onSubmit: (v) async {
    final born = v.ms('born');
    if (born == null) throw ApiError(400, 'born', 'Give the date of birth.');
    await api.joinOnline(school, {
      if (self) 'self': true else ...{'name': v.text('name'), 'kind': int.parse(v.text('kind')!)},
      'born': born,
      'gender': int.parse(v.text('gender')!),
    });
    await session.refresh();
  },
);
