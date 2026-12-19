# Regenerates lib/src/icon_map.g.dart from the shared icon map, using its Lucide names so Flutter
# shows exactly the icons the web dashboard shows (package lucide_icons_flutter).
# Usage: python3 tool/icons.py <action-icons.json> <lucide_icons_flutter lucide_icons.dart>
#   e.g. python3 tool/icons.py /mnt/project-files/design/action-icons.json ~/.pub-cache/hosted/pub.dev/lucide_icons_flutter-*/lib/lucide_icons.dart
import json, re, sys
d = json.load(open(sys.argv[1]))
names = set(re.findall(r"static const IconData (\w+) =", open(sys.argv[2]).read()))
def camel(k):
    p = k.split('-')
    n = p[0] + ''.join(x[:1].upper() + x[1:] for x in p[1:])
    if n not in names: raise SystemExit(f'no Lucide icon for {k} ({n})')
    return n
luc = {v['lucide'] for sec in ('resources', 'actions', 'overrides') for v in d[sec].values()} | {v['lucide'] for v in d['fallback'].values()}
q = lambda s: "'" + s.replace("'", "\\'") + "'"
L = ["// GENERATED from the shared icon map (project files design/action-icons.json, also services system/src/icons.json).",
     "// One icon per resource and per permission action: the same Lucide icons as the web dashboard.",
     "// Regenerate with packages/eduxal_core/tool/icons.py when the map changes; do not edit by hand.", "",
     "import 'package:flutter/widgets.dart';", "import 'package:lucide_icons_flutter/lucide_icons.dart';", "",
     "/// Lucide name -> Flutter icon.", "const lucideIcons = <String, IconData>{"]
L += [f"  {q(m)}: LucideIcons.{camel(m)}," for m in sorted(luc)] + ["};"]
for sec, var in (('resources', 'resourceSymbols'), ('actions', 'actionSymbols'), ('overrides', 'overrideSymbols')):
    L += ["", f"const {var} = <String, String>{{"] + [f"  {q(k)}: {q(v['lucide'])}," for k, v in d[sec].items()] + ["};"]
fb = d['fallback']
L += ["", f"const fallbackActionSymbol = {q(fb['action']['lucide'])};", f"const fallbackResourceSymbol = {q(fb['resource']['lucide'])};", f"const guardSymbol = {q(fb['guard']['lucide'])};"]
open(__file__.rsplit('/tool/', 1)[0] + '/lib/src/icon_map.g.dart', 'w').write("\n".join(L) + "\n")
