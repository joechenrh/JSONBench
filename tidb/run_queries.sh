#!/bin/bash
# Usage: run_queries.sh <DB_NAME>
# Emits "Time: <ms> ms" lines so benchmark.sh can parse them the same way the
# other arms do.
set -uo pipefail
source "$(dirname "$0")/_conn.sh"
DB_NAME="$1"
TRIES="${TRIES:-3}"

while read -r query; do
    [[ -z "$query" ]] && continue
    echo "Running query: $query"
    for _ in $(seq 1 "$TRIES"); do
        # There is no portable way to drop caches on a remote cluster, so this
        # measures warm-cluster latency. Set TIDB_DROP_CACHES=1 only when the
        # cluster is local and you have sudo.
        if [[ "${TIDB_DROP_CACHES:-0}" == "1" ]]; then
            sync; echo 3 | sudo tee /proc/sys/vm/drop_caches >/dev/null
        fi
        start=$(date +%s%N)
        tidb_sql "$DB_NAME" -N -B -e "$query" > /dev/null
        end=$(date +%s%N)
        awk -v ns="$((end - start))" 'BEGIN { printf "Time: %.3f ms\n", ns / 1000000 }'
    done
done < "$(dirname "$0")/queries.sql"
