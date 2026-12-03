#!/bin/sh
# Tuned for Apple M1 Pro (16 GB unified RAM) running Xbox Series S profile
# (--console series-s) at 1920x1080 (Run 25 verified configuration).
#
# Usage:
#   ./play-m1pro-16gb.sh --warm                  # warm all 25,985 shaders via CLI (~3 min)
#   ./play-m1pro-16gb.sh --warm-all              # warm shaders + prebuild all 27k Metal pipelines
#   ./play-m1pro-16gb.sh [extra victory args]    # launch the game
#   ./play-m1pro-16gb.sh > game-last.log 2>&1    # save full run log
#
# Optional overrides (any env var set before running overrides the defaults):
#   Intro videos:
#     VICTORY_SKIP_BINK=1 ./play-m1pro-16gb.sh               # skip non-looping Bink intro/logo videos (default: 0)
#   Resolution & render scale:
#     VICTORY_OUTPUT=1280x720 ./play-m1pro-16gb.sh
#     VICTORY_RENDER_SCALE=0.667 ./play-m1pro-16gb.sh
#   Relay / prep / barrier A/B overrides:
#     VICTORY_LANDER=0 ./play-m1pro-16gb.sh
#     VICTORY_PREP_FLUSH=0 ./play-m1pro-16gb.sh
#     VICTORY_JOIN_BARRIERS=0 ./play-m1pro-16gb.sh
#     VICTORY_READ_MARKS=host ./play-m1pro-16gb.sh           # opt-in host-computed read marks (re-warms shaders)
#   Shader speedups (in shader cache key; changing re-warms shaders):
#     VICTORY_ATOMIC_RACY=0 ./play-m1pro-16gb.sh
#     VICTORY_FAST_MATH=0 ./play-m1pro-16gb.sh
#     VICTORY_SHADER_CLEAN=0 ./play-m1pro-16gb.sh
#   Disable automatic start-screen Enter (interactive menus):
#     VICTORY_KEYS="" ./play-m1pro-16gb.sh
#   Screenshots:
#     VICTORY_CAPTURE="/path/to/dir" ./play-m1pro-16gb.sh
set -e

. "/Users/daksh/Downloads/Games/Grand Theft Auto VI/env.sh"

d() { eval "[ -n \"\${$1+x}\" ]" || export "$1=$2"; }

d CARGO_TARGET_DIR "$FLEET_CACHE/target"
d VICTORY_CACHE_DIR "$VICTORY_PROJECT_DIR/victory-game-cache"
d VICTORY_GAME_MODE 1
d WINE "$FLEET_CACHE/target/wine-cx/bin/wine"
d WINEPREFIX "$FLEET_CACHE/target/wineprefix-play"

# Display & visuals (1080p output + 0.5 render scale + CAS sharpening;
# for faster 720p override: VICTORY_OUTPUT=1280x720 VICTORY_PRESENT_MAX=1280x720 ./play-m1pro-16gb.sh)
d VICTORY_OUTPUT 1920x1080
d VICTORY_PRESENT_MAX 1920x1080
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
d VICTORY_SHARPEN 0.65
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
# Keep dynamic pressure cap on (saves ~2 GB wired RAM/swap on 16 GB; list.rs remaps CopyTextureRegion subresources)
d VICTORY_TEXTURE_PRESSURE_CAP 1
d VICTORY_NO_HANG_WATCHDOG 1

# Wine Mach semaphore sync instead of wineserver IPC (WINEMSYNC=0 to disable)
d WINEMSYNC 1
# Use the Windows system allocator (mimalloc broke indoor ceiling/room lighting across Runs 27-29;
# system allocator verified bright in Runs 25, 26, and Probe-29a and cuts swap by ~250 MB on 16 GB)
d VICTORY_ALLOC system

# CPU prep, barrier coalescing, guard/copy-back, microtile detiling & single-flight overlap
# Note: VICTORY_LANDER=2, VICTORY_PREP_FLUSH/NULLS/GATHER, VICTORY_READ_MARKS=host,
# VICTORY_HEAP_SYNC_THREADS=6, and VICTORY_COALESCE_PIECES regressed on 16 GB and are intentionally left off.
d VICTORY_HEAP_SYNC_THREADS 4
d VICTORY_SLOT_STEPS batch
d VICTORY_HEAP_SYNC_FAST 1
d VICTORY_TABLE_MEMO 1
d VICTORY_LIST_FAST 1
d VICTORY_NMT_COPIES 1
d VICTORY_NMT_TEX micro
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

# Split 256-bit stores into 128-bit halves so Rosetta fault tracking does not hit
# EmulateForward crashes (issue #632). Set VICTORY_PATCH_WIDE=0 to turn off.
if [ -f "$VICTORY_PROJECT_DIR/wide-sites.txt" ]; then
    d VICTORY_PATCH_WIDE "$VICTORY_PROJECT_DIR/wide-sites.txt"
fi

# Intro/logo Bink skip toggle (default: 1 skips non-looping intro videos; 0 plays them; all skips menu loops too)
d VICTORY_SKIP_BINK 1

# Auto-advance start screens cleanly; stops automatically before the world loads.
d VICTORY_KEYS "menu:Enter"

# CLI shader warm-up modes (`--warm` for all shaders; `--warm-all` for shaders + all 27k Metal pipelines)
if [ "${1:-}" = "--warm" ] || [ "${1:-}" = "--prewarm" ] || [ "${1:-}" = "--warm-all" ]; then
    mode="$1"; shift
    # Match every shader-cache-keyed switch set by play-main-mac.sh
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
        exec "$VICTORY_PROJECT_DIR/VIctory-macOS/tools/macos/victory.sh" translate --cache --pipelines \
            "/Users/daksh/Documents/Grand Theft Auto VI/XBOX" "$@"
    fi
    exec "$VICTORY_PROJECT_DIR/VIctory-macOS/tools/macos/victory.sh" translate --cache \
        "/Users/daksh/Documents/Grand Theft Auto VI/XBOX" "$@"
fi

# Launch via LaunchServices (.app bundle with LSSupportsGameMode=true) for normal gameplay so
# macOS gamepolicyd grants IdentifiedGameGrant and activates Game Mode in Full Screen (Ctrl+Cmd+F).
if [ "$VICTORY_GAME_MODE" != "0" ] && [ -x "$VICTORY_PROJECT_DIR/GTA VI (VIctory).app/Contents/Resources/wine-open.sh" ]; then
    export WINE="$VICTORY_PROJECT_DIR/GTA VI (VIctory).app/Contents/Resources/wine-open.sh"
    export WINESERVER="$FLEET_CACHE/target/wine-cx/bin/wineserver"
fi

# Non-blocking pre-launch 16 GB RAM/swap status check
(sysctl vm.swapusage && memory_pressure | tail -n 1) || true

exec "$VICTORY_PROJECT_DIR/VIctory-macOS/tools/macos/play-main-mac.sh" \
    "/Users/daksh/Documents/Grand Theft Auto VI/XBOX/game_scarlett_master.exe" \
    --console series-s "$@"
