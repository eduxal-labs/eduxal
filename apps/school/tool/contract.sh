#!/usr/bin/env bash
# Refreshes the sync contract from the school sync engine (eduxal-labs/services):
#   proto/school/v1/*.proto  -> apps/school/proto/ and generated Dart in lib/proto/
#   school/catalogue.json    -> assets/catalogue.json (tables, columns, actions, device DDL)
# Usage: tool/contract.sh <path to a services checkout> [git ref, default origin/claude/project-thread-hjeumq]
# Needs protoc (pip install grpcio-tools gives `python3 -m grpc_tools.protoc`) and
# `dart pub global activate protoc_plugin`.
set -euo pipefail
SRC="${1:?path to services checkout}"
REF="${2:-origin/claude/project-thread-hjeumq}"
HERE="$(cd "$(dirname "$0")/.." && pwd)"
git -C "$SRC" fetch -q origin "${REF#origin/}" || true
for f in sync actions; do git -C "$SRC" show "$REF:proto/school/v1/$f.proto" > "$HERE/proto/$f.proto"; done
git -C "$SRC" show "$REF:school/catalogue.json" > "$HERE/assets/catalogue.json"
rm -rf "$HERE/lib/proto" && mkdir -p "$HERE/lib/proto"
PROTOC="protoc"; command -v protoc >/dev/null || PROTOC="python3 -m grpc_tools.protoc"
PATH="$PATH:$HOME/.pub-cache/bin" $PROTOC -I"$HERE/proto" --dart_out="$HERE/lib/proto" "$HERE/proto/sync.proto" "$HERE/proto/actions.proto"
echo "contract updated from $REF ($(git -C "$SRC" rev-parse --short "$REF"))"
