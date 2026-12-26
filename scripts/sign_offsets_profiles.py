#!/usr/bin/env python3
"""Sign lara offsets profiles into the remote signed envelope.

Envelope format (schema lara-profile-signed/v1):
  {
    "schema": "lara-profile-signed/v1",
    "machine": "iPhone17,5",
    "build": "24A435",
    "kernel_sha256": "...",
    "payload_b64": "<base64 of exact unsigned profile JSON bytes>",
    "signature": "<base64 Ed25519 signature over decoded payload bytes>"
  }

Usage:
  sign_offsets_profiles.py --key PRIVATE_KEY.pem --in-dir profiles/lara --out-dir out
"""
from __future__ import annotations
import argparse, base64, json, subprocess, tempfile, os
from pathlib import Path


def sign_ed25519(key: Path, msg: bytes) -> bytes:
    with tempfile.NamedTemporaryFile(delete=False) as tf:
        tf.write(msg)
        msg_path = tf.name
    try:
        p = subprocess.run(
            ["openssl", "pkeyutl", "-sign", "-inkey", str(key), "-rawin", "-in", msg_path],
            check=True, capture_output=True,
        )
        sig = p.stdout
    finally:
        os.unlink(msg_path)
    if len(sig) != 64:
        raise SystemExit(f"unexpected Ed25519 signature length {len(sig)}")
    return sig


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--key", required=True)
    ap.add_argument("--in-dir", required=True)
    ap.add_argument("--out-dir", required=True)
    args = ap.parse_args()
    key = Path(args.key)
    in_dir = Path(args.in_dir)
    out_dir = Path(args.out_dir)
    out_dir.mkdir(parents=True, exist_ok=True)
    signed = 0
    for p in sorted(in_dir.glob("iphone*-*.json")):
        if p.name.endswith(".signed.json"):
            continue
        raw = p.read_bytes()
        d = json.loads(raw)
        if d.get("completeness", {}).get("covered") != d.get("completeness", {}).get("total"):
            print(f"skip incomplete {p.name}")
            continue
        if d.get("missing"):
            print(f"skip missing {p.name}")
            continue
        machine = d["machine"]
        build = d["build"]
        sig = sign_ed25519(key, raw)
        env = {
            "schema": "lara-profile-signed/v1",
            "machine": machine,
            "build": build,
            "kernel_sha256": d.get("kernel_sha256"),
            "payload_b64": base64.b64encode(raw).decode(),
            "signature": base64.b64encode(sig).decode(),
        }
        name = f"{machine.lower()}-{build.lower()}.signed.json"
        (out_dir / name).write_text(json.dumps(env, indent=2, sort_keys=True) + "\n")
        print(f"signed {p.name} -> {name} ({len(raw)} bytes)")
        signed += 1
    if signed == 0:
        raise SystemExit("no profiles signed")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
