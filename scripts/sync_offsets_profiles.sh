#!/bin/bash
# CI-friendly sync from Ping-2o/ios-offsets-db generated lara profiles into lara.
# Usage: scripts/sync_offsets_profiles.sh [ios-offsets-db-dir]
# - signed profiles/lara/<machine>-<build>.json -> lara/remote_profiles/<...>.signed.json
#   and unpacked payload -> lara/offsets_profiles/<machine>-<build>.json (bundled)
# - profiles/lara/offsets_generated.m -> lara/kexploit/offsets_generated.m
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DB="${1:-$ROOT/../../slopius/ci/ios-offsets-db}"
SRC="$DB/profiles/lara"
if [ ! -d "$SRC" ]; then
  echo "missing $SRC" >&2
  exit 1
fi
mkdir -p "$ROOT/lara/offsets_profiles" "$ROOT/lara/remote_profiles"
rm -f "$ROOT"/lara/offsets_profiles/*.json
rm -f "$ROOT"/lara/remote_profiles/*.json
for f in "$SRC"/iphone*-*.json; do
  base="$(basename "$f")"
  if [[ "$base" == *.signed.json ]]; then continue; fi
  stem="${base%.json}"
  python3 "$ROOT/scripts/unpack_profile.py" "$f" \
    "$ROOT/lara/offsets_profiles/$base" \
    "$ROOT/lara/remote_profiles/${stem}.signed.json"
done
cp "$SRC/offsets_generated.m" "$ROOT/lara/kexploit/offsets_generated.m"
if [ -f "$DB/profiles/index.json" ]; then
  cp "$DB/profiles/index.json" "$ROOT/lara/remote_profiles/index.json"
fi
echo "synced lara offsets profiles from $SRC"
ls -1 "$ROOT/lara/offsets_profiles"
echo "signed copies:"
ls -1 "$ROOT/lara/remote_profiles"
