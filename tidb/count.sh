#!/bin/bash
set -uo pipefail
source "$(dirname "$0")/_conn.sh"
tidb_scalar "$1" "SELECT COUNT(*) FROM \`$2\`;"
