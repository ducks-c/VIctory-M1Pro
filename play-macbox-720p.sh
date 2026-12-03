#!/bin/sh
# 16 GB Apple M1 Pro native Metal launcher for macbox-gdk (--console series-s, 720p output).
# Uses MACBOX_TEXTURE_MAX_DIM (mip_bias) to keep Metal residency < 11.8 GiB working set,
# Apple10 0x697 IR converter flags (M1 texture sampling fix), command-queue GPU error
# recovery, MACBOX_BVH_BUILDER=0 + MACBOX_BVH_MISS=1, and MetalFX bilinear upscaler
# (avoids Issue #2 temporal watchdog hang).
#
# Usage:
#   ./play-macbox-720p.sh --warm                  # warm DXIL shader cache (~35-60s)
#   ./play-macbox-720p.sh [extra gdk-run args]    # launch the game
set -e

. "/Users/daksh/Downloads/Games/Grand Theft Auto VI/env.sh"

d() { eval "[ -n \"\${$1+x}\" ]" || export "$1=$2"; }
winpath() {
    case "$1" in
        /*) printf 'Z:%s' "$1" | tr '/' '\\' ;;
        *)  printf '%s' "$1" ;;
    esac
}

MACBOX_BIN="$FLEET_CACHE/target-macbox/x86_64-pc-windows-gnullvm/release/gdk-run.exe"
BRIDGE="$FLEET_CACHE/target-macbox/metal-bridge"
STUB="$BRIDGE/x86_64-windows/macbox_metal.dll"
WINE_CX="$FLEET_CACHE/target/wine-cx/bin/wine"
WINE_LIB="$FLEET_CACHE/target/wine-cx/lib"

d MACBOX_GAME_MODE 1
d WINE "$WINE_CX"
d WINESERVER "$FLEET_CACHE/target/wine-cx/bin/wineserver"
d WINEPREFIX "$FLEET_CACHE/target/wineprefix-play"
d WINEDEBUG -all
d WINEMSYNC 1
export ROSETTA_ADVERTISE_AVX=1
export WINEDLLOVERRIDES="mscoree,mshtml=;winedbg.exe=d;d3d12,d3d12core,dxgi=b${WINEDLLOVERRIDES:+;$WINEDLLOVERRIDES}"
export WINEDLLPATH="$BRIDGE${WINEDLLPATH:+:$WINEDLLPATH}"

# Native Metal backend + Apple10 0x697 M1 fix + separate v2 cache
d MACBOX_GPU metal
d MACBOX_METAL_DLL "$(winpath "$STUB")"
d MACBOX_MSC_LIB "$WINE_LIB/external/D3DMetal.framework/Versions/A/Resources/libmetalirconverter.dylib"
d MACBOX_CACHE_DIR "$VICTORY_PROJECT_DIR/macbox-game-cache"
d MACBOX_METAL_CACHE "$VICTORY_PROJECT_DIR/macbox-game-cache/metal-cache"
mkdir -p "$MACBOX_CACHE_DIR" "$MACBOX_METAL_CACHE"

# 16 GB M1 Pro safety & residency budget
d MACBOX_METAL_FAST_IR 0
d MACBOX_BVH_BUILDER 0
d MACBOX_BVH_MISS 1
d MACBOX_WRAP_GPU_ONLY 1
d MACBOX_TEXTURE_MAX_DIM 128
d MACBOX_GPU_BUDGET_MB 512
d MACBOX_FIDELITYFX_METALFX bilinear
d MACBOX_PRESENT_MAX 1280x720
d MACBOX_PRESENT_COMPOSITE 1
d MACBOX_METAL_STATS 1
d MACBOX_STEP_OVER pool

# Core Apple Silicon / RDNA2 wave64-to-SIMD32 / DirectStorage compatibility defaults
d MACBOX_FAULT_TRACKING 1
d MACBOX_VETTED_PAGES 1
d MACBOX_OPENED_FAULTS 1
d MACBOX_WATCH_RUNS 1
d MACBOX_NMT_COPIES locks
d MACBOX_ALIAS_BUFFERS 1
d MACBOX_COPY_ORDER split
d MACBOX_DSTORAGE_ORDER 1
d MACBOX_DSTORAGE_WORKERS 6
d MACBOX_DSTORAGE_OPTIONS 1
d MACBOX_SCREEN_PASS_WAIT 15
d MACBOX_HALVES_LOCAL 1
d MACBOX_HALVES_SHARED_LDS 1
d MACBOX_HALVES_EXCHANGE 1
d MACBOX_HALVES_WALK 1
d MACBOX_HALVES_LDS_ROUNDS 1
d MACBOX_HALVES_WHOLE_WAVE 1
d MACBOX_HALVES_FAST_FIRST 1
d MACBOX_UAV_SIZE_LEVEL0 1
d MACBOX_CODE_TABLE_LOADS 1
d MACBOX_SHADER_CLEAN 1
d MACBOX_FAST_MATH 1
d MACBOX_FAST_FLUSH 1
d MACBOX_DESCRIPTOR_AS_DATA 1
d MACBOX_SHADER_OPT 64
d MACBOX_QUAD_SWAP 1
d MACBOX_DISPATCH_CLAMPS 1
d MACBOX_BATCH_CLAMPS 1
d MACBOX_METAL_BC_CASTS 1
d MACBOX_NULL_PAGE 1
d MACBOX_PLACED_TWIN 1
d MACBOX_VIEW_INLINE all
d MACBOX_INPUT_LATCH 1

if [ -f "$VICTORY_PROJECT_DIR/wide-sites.txt" ]; then
    d MACBOX_PATCH_WIDE "$VICTORY_PROJECT_DIR/wide-sites.txt"
fi
if [ -f "$VICTORY_PROJECT_DIR/macbox-720p-patches.txt" ]; then
    d MACBOX_PATCH_BYTES "$VICTORY_PROJECT_DIR/macbox-720p-patches.txt"
fi

# Scripted menu Enter presses (starts menu -> world unattended)
d MACBOX_KEYS "20:Enter,30:Enter,40:Enter"

# Convert POSIX /... paths for PE env vars
for var in MACBOX_CACHE_DIR MACBOX_DATA_DIR MACBOX_PATCH_WIDE MACBOX_PATCH_BYTES MACBOX_CAPTURE; do
    eval "val=\${$var:-}"
    if [ -n "$val" ]; then
        export "$var=$(winpath "$val")"
    fi
done

if [ "${1:-}" = "--warm" ]; then
    shift
    exec "$WINE_CX" "$MACBOX_BIN" translate --cache \
        "$(winpath "/Users/daksh/Documents/Grand Theft Auto VI/XBOX")" "$@"
fi

# Launch via Game Mode .app wrapper when enabled
if [ "$MACBOX_GAME_MODE" != "0" ] && [ -x "$VICTORY_PROJECT_DIR/GTA VI (VIctory).app/Contents/Resources/wine-open.sh" ]; then
    export WINE="$VICTORY_PROJECT_DIR/GTA VI (VIctory).app/Contents/Resources/wine-open.sh"
fi

(sysctl vm.swapusage && memory_pressure | tail -n 1) || true

exec "$WINE" "$MACBOX_BIN" run --execute --console series-s \
    "$(winpath "/Users/daksh/Documents/Grand Theft Auto VI/XBOX/game_scarlett_master.exe")" "$@"
