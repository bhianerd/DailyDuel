#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build/engine docs/vendor
root=$PWD
cd .build/engine
curl -fsSL 'https://npm.jsr.io/~/11/@jsr/n1xx1__ocgcore-wasm/0.1.6.tgz' -o core.tgz
echo '09834256bcb627bf62b1a80db1fbefcc831a6679b4a0a3f4f6d1d4a7a86268fe  core.tgz' | shasum -a 256 -c -
tar -xzf core.tgz
# Keep the synchronous build with inline WASM. No JSPI or network dependency.
sed -E 's@import\("\./ocgcore\.jspi-[A-Z0-9]+\.js"\)@Promise.reject(new Error("JSPI build omitted"))@g' package/dist/index.js > package/dist/sync.js
npx --yes esbuild@0.25.12 package/dist/sync.js --bundle --minify --format=iife --global-name=EDO --target=safari17 --outfile="$root/docs/vendor/core.js" --banner:js='/* ocgcore-wasm 0.1.6 (MIT), YGOPro core (AGPL-3.0-or-later). See NOTICE.txt and COPYING. */'
