#!/usr/bin/env bash
# Builds the browser version into build/web with love.js
# (LÖVE 11.4 compiled to WebAssembly). Needs Node.js and zip.
set -euo pipefail
cd "$(dirname "$0")/.."

LOVEJS_VERSION="11.4.1"
STAGE="build/web-stage"

rm -rf "$STAGE" build/web build/kultapokeri.love
mkdir -p "$STAGE"
cp -R main.lua src "$STAGE/"
# love.js runs LÖVE 11.4, so the web copy declares that version.
sed 's/t.version = "11.5"/t.version = "11.4"/' conf.lua > "$STAGE/conf.lua"

(cd "$STAGE" && zip -9 -q -r ../kultapokeri.love .)
npx --yes "love.js@${LOVEJS_VERSION}" --compatibility --title "Kultapokeri" \
    build/kultapokeri.love build/web
rm -rf "$STAGE"
# love.js moves saved files to the browser's storage only when the page closes
# normally, which phones often skip. Give our page a way to do it at any time:
# Module.saveFiles, which appears once the old saves have been read.
READ_DONE='Module.removeRunDependency("IDBFS_sync")'
if [ "$(grep -oF "$READ_DONE" build/web/love.js | wc -l)" -ne 1 ]; then
    echo "love.js has changed: cannot add Module.saveFiles" >&2
    exit 1
fi
sed -i.bak "s/$READ_DONE/Module.saveFiles=function(done){FS.syncfs(false,done)};&/" build/web/love.js
rm build/web/love.js.bak
# Replace love.js's default page with our own full-window page.
cp web/index.html build/web/index.html
rm -rf build/web/theme

echo "Built build/web. Test it with: python3 -m http.server 8000 --directory build/web"
