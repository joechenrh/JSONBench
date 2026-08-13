#!/bin/bash
set -uo pipefail
cd "$(dirname "$0")"
source ./_conn.sh

CHOICE="${1:-ask}"
DATA_DIRECTORY="${2:-$HOME/data/bluesky}"
SUCCESS_LOG="${3:-success.log}"
ERROR_LOG="${4:-error.log}"
OUTPUT_PREFIX="${5:-_tidb}"
DDL_FILE="${DDL_FILE:-ddl.sql}"

# Only the local-file path needs the data directory; object storage does not.
if [[ -z "$BLUESKY_RAW_URI$BLUESKY_ESCAPED_URI" && ! -d "$DATA_DIRECTORY" ]]; then
    echo "Error: data directory '$DATA_DIRECTORY' does not exist and no BLUESKY_*_URI is set."
    exit 1
fi

if [ "$CHOICE" = "ask" ]; then
    echo "Select the dataset size to benchmark:"
    echo "1) 1m (default)"; echo "2) 10m"; echo "3) 100m"; echo "4) 1000m"; echo "5) all"
    read -p "Enter the number corresponding to your choice: " CHOICE
fi

./install.sh || exit 1

benchmark() {
    local size=$1
    local db="bluesky_${size}m_${ARM}"
    ./create_and_load.sh "$db" bluesky "$DDL_FILE" "$DATA_DIRECTORY" "$size" "$SUCCESS_LOG" "$ERROR_LOG"
    ./total_size.sh "$db" bluesky | tee "${OUTPUT_PREFIX}_bluesky_${size}m.total_size"
    ./data_size.sh  "$db" bluesky | tee "${OUTPUT_PREFIX}_bluesky_${size}m.data_size"
    ./index_size.sh "$db" bluesky | tee "${OUTPUT_PREFIX}_bluesky_${size}m.index_size"
    ./count.sh      "$db" bluesky | tee "${OUTPUT_PREFIX}_bluesky_${size}m.count"
    ./benchmark.sh  "$db" "${OUTPUT_PREFIX}_bluesky_${size}m.results_runtime"
    ./drop_tables.sh "$db"
}

case $CHOICE in
    2) benchmark 10 ;;
    3) benchmark 100 ;;
    4) benchmark 1000 ;;
    5) benchmark 1; benchmark 10; benchmark 100; benchmark 1000 ;;
    *) benchmark 1 ;;
esac

./uninstall.sh
