// Names for the places a role is held (relations.scope + object), looked up once and cached.

import 'package:eduxal_core/eduxal_core.dart';
import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'labels.dart';

/// Default roles have fixed ids (services/system/src/defaults.ts), so their names are known without roles.list.
const defaultRoles = <String, String>{
  '000000000000000000000001': 'Admin',
  '000000000000000000000002': 'Curriculum head',
  '000000000000000000000003': 'Author',
  '000000000000000000000004': 'Reviewer',
  '000000000000000000000005': 'Viewer',
  '000000000000000000000006': 'Recruiter',
  '000000000000000000000007': 'Department head',
  '000000000000000000000008': 'Support',
  '000000000000000000000009': 'Finance',
};

const levelOfScope = <int, String>{0: 'curriculums', 1: 'grades', 2: 'subjects', 6: 'topics', 7: 'lessons'};
final _cache = <String, Future<String>>{};

/// The name of a place; with lookup false, only what is already known.
Future<String> placeName(int scope, String object, {bool lookup = true}) {
  if (scope == 5 || object == platformId) return Future.value('Platform');
  final key = '$scope:$object';
  final fallback = '${scopeName[scope] ?? 'Scope'} ${object.length > 6 ? object.substring(object.length - 6) : object}';
  final p = _cache[key];
  if (p != null) return p;
  if (!lookup) return Future.value(fallback);
  final level = levelOfScope[scope];
  final f = scope == 3
      ? api.department(object).then((d) => d.str('name'), onError: (_) => fallback)
      : level != null
      ? api.node(level, object).then((n) => n.str('name'), onError: (_) => fallback)
      : Future.value(fallback);
  _cache[key] = f;
  return f;
}

void rememberPlace(int scope, String object, String name) => _cache['$scope:$object'] = Future.value(name);

/// "Curriculum · CBC", "Platform", "Department · Support".
class PlaceName extends StatelessWidget {
  const PlaceName({super.key, required this.scope, required this.object, this.style});
  final int scope;
  final String object;
  final TextStyle? style;
  @override
  Widget build(BuildContext context) {
    if (scope == 5) return Text('Platform', style: style);
    return FutureBuilder<String>(
      future: placeName(scope, object),
      builder: (c, s) => Text('${scopeName[scope] ?? 'Scope'} · ${s.data ?? '…'}', style: style, overflow: TextOverflow.ellipsis),
    );
  }
}

/// A person's avatar that loads their photo from the API.
class PersonAvatar extends StatelessWidget {
  const PersonAvatar({super.key, required this.name, this.id, this.photo, this.size = 36});
  final String name;
  final String? id;
  final int? photo;
  final double size;
  @override
  Widget build(BuildContext context) => Avatar(name: name, id: id, photo: photo, size: size, load: (u) => api.photo(u, photo));
}
