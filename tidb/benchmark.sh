#!/bin/bash
# Usage: benchmark.sh <DB_NAME> [RESULT_FILE]
set -uo pipefail
DB_NAME="$1"; RESULT_FILE="${2:-}"
QUERY_LOG_FILE="_query_log_${DB_NAME}.txt"
echo "Running queries on database: $DB_NAME"
"$(dirname "$0")/run_queries.sh" "$DB_NAME" 2>&1 | tee "$QUERY_LOG_FILE"
RESULT=$(grep -oE 'Time: [0-9]+\.[0-9]+ ms' "$QUERY_LOG_FILE" | sed -E 's/Time: ([0-9]+\.[0-9]+) ms/\1/' | \
    awk '{ if (i % 3 == 0) { printf "[" }; printf $1 / 1000; if (i % 3 != 2) { printf "," } else { print "]," }; ++i; }')
if [[ -n "$RESULT_FILE" ]]; then
    echo "$RESULT" > "$RESULT_FILE"; echo "Result written to $RESULT_FILE"
else
    echo "$RESULT"
fi
