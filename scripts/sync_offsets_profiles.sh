#!/bin/bash
# CI-friendly sync from Ping-2o/ios-offsets-db generated lara profiles into lara.
# Usage: scripts/sync_offsets_profiles.sh [ios-offsets-db-dir]
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DB="${1:-$ROOT/../../slopius/ci/ios-offsets-db}"
SRC="$DB/profiles/lara"
if [ ! -d "$SRC" ]; then
  echo "missing $SRC" >&2
  exit 1
fi
mkdir -p "$ROOT/lara/offsets_profiles"
rm -f "$ROOT"/lara/offsets_profiles/*.json
cp "$SRC"/*.json "$ROOT/lara/offsets_profiles/"
cp "$SRC/offsets_generated.m" "$ROOT/lara/kexploit/offsets_generated.m"
echo "synced lara offsets profiles from $SRC"
ls -1 "$ROOT/lara/offsets_profiles"
