// Extra sample rows for Sunrise Academy, one function per area so sections can add what their
// screens need without touching demo.dart. Called inside the seeding transaction.

import 'dart:typed_data';

import 'demo.dart';

void seedMore(Seed s, Uint8List me) {
  seedChildren(s, me);
  seedClasses(s, me);
  seedOfficeA(s, me);
  seedOfficeB(s, me);
}

void seedChildren(Seed s, Uint8List me) {}
void seedClasses(Seed s, Uint8List me) {}
void seedOfficeA(Seed s, Uint8List me) {}
void seedOfficeB(Seed s, Uint8List me) {}
