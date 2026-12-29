#!/usr/bin/env python3
"""Download all signed lara profiles and bundle them into the built .app.

Usage: python3 tools/fetch_bundled_profiles.py <Products dir containing *.app>
"""
import concurrent.futures
import json
import os
import sys
import urllib.request

BASE = "https://lara-f2-profiles.pages.dev"
UA = {"User-Agent": "lara/0.2"}


def get(url: str) -> bytes:
    req = urllib.request.Request(url, headers=UA)
    with urllib.request.urlopen(req, timeout=40) as r:
        return r.read()


def main() -> None:
    if len(sys.argv) < 2:
        print("usage: fetch_bundled_profiles.py <products dir>")
        sys.exit(1)
    prod = sys.argv[1]
    apps = [d for d in os.listdir(prod) if d.endswith(".app")]
    if not apps:
        print("no .app in", prod)
        sys.exit(1)
    out = os.path.join(prod, apps[0], "qz_profiles")
    os.makedirs(out, exist_ok=True)

    idx = json.loads(get(BASE + "/v1/index.json"))
    profs = idx.get("profiles", [])
    print("index profiles:", len(profs))

    ok = 0
    fail = 0

    def one(p):
        name = f'{p["machine"]}_{p["build"]}.json'
        dest = os.path.join(out, name)
        if os.path.exists(dest) and os.path.getsize(dest) > 2000:
            return True
        try:
            data = get(BASE + p["path"])
            with open(dest, "wb") as f:
                f.write(data)
            return True
        except Exception as e:  # noqa: BLE001
            print("fail", name, e)
            return False

    with concurrent.futures.ThreadPoolExecutor(max_workers=16) as ex:
        for r in ex.map(one, profs):
            if r:
                ok += 1
            else:
                fail += 1
    total = sum(os.path.getsize(os.path.join(out, n)) for n in os.listdir(out))
    print(f"bundled {ok} profiles, failed {fail}, bytes={total}, dir={out}")
    if ok == 0:
        sys.exit(1)


if __name__ == "__main__":
    main()
