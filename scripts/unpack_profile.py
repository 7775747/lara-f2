#!/usr/bin/env python3
"""Unpack a signed lara profile envelope into bundled unsigned profile + signed copy.

Usage: unpack_profile.py <source.json> <unsigned_out.json> <signed_out.json>
"""
import json, sys
from pathlib import Path

src, unsigned_out, signed_out = Path(sys.argv[1]), Path(sys.argv[2]), Path(sys.argv[3])
raw = src.read_bytes()
d = json.loads(raw)
unsigned_out.parent.mkdir(parents=True, exist_ok=True)
signed_out.parent.mkdir(parents=True, exist_ok=True)
if isinstance(d, dict) and isinstance(d.get("profile"), dict):
    # Signed CI envelope: keep the exact signed bytes and extract the payload
    # for the bundled offline path.
    unsigned_out.write_text(json.dumps(d["profile"], indent=2, sort_keys=True) + "\n")
    signed_out.write_bytes(raw)
    print(f"signed {src.name} -> {signed_out.name}; payload -> {unsigned_out.name}")
else:
    # Legacy unsigned profile: keep as bundled only.
    unsigned_out.write_bytes(raw)
    print(f"unsigned {src.name} -> {unsigned_out.name}")
