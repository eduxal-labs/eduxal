#!/usr/bin/env bash
# Screenshots the Linux debug build under Xvfb, for checking screens without a device.
# Build first (from apps/school):
#   flutter build linux --debug --dart-define=DEMO=true --dart-define=START=sunrise/classes/register
# Then: tool/shot.sh <out.png> <WxH, e.g. 390x844 or 1280x800> [seconds to wait, default 10] [display, default 99]
# START=<school>/<section>[/<screen>]: school is sunrise (owner + teacher + parent) or hillside (parent only).
set -uo pipefail
OUT=$1; SIZE=$2; WAIT=${3:-10}; D=${4:-99}
HERE="$(cd "$(dirname "$0")/.." && pwd)"
pkill -f "Xvfb :$D" 2>/dev/null; sleep 0.3
Xvfb ":$D" -screen 0 1600x1000x24 >/dev/null 2>&1 &
XPID=$!
sleep 1
DATA="$(mktemp -d)"
DISPLAY=":$D" GDK_BACKEND=x11 LIBGL_ALWAYS_SOFTWARE=1 EDUXAL_WINDOW="$SIZE" XDG_DATA_HOME="$DATA" \
  "$HERE/build/linux/x64/debug/bundle/eduxal" >"$OUT.log" 2>&1 &
APID=$!
sleep "$WAIT"
W=${SIZE%x*}; H=${SIZE#*x}
DISPLAY=":$D" xwd -root -silent | convert xwd:- -crop "${W}x${H}+0+0" "$OUT"
kill $APID $XPID 2>/dev/null; rm -rf "$DATA"
grep -v '^#[1-9][0-9]' "$OUT.log" | grep -iE 'exception|error|overflow' | grep -v 'Atk-CRITICAL\|GSettings' | head -8
echo "saved $OUT"
