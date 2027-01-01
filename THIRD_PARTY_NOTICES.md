# Third-party notices

Gridlock's original work is covered by the [MIT License](LICENSE). The following components retain their own terms. The release builder also assembles this index and the complete local texts in `LICENSES.txt`.

## Engine and distribution templates

**Godot Engine 4.7.2 stable** · [MIT license](assets/GODOT_LICENSE.txt) · [Authors](licenses/Godot-Authors.txt) · [Source](https://github.com/godotengine/godot/tree/4.7.2-stable)

Copyright (c) 2014-present Godot Engine contributors.
Copyright (c) 2007-2014 Juan Linietsky, Ariel Manzur.

The [Godot copyright and license inventory](assets/GODOT_COPYRIGHT.txt) is part of these notices. It contains the upstream file-by-file notices, copyright credits and license texts for bundled libraries, shaders, fonts and data. The full inventory covers more platforms than any one export. It includes AccessKit, ANGLE, Brotli, FreeType, HarfBuzz, ICU, libpng, mbed TLS, Metal headers, SPIRV-Cross, Vulkan, WebP, zlib, Zstandard and the engine's fallback fonts. Portions of this software are copyright © 1996–2025 The FreeType Project (www.freetype.org). All rights reserved. Mozilla Contributors' [CA certificate bundle source](https://github.com/godotengine/godot/blob/4.7.2-stable/thirdparty/certs/ca-bundle.crt) is available under MPL 2.0.

Additional distribution components follow the [Godot release build scripts](https://github.com/godotengine/godot-build-scripts/blob/213defbbd3bf585d1749de056370915847f9aec7/build.sh) and [web toolchain](https://github.com/godotengine/build-containers/blob/ee54735934f035128f0f02bd528a50418b9260ad/Dockerfile.web).

- **Apple exports** include [MoltenVK 1.4.1](https://github.com/KhronosGroup/MoltenVK/tree/v1.4.1), copyright (c) 2015–2025 The Brenwill Workshop Ltd., under [Apache 2.0](licenses/MoltenVK.txt). The Godot inventory includes SPIRV-Cross and Vulkan notices. The macOS template also uses [ANGLE chromium/7578](https://github.com/godotengine/godot-angle-static/releases/tag/chromium%2F7578) and [AccessKit C 0.22.3](https://github.com/godotengine/godot-accesskit-c-static/releases/tag/0.22.3).
- **Mac accessibility and Rust** — [Additional notices](licenses/AccessKit-Rust.txt) include the Chromium-derived code, AccessKit, Objective-C bindings and Rust runtime dependencies. The supplement uses the MIT option where available and includes foldhash's zlib text. It draws on the pinned [AccessKit C](https://github.com/AccessKit/accesskit-c/blob/826d672661f9453c8b269ab3946dbcbae6300555/Cargo.lock) and [Rust library](https://github.com/rust-lang/rust/blob/2d8144b7880597b6e6d3dfd63a9a9efae3f533d3/library/Cargo.lock) lockfiles. Optional bindings are included conservatively. See the [objc2 authors' note on Apple SDK terms](https://github.com/madsmtm/objc2/blob/8d214f5477365ffcbcbb7de058c86ed9a518efb7/LICENSE.md) before redistributing SDK-derived bindings separately.
- **Web exports** use the Emscripten runtime and Godot JavaScript and audio worklets. [Emscripten](licenses/Emscripten.txt) is copyright (c) 2010–2014 Emscripten authors, dual MIT and University of Illinois/NCSA, including the Node.js path code notice. The [musl C library](licenses/musl.txt) is copyright © 2005–2020 Rich Felker et al. See the full source credits and exceptions in that file. LLVM runtime notices for [libc++](licenses/libcxx.txt), [libc++abi](licenses/libcxxabi.txt) and [compiler-rt](licenses/compiler-rt.txt) include Apache 2.0 with LLVM exceptions. The reference toolchain is Emscripten 6.0.1.

## Fonts, map and media

- **Nunito Bold and Black 3.602** in `assets/` are copyright 2014 The Nunito Project Authors (https://github.com/googlefonts/nunito). Both fonts and the separate web loading font use the [SIL Open Font License 1.1](assets/Nunito-OFL.txt). Preserve the notice when redistributing the font files.
- **Made with Natural Earth.** The offshore and land mask in `assets/ui/world.png` was rasterized by Gridlock from the Atlas Natural Earth 5.1.2 snapshot. [Natural Earth map data are public domain](https://www.naturalearthdata.com/about/terms-of-use/). No Atlas code or GeoJSON is shipped. Confirm the input snapshot's provenance and any additional layers before regenerating the mask.
- **Project media.** The taxi icon and favicons, block-letter SVG, procedural cities, shaders, synthesized WAV cues and gameplay captures are project assets. No external icon pack, stock soundtrack or third-party 3D asset library was identified. Research links in the design notes credit references. Names, landmarks and trademarks remain subject to their respective rights.

## Optional live conditions

Weather data by [Open-Meteo](https://open-meteo.com/), under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Gridlock converts model weather codes and solar times into lighting and weather presets for the selected destination. The game includes no forecast database. The [free API terms](https://open-meteo.com/en/terms) separately restrict access to non-commercial use within rate limits. A commercial distribution needs an appropriate service arrangement or must disable Live. Never put a paid key into the game.

## Development only

The export scripts use Python's standard library. [Pillow](https://github.com/python-pillow/Pillow/blob/main/LICENSE) is optional for regenerating the map. The local browser benchmark uses [Node.js](https://github.com/nodejs/node/blob/main/LICENSE), [Playwright](https://github.com/microsoft/playwright/blob/main/LICENSE), Chrome and WebKit. GitHub Actions, the Godot editor, Xcode, SDKs and test tools are build or development infrastructure. Gridlock does not redistribute those installations or their development dependency trees.
