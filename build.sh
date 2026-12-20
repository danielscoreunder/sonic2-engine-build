#!/bin/bash
# Builds rsdkv4.js / rsdkv4.wasm with multiplayer support.
#   ./build.sh                 (needs emcc/em++ on PATH, git, python3)
# Optional env: REV=3 (engine revision, use 2 for older 2013 data), JOBS=8, WORK=/path/to/workdir
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
REV="${REV:-3}"
JOBS="${JOBS:-$(nproc)}"
WORK="${WORK:-$HERE/_build}"
UPSTREAM_COMMIT="af95198f93951cc217b43923196e5750667ec1c7"   # the RSDKv4-Decompilation commit web-port.patch is made against

mkdir -p "$WORK"
if [ ! -d "$WORK/v4/.git" ]; then
  git clone https://github.com/RSDKModding/RSDKv4-Decompilation "$WORK/v4"
  git -C "$WORK/v4" checkout -q "$UPSTREAM_COMMIT"
  git -C "$WORK/v4" submodule update --init dependencies/all/stb-image dependencies/all/tinyxml2
  # the web port was developed against these newer submodule revisions
  git -C "$WORK/v4/dependencies/all/stb-image" fetch -q origin 21866938dc8288aec83f31bb02e655a0d3847cd7 && git -C "$WORK/v4/dependencies/all/stb-image" checkout -q 21866938dc8288aec83f31bb02e655a0d3847cd7
  git -C "$WORK/v4/dependencies/all/tinyxml2" fetch -q origin 8224e427b655b83dae5e2298f1e6919523a78737 && git -C "$WORK/v4/dependencies/all/tinyxml2" checkout -q 8224e427b655b83dae5e2298f1e6919523a78737
  git -C "$WORK/v4" apply "$HERE/web-port.patch"
  python3 "$HERE/patch_achievements.py" "$WORK/v4"   # Achievements button opens the engine's own screen instead of "Unable to Connect"
fi
V4="$WORK/v4"
OUT="$WORK/obj/r$REV"; mkdir -p "$OUT" "$WORK/out"
NAME=rsdkv4; [ "$REV" != "3" ] && NAME="rsdkv4-r$REV"   # REV=3 -> rsdkv4.js (newer, Origins data), REV=2 -> rsdkv4-r2.js (older 2013 data)

cd "$V4"
SRC=$(grep -o 'dependencies/all/tinyxml2/tinyxml2.cpp\|RSDKv4/[A-Za-z0-9/]*\.cpp' CMakeLists.txt | sort -u)
printf '%s\n' $SRC | xargs -P "$JOBS" -I{} "$HERE/cc.sh" "$V4" "$OUT" "$REV" {}
mkdir -p "$OUT/RSDKv4"
emcc -DRSDK_REVISION=$REV -DRETRO_USE_NETWORKING=1 -I"$V4/RSDKv4" -O2 -sUSE_SDL=2 -w -c "$V4/RSDKv4/fcaseopen.c" -o "$OUT/RSDKv4/fcaseopen.o"

em++ $(find "$OUT" -name '*.o') -O2 -sUSE_SDL=2 -sUSE_OGG=1 -sUSE_VORBIS=1 -lidbfs.js \
  --js-library "$HERE/netplay_lib.js" \
  -sLEGACY_GL_EMULATION=1 -sMIN_WEBGL_VERSION=1 -sMAX_WEBGL_VERSION=1 -sALLOW_MEMORY_GROWTH=1 -sINITIAL_MEMORY=134217728 \
  -sMODULARIZE=1 -sEXPORT_NAME=createRSDK -sINVOKE_RUN=0 -sEXIT_RUNTIME=0 -sFORCE_FILESYSTEM=1 -sENVIRONMENT=web \
  -sEXPORTED_RUNTIME_METHODS=FS,IDBFS,callMain -sEXPORTED_FUNCTIONS=_main,_RSDKFrameCount,_RSDKGameRect,_RSDKSetMobile \
  -sASSERTIONS=0 -sSTACK_SIZE=2097152 -o "$WORK/out/$NAME.js"
ls -la "$WORK/out"
echo "Copy $WORK/out/$NAME.js and $NAME.wasm next to index.html."
