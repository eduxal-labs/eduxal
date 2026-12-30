// A person in a list: the profile photo, or their initials until there is one, then the name and what the list says about them.
// Every list of people uses this (staff, teachers, students, guardians, department members, role holders, sleepers in a cube,
// borrowers ...), so they all look alike and can all be selected (selection.dart).

import 'package:flutter/widgets.dart';
import 'package:eduxal_school/ui/icons.dart';

import '../data/ids.dart';

import 'kit.dart';
import 'photo.dart';

/// How a person's picture is found: a student's, or a user's.
enum PersonKind { student, user }

/// A row for a person. [id] is the hex id; [photo] the stamp of their photo when the list already has it (else it is read here for a student).
Item personItem({
  required PersonKind kind,
  required String id,
  required String name,
  int? photo,
  String? meta,
  String? tag,
  Tint tagTint = Tint.ink,
  String? right,
  Tint rightTint = Tint.muted,
  VoidCallback? onTap,
  Widget? trailing,
  bool waiting = false,
  double size = 38,
  Widget? footer,
}) => Item(
  icon: Icons.person_outline,
  title: name,
  meta: meta,
  tag: tag,
  tagTint: tagTint,
  right: right,
  rightTint: rightTint,
  onTap: onTap,
  trailing: trailing,
  waiting: waiting,
  footer: footer,
  leading: PersonPhoto(kind: kind, id: id, name: name, stamp: photo, size: size),
);

/// The picture of a person (or their initials).
class PersonPhoto extends StatelessWidget {
  const PersonPhoto({super.key, required this.kind, required this.id, required this.name, this.stamp, this.size = 38});
  final PersonKind kind;
  final String id;
  final String name;
  final int? stamp;
  final double size;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: kind == PersonKind.student ? StudentPhoto(student: id, name: name, size: size, stamp: stamp) : UserPhoto(user: id, name: name, stamp: stamp, size: size),
  );
}

/// A student's photo (initials until there is one) for a row that has their id and name; nothing when it has no id.
Widget? studentFace(Object? id, Object? name, {double size = 36}) => id == null ? null : PersonPhoto(kind: PersonKind.student, id: hexOf(id), name: '${name ?? ''}', size: size);

/// A user's photo (initials until there is one); nothing when the row has no id.
Widget? userFace(Object? id, Object? name, {double size = 36}) => id == null ? null : PersonPhoto(kind: PersonKind.user, id: hexOf(id), name: '${name ?? ''}', size: size);
