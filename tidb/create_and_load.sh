#!/bin/bash
# Usage: create_and_load.sh <DB_NAME> <TABLE_NAME> <DDL_FILE> <DATA_DIRECTORY> <NUM_FILES> <SUCCESS_LOG> <ERROR_LOG>
set -uo pipefail
source "$(dirname "$0")/_conn.sh"
DB_NAME="$1"; TABLE_NAME="$2"; DDL_FILE="$3"; DATA_DIRECTORY="$4"; NUM_FILES="$5"
SUCCESS_LOG="$6"; ERROR_LOG="$7"
[[ ! -f "$DDL_FILE" ]] && { echo "Error: DDL file '$DDL_FILE' does not exist."; exit 1; }

echo "Create database"
tidb_sql "" -e "CREATE DATABASE IF NOT EXISTS \`$DB_NAME\`;"
echo "Execute DDL"
tidb_sql "$DB_NAME" < "$DDL_FILE"
echo "Load data"
"$(dirname "$0")/load_data.sh" "$DB_NAME" "$TABLE_NAME" "$DATA_DIRECTORY" "$NUM_FILES" "$SUCCESS_LOG" "$ERROR_LOG"
echo "Analyze the table"
tidb_sql "$DB_NAME" -e "ANALYZE TABLE \`$TABLE_NAME\`;"
