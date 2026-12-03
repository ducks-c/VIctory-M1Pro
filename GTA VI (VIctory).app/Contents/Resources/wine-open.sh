#!/bin/sh
set -e
APP_DIR="$(cd "$(dirname "$0")/../.." && pwd)"
ENV_FILE="/tmp/victory-gm-env.$$.bin"
OUT_FILE="/tmp/victory-gm-out.$$.log"
: > "$OUT_FILE"
python3 - "$ENV_FILE" << 'PYEOF'
import os, sys
skip = {'_', 'SHLVL', 'PWD', 'OLDPWD', 'WINEDLLPATH'}
with open(sys.argv[1], 'wb') as f:
    for k, v in os.environ.items():
        if k in skip:
            continue
        f.write(f"{k}={v}\0".encode('utf-8', 'surrogateescape'))
PYEOF
tail -n +1 -f "$OUT_FILE" &
TAIL_PID=$!
cleanup() {
    kill "$TAIL_PID" 2>/dev/null || true
    rm -f "$ENV_FILE" "$OUT_FILE"
}
trap cleanup EXIT INT TERM
/usr/bin/open -W -n -a "$APP_DIR" --args "$PWD" "$ENV_FILE" "$OUT_FILE" "$@"
status=$?
sleep 0.2
exit $status
