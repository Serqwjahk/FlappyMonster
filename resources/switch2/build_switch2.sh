#!/bin/bash
# LÖVE (love-nx 11.5-nx1) for the Switch 2 with libounce (kaiHEN homebrew). Same steps as build.sh, with libounce's
# switch2vars.sh and CMake toolchain: -lnx links libounce, EGL/GL come from OunceVK (Mesa NVK + Zink), the rest of the
# portlibs are devkitPro's Switch ones. Run it inside the ounce-devkit image:
#   podman run --rm -v "$PWD:/w" -w /w ounce-devkit ./build_switch2.sh
set -eo pipefail
ROOT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
BUILD_DIR="$ROOT_DIR/build-switch2"; DIST_DIR="$ROOT_DIR/dist-switch2"
JOBS="${JOBS:-4}"
source "$DEVKITPRO/switch2vars.sh"
CFLAGS="$CFLAGS $CPPFLAGS -g -I$DEVKITPRO/portlibs/switch/include/freetype2 -I$DEVKITPRO/portlibs/switch/include/SDL2"
export SDL2DIR="$DEVKITPRO/portlibs/switch"
TOOL_PREFIX=aarch64-none-elf-

echo "** luajit **"
mkdir -p "$BUILD_DIR/luajit"; cp -auf "$ROOT_DIR/repo/luajit/." "$BUILD_DIR/luajit"
make -C "$BUILD_DIR/luajit/src" -j$JOBS libluajit.a \
	CROSS="$TOOL_PREFIX" CFLAGS="" LDFLAGS="" LIBS="" TARGET_SYS="SWITCH" BUILDMODE="static" \
	XCFLAGS="-DLJ_TARGET_CONSOLE=1 -DLUAJIT_DISABLE_JIT -DLUAJIT_USE_SYSMALLOC" \
	TARGET_CFLAGS="$CFLAGS" TARGET_LDFLAGS="$LDFLAGS" TARGET_LIBS="$LIBS"

echo "** LÖVE **"
mkdir -p "$BUILD_DIR/love"; cd "$BUILD_DIR/love"
P1="$DEVKITPRO/portlibs/switch/lib"
cmake -G"Unix Makefiles" -DCMAKE_TOOLCHAIN_FILE="$DEVKITPRO/libounce/cmake/Switch2.cmake" -DCMAKE_BUILD_TYPE=Release \
	-DCMAKE_C_FLAGS="$CFLAGS" -DCMAKE_CXX_FLAGS="$CFLAGS" \
	-DPHYSFS_LIBRARY="$P1/libphysfs.a" -DOPENAL_LIBRARY="$P1/libopenal.a" \
	-DFREETYPE_LIBRARY="$P1/libfreetype.a;$P1/libharfbuzz.a" \
	-DLUAJIT_LIBRARY="$BUILD_DIR/luajit/src/libluajit.a" -DLUAJIT_INCLUDE_DIR="$ROOT_DIR/repo/luajit/src" \
	"$ROOT_DIR/repo/love"
make -j$JOBS

echo "** NRO **"
mkdir -p "$DIST_DIR"
cp -vf "$BUILD_DIR/love/love.elf" "$DIST_DIR/love.elf"
"$DEVKITPRO/tools/bin/nacptool" --create "LÖVE (Switch 2)" "LÖVE team; port by p-sam; Switch 2 build" "11.5-nx1-s2" "$DIST_DIR/love.nacp"
"$DEVKITPRO/tools/bin/elf2nro" "$DIST_DIR/love.elf" "$DIST_DIR/love.nro" --icon="$ROOT_DIR/icon.jpg" --nacp="$DIST_DIR/love.nacp"
echo "Built $DIST_DIR/love.nro"
