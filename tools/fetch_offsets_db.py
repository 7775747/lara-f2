#!/usr/bin/env python3
"""Bundle ios-offsets-db (Koekenpan333/ios-offsets-db, main) 27.x build offset tables.

Source layout:  data/builds/<Device>/<version>_<build>.json   (171 KB each, 189 offsets)
Output:         <App>.app/offsets_db/<machine>-<build>.json.gz   (offsets + kernel meta only)
                <App>.app/offsets_db/index.json                  (machine+build -> file/version/count)

Only iOS 27.x rows are kept.  The repo is ~459 MB, so the tarball is streamed and rows are
subset+re-gzipped on the fly (each row ~4.5 KB gz instead of 171 KB raw).

Usage:  python3 tools/fetch_offsets_db.py <products_dir>
"""
import gzip, io, json, os, sys, tarfile, time, urllib.request

REPO = "Koekenpan333/ios-offsets-db"
TARBALL = "https://codeload.github.com/Koekenpan333/ios-offsets-db/tar.gz/refs/heads/main"
WANT_PREFIX = "27."          # iOS 27.x only
KEEP_KERNEL = ("sha256", "size", "uuid", "darwin_version", "xnu_version",
               "fileset_text_base", "kernel_text_base", "image_size")


def find_app(products_dir):
    for name in sorted(os.listdir(products_dir)):
        if name.endswith(".app"):
            return os.path.join(products_dir, name)
    return None


def subset(o):
    offs = o.get("offsets")
    if not isinstance(offs, list) or len(offs) < 50:
        return None
    k = o.get("kernel") or {}
    return {
        "schema": 1,
        "device": o.get("device") or "",
        "build": o.get("build") or "",
        "version": o.get("version") or "",
        "generated_at": o.get("generated_at") or "",
        "kernel": {key: k.get(key) for key in KEEP_KERNEL if key in k},
        "offsets": offs,
    }


def fetch_tar():
    req = urllib.request.Request(TARBALL, headers={"User-Agent": "VanKernel/1.0"})
    resp = urllib.request.urlopen(req, timeout=1800)
    tf = tarfile.open(fileobj=resp, mode="r|gz")
    for m in tf:
        if not m.isfile():
            continue
        parts = m.name.split("/")
        # <root>/data/builds/<Device>/<version>_<build>.json
        if len(parts) != 5 or parts[1] != "data" or parts[2] != "builds" or not parts[4].endswith(".json"):
            continue
        if not parts[4].startswith(WANT_PREFIX):
            continue
        f = tf.extractfile(m)
        if f is None:
            continue
        try:
            yield parts[3], parts[4], f.read()
        except Exception as ex:  # keep going on a bad row
            print("offsets_db: skip", parts[4], ex, flush=True)


def main():
    prod = sys.argv[1] if len(sys.argv) > 1 else "build/Build/Products/Release-iphoneos"
    app = find_app(prod)
    if not app:
        print("offsets_db: no .app under", prod, flush=True)
        return 1
    out = os.path.join(app, "offsets_db")
    os.makedirs(out, exist_ok=True)

    index = {}
    files = 0
    total_gz = 0
    t0 = time.time()
    for _dev, fname, raw in fetch_tar():
        try:
            o = json.loads(raw)
        except Exception:
            continue
        s = subset(o)
        if not s:
            continue
        machine = s["device"]
        build = s["build"]
        if not machine or not build:
            # fall back to the directory/file name: iPhone19_2 / 27.0.1_24A446.json
            machine = _dev.replace("_", ",")
            build = fname[:-5].split("_", 1)[-1]
            s["device"], s["build"] = machine, build
        key = "%s-%s" % (machine.lower(), build.lower())
        blob = gzip.compress(json.dumps(s, separators=(",", ":")).encode(), 9)
        gzname = key + ".json.gz"
        with open(os.path.join(out, gzname), "wb") as w:
            w.write(blob)
        files += 1
        total_gz += len(blob)
        index[key] = {
            "file": gzname,
            "version": s["version"],
            "build": build,
            "machine": machine,
            "offsets": len(s["offsets"]),
            "generated_at": s["generated_at"],
            "kernel_uuid": (s["kernel"] or {}).get("uuid", ""),
            "darwin": (s["kernel"] or {}).get("darwin_version", ""),
        }
        if files % 200 == 0:
            print("offsets_db: %d rows, %.1f MB gz, %.0fs" % (files, total_gz / 1048576.0, time.time() - t0), flush=True)

    meta = {"source": "https://github.com/" + REPO, "prefix": WANT_PREFIX,
            "generated": int(time.time()), "count": len(index), "entries": index}
    with open(os.path.join(out, "index.json"), "w") as w:
        json.dump(meta, w, separators=(",", ":"))
    print("offsets_db: files=%d gz_bytes=%d index=%d elapsed=%.1fs" % (files, total_gz, len(index), time.time() - t0), flush=True)
    return 0 if files else 1


if __name__ == "__main__":
    sys.exit(main())
