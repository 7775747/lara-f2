#!/usr/bin/env python3
"""Bundle the full Terminus/Cyanide device_profiles table into the built .app.

Sources:
  * kolbicz/Cyanide-terminus  tools/terminus/device_profiles/*.json  (561 files)
  * Revealer-team/Terminus    tools/terminus/device_profiles/*.json  (upstream ships none today)

Every profile is stored as <app>/terminus_device_profiles/<machine>-<build>.json
(lower-case), e.g. iphone19,2-24a446.json.  The app reads hw.machine +
kern.osversion at startup and picks the matching table; no hard-coded model.

Usage: python3 tools/fetch_device_profiles.py <Products dir containing *.app>
"""
import io
import json
import os
import sys
import tarfile
import urllib.parse
import urllib.request
from concurrent.futures import ThreadPoolExecutor

SOURCES = [
    ("cy", "https://codeload.github.com/kolbicz/Cyanide-terminus/tar.gz/refs/heads/main"),
    ("tm", "https://codeload.github.com/Revealer-team/Terminus/tar.gz/refs/heads/main"),
]
NEEDLE = "tools/terminus/device_profiles/"


def fetch(url: str) -> bytes:
    req = urllib.request.Request(url, headers={"User-Agent": "lara/0.3"})
    with urllib.request.urlopen(req, timeout=240) as r:
        return r.read()


def list_api():
    u = ("https://api.github.com/repos/kolbicz/Cyanide-terminus/"
         "git/trees/main?recursive=1")
    req = urllib.request.Request(u, headers={"User-Agent": "lara/0.3",
                                             "Accept": "application/vnd.github+json"})
    t = json.loads(urllib.request.urlopen(req, timeout=60).read())
    return [x["path"] for x in t.get("tree", [])
            if x.get("type") == "blob" and NEEDLE in x["path"]
            and x["path"].endswith(".json")]


def fetch_raw_to(path, out):
    base = os.path.basename(path).lower()
    dst = os.path.join(out, base)
    if os.path.exists(dst) or "-" not in base:
        return
    u = ("https://raw.githubusercontent.com/kolbicz/Cyanide-terminus/main/"
         + urllib.parse.quote(path))
    try:
        req = urllib.request.Request(u, headers={"User-Agent": "lara/0.3"})
        with urllib.request.urlopen(req, timeout=30) as r:
            with open(dst, "wb") as o:
                o.write(r.read())
    except Exception as e:  # noqa: BLE001
        print("raw fail", base, e)


def main() -> None:
    if len(sys.argv) < 2:
        print("usage: fetch_device_profiles.py <products dir>")
        sys.exit(1)
    prod = sys.argv[1]
    apps = [d for d in os.listdir(prod) if d.endswith(".app")]
    if not apps:
        print("no .app in", prod)
        sys.exit(1)
    out = os.path.join(prod, apps[0], "terminus_device_profiles")
    os.makedirs(out, exist_ok=True)

    for tag, url in SOURCES:
        try:
            data = fetch(url)
        except Exception as e:  # noqa: BLE001
            print("skip source", tag, e)
            continue
        try:
            tf = tarfile.open(fileobj=io.BytesIO(data), mode="r:gz")
        except Exception as e:  # noqa: BLE001
            print("bad tar", tag, e)
            continue
        n = 0
        for m in tf.getmembers():
            if not m.isfile() or not m.name.endswith(".json"):
                continue
            if NEEDLE not in m.name:
                continue
            base = os.path.basename(m.name).lower()
            if not base or "-" not in base:
                continue
            dst = os.path.join(out, base)
            if os.path.exists(dst):
                continue
            f = tf.extractfile(m)
            if not f:
                continue
            with open(dst, "wb") as o:
                o.write(f.read())
            n += 1
        print("bundled", tag, n, flush=True)

    total = len(os.listdir(out))
    if total == 0:
        # 备用路线：GitHub API 列目录 + raw.githubusercontent 逐个下载
        try:
            paths = list_api()
            print("api fallback files:", len(paths), flush=True)
            with ThreadPoolExecutor(max_workers=8) as ex:
                list(ex.map(lambda p: fetch_raw_to(p, out), paths))
        except Exception as e:  # noqa: BLE001
            print("api fallback failed", e)
        total = len(os.listdir(out))
    size = sum(os.path.getsize(os.path.join(out, n)) for n in os.listdir(out))
    print(f"device_profiles total={total} bytes={size} dir={out}")
    if total == 0:
        sys.exit(1)


if __name__ == "__main__":
    main()
