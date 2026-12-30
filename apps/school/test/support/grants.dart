// The same school seen by somebody who holds only these lines: (table, action, the relationship it is conditioned on or null).
import 'package:eduxal_school/data/access.dart';
import 'package:eduxal_school/data/catalogue.dart';
import 'package:eduxal_school/ui/scope.dart';

import 'harness.dart';

SchoolCtx holding(SchoolCtx s, List<(String table, String action, int? rule)> lines) {
  final cat = Catalogue.parse(catalogueRaw);
  final access = Access.compute(
    s.db,
    meHex,
    cat,
    {
      'owner': false,
      'can': [
        for (final (table, action, rule) in lines)
          {'r': cat.table(table)!.id, 'a': cat.table(table)!.action(action)!.id, 's': 0, 'o': null, 'g': null, 'u': rule},
      ],
    },
    false,
    true,
    false,
  );
  return SchoolCtx(id: s.id, name: s.name, sync: s.sync, access: access, currency: s.currency, openSection: (_) {});
}
