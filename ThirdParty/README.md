# The last draw — source and licensing

The separate web puzzle in `docs/` uses the EDOPro core via ocgcore-wasm. Its HTML, styling, JavaScript and embedded puzzle-specific Lua are provided under [AGPL version 3 or later](../docs/vendor/COPYING), without warranty. The Nunito Sans subset has its own [OFL](../docs/vendor/FONT.txt). See [upstream notices](../docs/vendor/NOTICE.txt). The page links back to this public source. No official artwork, packs of card scripts or card database are loaded.

## Reproducing the vendor file

From the repository root run `bash Tools/vendor.sh` with Node, npm, curl, shasum and tar. This verifies the JSR 0.1.6 package, drops the asynchronous JSPI import paths and bundles only the synchronous engine and its inline WebAssembly with esbuild 0.25.12. No engine compilation is needed to run the checked-in game. The original source archives are here to allow independent rebuilds.

* [ocgcore-wasm](https://github.com/n1xx1/ocgcore-wasm/tree/3b7629197de6db83995c7eb8e9073b71919adcda), MIT, in ocgcore-wasm-source.tar.gz.
* [YGOPro core](https://github.com/edo9300/ygopro-core/tree/baa3881d0bae48e9994f915f5c931be53c1ba8ef), AGPL-3.0-or-later, in ygopro-core-source.tar.gz.
* [Lua](https://github.com/lua/lua/tree/6e22fedb74cf0c9b6656e9fce8b7331db847c605), MIT, in lua-source.tar.gz.

For a source build extract the wrapper to an empty directory, the core inside its cpp/ygo and Lua inside cpp/ygo/lua/src, stripping the GitHub archive's leading directory from the latter two. Follow the wrapper's included .github/workflows build file with Emscripten 4.0.9 and its locked pnpm dependencies. To bundle a rebuilt dist, use the sed and esbuild steps from Tools/vendor.sh with the rebuilt dist directory in place of package/dist.

## Scope

This is a single-turn exercise. The engine deals with zones, triggers, legal choices, damage, and victory. Local IDs identify five hand-entered records. The bundled Lua implements only the swap, its position lock, and Rhino's conditional boost. Kinka-byo's optional revival is declined. Other effects, drawing, setting cards and later turns are excluded. The reported trade is scripted, and the alternate trade is hypothetical. The page never evaluates scripts supplied by links or users.
