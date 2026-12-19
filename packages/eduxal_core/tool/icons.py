# Regenerates lib/src/icon_map.g.dart from the shared icon map.
# Usage: python3 tool/icons.py <action-icons.json> <material_ui icons.dart>
#   e.g. python3 tool/icons.py /mnt/project-files/design/action-icons.json ~/.pub-cache/hosted/pub.dev/material_ui-*/lib/src/icons.dart
import json, re, sys
d = json.load(open(sys.argv[1]))
names = set(re.findall(r"static const IconData (\w+) =", open(sys.argv[2]).read()))
def pick(m):
    for c in (m + '_outlined', m):
        if c in names: return c
    raise SystemExit(f'no Flutter icon for {m}')
mats = {v['material'] for sec in ('resources', 'actions', 'overrides') for v in d[sec].values()} | {v['material'] for v in d['fallback'].values()}
q = lambda s: "'" + s.replace("'", "\\'") + "'"
L = ["// GENERATED from the shared icon map (project files design/action-icons.json, also services system/src/icons.json).",
     "// One icon per resource and per permission action, the same on the web (Lucide) and in Flutter (Material).",
     "// Regenerate with packages/eduxal_core/tool/icons.py when the map changes; do not edit by hand.", "",
     "import 'package:material_ui/material_ui.dart';", "", "/// Material Symbols name -> Flutter icon.", "const materialIcons = <String, IconData>{"]
L += [f"  {q(m)}: Icons.{pick(m)}," for m in sorted(mats)] + ["};"]
for sec, var in (('resources', 'resourceSymbols'), ('actions', 'actionSymbols'), ('overrides', 'overrideSymbols')):
    L += ["", f"const {var} = <String, String>{{"] + [f"  {q(k)}: {q(v['material'])}," for k, v in d[sec].items()] + ["};"]
fb = d['fallback']
L += ["", f"const fallbackActionSymbol = {q(fb['action']['material'])};", f"const fallbackResourceSymbol = {q(fb['resource']['material'])};", f"const guardSymbol = {q(fb['guard']['material'])};"]
open(__file__.rsplit('/tool/', 1)[0] + '/lib/src/icon_map.g.dart', 'w').write("\n".join(L) + "\n")
