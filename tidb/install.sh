#!/bin/bash
# With TIDB_HOST set this only checks that the cluster is reachable. Without it,
# a local tiup playground is started.
set -uo pipefail
source "$(dirname "$0")/_conn.sh"
if [[ "$TIDB_HOST" != "127.0.0.1" || -n "${TIDB_EXTERNAL:-}" ]]; then
    echo "Using the existing cluster at $TIDB_HOST:$TIDB_PORT"
    tidb_scalar "" "SELECT VERSION();" || { echo "Cannot reach the cluster"; exit 1; }
    exit 0
fi
command -v tiup >/dev/null || curl --proto '=https' --tlsv1.2 -sSf https://tiup-mirrors.pingcap.com/install.sh | sh
export PATH="$HOME/.tiup/bin:$PATH"
nohup tiup playground --tag jsonbench --db 1 --kv 1 --pd 1 --tiflash 0 > playground.log 2>&1 &
for _ in $(seq 1 60); do
    tidb_scalar "" "SELECT 1;" >/dev/null 2>&1 && { echo "playground is up"; exit 0; }
    sleep 5
done
echo "playground did not come up in time"; exit 1
