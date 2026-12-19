#!/usr/bin/env python3
"""Make assets/world.json (every country to pick from in Countries > Add) from the web's list.

Usage, from apps/staff:
    python3 tool/world.py ../../../landing-page/dashboard/src/data/world.ts

Reads the single `export const WORLD: WorldCountry[] = [...]` line of world.ts and writes its array,
one country per line: {code, name, currency, timezone, prefix, partial?}.
"""

import json
import pathlib
import re
import sys

if len(sys.argv) != 2:
    sys.exit(__doc__)
src = pathlib.Path(sys.argv[1]).read_text(encoding='utf-8')
m = re.search(r'export const WORLD\s*:\s*WorldCountry\[\]\s*=\s*(\[.*\])\s*;?\s*$', src, re.M)
if not m:
    sys.exit('No WORLD array in ' + sys.argv[1])
world = json.loads(m.group(1))
keys = ('code', 'name', 'currency', 'timezone', 'prefix')
for c in world:
    missing = [k for k in keys if not c.get(k)]
    if missing:
        sys.exit(f'{c} has no {", ".join(missing)}')
out = pathlib.Path(__file__).resolve().parent.parent / 'assets' / 'world.json'
out.write_text('[\n' + ',\n'.join(json.dumps(c, ensure_ascii=False, separators=(',', ':')) for c in world) + '\n]\n', encoding='utf-8')
print(f'{len(world)} countries -> {out}')
