#!/bin/sh
# Tuned for Apple M1 Pro (16 GB unified RAM) running Xbox Series S profile
# (--console series-s) at 1920x1080 (Run 25 verified configuration).
#
# Usage:
#   VICTORY_GAME_EXE="/path/to/game_scarlett_master.exe" ./tools/macos/play-m1pro-16gb.sh --warm
#   VICTORY_GAME_EXE="/path/to/game_scarlett_master.exe" ./tools/macos/play-m1pro-16gb.sh --warm-all
#   VICTORY_GAME_EXE="/path/to/game_scarlett_master.exe" ./tools/macos/play-m1pro-16gb.sh [extra victory args]
#   ./tools/macos/play-m1pro-16gb.sh /path/to/game_scarlett_master.exe [extra victory args]
#   VICTORY_SKIP_BINK=1 ./tools/macos/play-m1pro-16gb.sh ...   # skip non-looping Bink movies (default: 0)
set -e

REPO_ROOT="$(cd "$(dirname "$0")/../.." && pwd)"

d() { eval "[ -n \"\${$1+x}\" ]" || export "$1=$2"; }

if [ -z "${VICTORY_GAME_EXE:-}" ]; then
    if [ -n "${1:-}" ] && [ "${1#-}" = "$1" ]; then
        VICTORY_GAME_EXE="$1"
        shift
    else
        echo "Usage: VICTORY_GAME_EXE=/path/to/game_scarlett_master.exe $0 [extra victory args]" >&2
        echo "   or: $0 /path/to/game_scarlett_master.exe [extra victory args]" >&2
        exit 1
    fi
fi

# Display & visuals (0.00% crushed blacks, Plane 0 + Plane 1 UI, crisp cutscene bars)
d VICTORY_OUTPUT 1920x1080
d VICTORY_RENDER_SCALE 0.5
d VICTORY_AMBIENT_FLOOR 0.45
d VICTORY_AMBIENT_SKY 0.36,0.01,0.4
d VICTORY_METAL_BC_CASTS 1
d VICTORY_ALPHA_LIGHT 0
d VICTORY_NO_DEPTH_WRITE edc1cad8ffb79bc9
d VICTORY_EXPOSURE_REALTIME 1
# Restore indirect diffuse/in-scattering (731a39171b568298), GPU heap defrag (02384a60fda6f2d0),
# and the fixed far-reflection pass (6d7fe7745ab9c6d8, fixed by VICTORY_HALVES_WHOLE_WAVE=1).
d VICTORY_SKIP_PIPELINES ''
# Skip no-BVH ray resolve (591 zero-group indirect dispatches/frame when BVH is held back),
# screen-probe ray activate, shadow rays, BVH mesh skinning & CopyForBVH vertex copies
d VICTORY_RAY_SKIP resolve,activate,shadow,skin,bvh_copy
# Plane 0 (3D scene) CAS sharpening & dynamic anisotropy cap (UI overlay stays crisp native)
d VICTORY_SHARPEN 0.55
d VICTORY_MAX_ANISO 4

# 16 GB unified memory: keep ALIAS_BUFFERS=0 (GTA VI's hot shader-written arenas are 258-1277 MB,
# too large to wire on 16 GB; smaller aliases corrupted textures & added +1 GB swap with 0 aliased writes),
# macOS kern.memorystatus_level copy release, real-pressure texture eviction, and empty texture heap trimming
d VICTORY_ALIAS_BUFFERS 0
d VICTORY_VIEW_INLINE all
d VICTORY_GPU_BUDGET_MB 5500
d VICTORY_RAM_LOW 0.08
d VICTORY_RAM_FREE 0.12
d VICTORY_RELEASE_COPIES host:3.0:4.0
d VICTORY_EVICT_EVERY 30
d VICTORY_PLACED_NORMAL 1
d VICTORY_DSTORAGE_RAM_ACCOUNTING 1
d VICTORY_SMALL_LOOSE_WINDOWS 1
d VICTORY_EVICT_HEAP_UAV 1
d VICTORY_SPILL_SHADERS 1
d VICTORY_STEP_OVER pool
d VICTORY_WC_NO_BACK 1
d VICTORY_WC_NO_BACK_MIN_KB 1024
d VICTORY_PRELUDE_POOL 1
d VICTORY_TEXTURE_MAX_DIM 512
d VICTORY_TEXTURE_MAX_DIM_AUX 256
# Keep BC mip cap deterministic (dynamic pressure halving caused 512x512 character/tattoo CopyTextureRegion mismatches)
d VICTORY_TEXTURE_PRESSURE_CAP 0
d VICTORY_NO_HANG_WATCHDOG 1

# Wine Mach semaphore sync instead of wineserver IPC (WINEMSYNC=0 to disable)
d WINEMSYNC 1
# Use the Windows system allocator (mimalloc broke indoor ceiling/room lighting across Runs 27-29;
# system allocator verified bright in Runs 25, 26, and Probe-29a and cuts swap by ~250 MB on 16 GB)
d VICTORY_ALLOC system

# CPU prep, multi-core heap sync & texture workers, barrier coalescing, guard/copy-back & single-flight overlap
d VICTORY_HEAP_SYNC_THREADS 6
d VICTORY_TEXTURE_WORKERS 6
d VICTORY_SLOT_STEPS batch
d VICTORY_HEAP_SYNC_FAST 1
d VICTORY_TABLE_MEMO 1
d VICTORY_LIST_FAST 1
d VICTORY_NMT_COPIES 1
d VICTORY_FLUSH_OVERLAPPING 1
d VICTORY_DISPATCH_BATCH 1
d VICTORY_JOIN_BARRIERS 1
d VICTORY_WIDENED_IN_PLACE 1
d VICTORY_SNAPSHOT_SPANS 1
d VICTORY_COPY_BACK_SPANS 1
d VICTORY_VETTED_PAGES 1
d VICTORY_OPENED_FAULTS 1
d VICTORY_TEXTURE_READ_COALESCE 1
d VICTORY_FLIGHTS 1
d VICTORY_FLIGHTS_WITH uploads2
d VICTORY_FLIGHTS_FOOTPRINT fast
d VICTORY_LANDER 0
d VICTORY_DSTORAGE_ORDER 1

# Exact Apple-GPU shader speedups (shader-cache-keyed; re-warm with --warm or --warm-all after changing)
d VICTORY_F16_HOST 1
d VICTORY_READ_MARKS host
d VICTORY_ATOMIC_UMAX 1
d VICTORY_ATOMIC_RACY 1
d VICTORY_FAST_MATH 1
d VICTORY_FAST_FLUSH 1
d VICTORY_HALVES_FAST_FIRST 1
d VICTORY_QUAD_SWAP 1
d VICTORY_SHADER_CLEAN 1

# Safe macOS / GPU protections
d VICTORY_FREE_LOCKS 1
d VICTORY_TWIN_CLEAR_SKIP 1
d VICTORY_WIDENED_COPY_SOURCE 1

# Split 256-bit stores into 128-bit halves so Rosetta fault tracking does not hit EmulateForward crashes.
if [ -z "${VICTORY_PATCH_WIDE+x}" ] && [ -f "$REPO_ROOT/wide-sites.txt" ]; then
    export VICTORY_PATCH_WIDE="$REPO_ROOT/wide-sites.txt"
fi

# Intro/logo Bink skip toggle (VICTORY_SKIP_BINK=1 skips non-looping videos; =all skips menu loops too)
d VICTORY_SKIP_BINK 0

# Auto-advance start screens cleanly; stops automatically before the world loads.
d VICTORY_KEYS "menu:Enter"

# CLI shader warm-up modes (`--warm` for all shaders; `--warm-all` for shaders + all 27k Metal pipelines)
if [ "${1:-}" = "--warm" ] || [ "${1:-}" = "--prewarm" ] || [ "${1:-}" = "--warm-all" ]; then
    mode="$1"; shift
    d VICTORY_HALVES_LOCAL 1
    d VICTORY_HALVES_SHARED_LDS 1
    d VICTORY_HALVES_EXCHANGE 1
    d VICTORY_HALVES_WALK 1
    d VICTORY_HALVES_WHOLE_WAVE 1
    d VICTORY_HALVES_WHOLE_WAVE_LDS 03e3e26783a5799b,fd8393c7f4e0e3da,7168dd781ca7efb9,d2b169b82f67ec5b,edb8e66237fc38e6,049459e0c78e0d50,11276d0c8bbe180a
    d VICTORY_HALVES_LDS_ROUNDS 1
    d VICTORY_SHADER_OPT 64
    d VICTORY_UAV_SIZE_LEVEL0 07f451a14b13fecb
    d VICTORY_DESCRIPTOR_AS_DATA 1
    d VICTORY_AMBIENT estimate
    d VICTORY_AMBIENT_REFLECT_FLOOR 0.15
    if [ "$mode" = "--warm-all" ]; then
        exec "$REPO_ROOT/tools/macos/victory.sh" translate --cache --pipelines \
            "$(dirname "$VICTORY_GAME_EXE")" "$@"
    fi
    exec "$REPO_ROOT/tools/macos/victory.sh" translate --cache \
        "$(dirname "$VICTORY_GAME_EXE")" "$@"
fi

(sysctl vm.swapusage && memory_pressure | tail -n 1) || true

exec "$REPO_ROOT/tools/macos/play-main-mac.sh" \
    "$VICTORY_GAME_EXE" \
    --console series-s "$@"
