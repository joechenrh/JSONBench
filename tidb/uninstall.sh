#!/bin/bash
set -uo pipefail
source "$(dirname "$0")/_conn.sh"
if [[ "$TIDB_HOST" != "127.0.0.1" || -n "${TIDB_EXTERNAL:-}" ]]; then
    echo "External cluster, nothing to uninstall"; exit 0
fi
export PATH="$HOME/.tiup/bin:$PATH"
tiup playground destroy --tag jsonbench 2>/dev/null || pkill -f 'tiup-playground' || true
