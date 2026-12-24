#!/usr/bin/env bash
# Build the Chrome Web Store package from this folder:
#
#   extension/store-build.sh            # -> dist/frty2-playground-<version>.zip
#
# The store copy differs from the unpacked (GitHub) copy only in its static
# hosts: development hosts (localhost, *.vercel.app, *.trycloudflare.com,
# *.wawm.ai) and the Zoho pilot's content script are left out, so the review
# sees only what production needs. Any other app is still asked for at run
# time through optional_host_permissions, one site at a time.
# Listing text, permission reasons and data answers: docs/plan/chrome-web-store.md.
set -euo pipefail

SRC=$(cd "$(dirname "$0")" && pwd)
OUT="$SRC/dist"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

rsync -a --exclude publish.sh --exclude store-build.sh --exclude dist --exclude README.md --exclude .DS_Store \
  "$SRC"/ "$work"/pkg/

python3 - "$work/pkg/manifest.json" <<'PY'
import json, sys
path = sys.argv[1]
m = json.load(open(path))
dev = ("localhost", "127.0.0.1", "vercel.app", "trycloudflare.com", "wawm.ai", "zoho.")
keep = lambda pattern: not any(d in pattern for d in dev)
m["host_permissions"] = [h for h in m["host_permissions"] if keep(h)]
scripts = []
for cs in m["content_scripts"]:
    cs["matches"] = [x for x in cs["matches"] if keep(x)]
    if cs["matches"]:
        scripts.append(cs)
m["content_scripts"] = scripts
json.dump(m, open(path, "w"), indent=2)
print("store manifest:", m["name"], m["version"], "hosts", m["host_permissions"])
PY

version=$(python3 -c "import json;print(json.load(open('$work/pkg/manifest.json'))['version'])")
mkdir -p "$OUT"
(cd "$work/pkg" && zip -qr "$OUT/frty2-playground-$version.zip" .)
echo "$OUT/frty2-playground-$version.zip"
