#!/bin/zsh
# Builds build/aiguillage-extension.zip for the Chrome Web Store (without the dev-only "key" field).
set -e
cd "$(dirname "$0")/.."
T=$(mktemp -d)
cp -R extension $T/extension
python3 - "$T/extension/manifest.json" <<'PY'
import json, sys
p = sys.argv[1]
m = json.load(open(p)); m.pop("key", None)
json.dump(m, open(p, "w"), indent=2, ensure_ascii=False)
PY
mkdir -p build && rm -f build/aiguillage-extension.zip
(cd $T/extension && zip -qr "$OLDPWD/build/aiguillage-extension.zip" . -x '.DS_Store')
rm -rf $T
echo "OK → build/aiguillage-extension.zip"
