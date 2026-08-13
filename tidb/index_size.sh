#!/bin/bash
set -uo pipefail
source "$(dirname "$0")/_conn.sh"
tidb_scalar "" "SELECT IFNULL(SUM(APPROXIMATE_SIZE),0)*1024*1024 FROM information_schema.TIKV_REGION_STATUS WHERE DB_NAME='$1' AND TABLE_NAME='$2' AND IS_INDEX=1;"
