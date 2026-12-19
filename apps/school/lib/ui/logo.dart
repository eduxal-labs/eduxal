// A school's mark: its logo when one is cached, else initials on a colour picked from its name.

import 'package:eduxal_core/eduxal_core.dart';
import 'package:material_ui/material_ui.dart';

const _bgs = [Color(0xFF1F4E8C), Color(0xFF2E6B4F), Color(0xFF8A3B12), Color(0xFF5E4F8A), Color(0xFF00695C), Color(0xFF7A4D00), Color(0xFF141A4A)];

String shortName(String name) {
  final words = name.split(RegExp(r'\s+')).where((w) => w.isNotEmpty && w[0].toUpperCase() == w[0] && RegExp(r'[A-Za-z]').hasMatch(w[0])).toList();
  if (words.isEmpty) return name.isEmpty ? '?' : name[0].toUpperCase();
  return words.take(2).map((w) => w[0]).join().toUpperCase();
}

class SchoolLogo extends StatelessWidget {
  const SchoolLogo({super.key, required this.name, this.size = 48});
  final String name;
  final double size;
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(color: _bgs[hashIndex(name, _bgs.length)], borderRadius: BorderRadius.circular(size * 0.27)),
    child: Text(shortName(name), style: Ex.heading(size: size * 0.36, weight: FontWeight.w800, color: Colors.white)),
  );
}
