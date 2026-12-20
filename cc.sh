#!/bin/bash
# compile one source file: cc.sh <V4 dir> <OBJ dir> <REV> <relative/source.cpp>
V4="$1"; OUT="$2"; REV="$3"; src="$4"; obj="$OUT/${src%.cpp}.o"
if [ ! -f "$obj" ] || [ "$V4/$src" -nt "$obj" ] || [ "$V4/RSDKv4/NetworkingWeb.inl" -nt "$obj" ]; then
  mkdir -p "$(dirname "$obj")"
  em++ -DGLEW_ERROR_NO_GLX_DISPLAY=4 -DRSDK_REVISION=$REV -DRETRO_USE_MOD_LOADER=1 -DRETRO_USE_NETWORKING=1 -DRETRO_USING_OPENGL=1 \
       -DRETRO_USE_SDL2=1 -DFORCE_CASE_INSENSITIVE=0 -DRETRO_USE_ORIGINAL_CODE=0 -DRSDK_AUTOBUILD=0 '-DRETRO_DEV_EXTRA="Web"' '-DDECOMP_VERSION="1.3.3"' \
       -I"$V4/RSDKv4" -I"$V4/RSDKv4/NativeObjects" -I"$V4/dependencies/all/stb-image" -I"$V4/dependencies/all/tinyxml2" \
       -O2 -std=c++17 -sUSE_SDL=2 -sUSE_OGG=1 -sUSE_VORBIS=1 -w -c "$V4/$src" -o "$obj" && echo "built $src"
fi
