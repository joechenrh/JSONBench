#!/bin/bash
set -uo pipefail
source "$(dirname "$0")/_conn.sh"
tidb_sql "" -e "DROP DATABASE IF EXISTS \`$1\`;"
