#!/bin/bash
# Connection settings. Point these at an existing cluster, or leave them at the
# defaults and let install.sh start a local tiup playground.
TIDB_HOST="${TIDB_HOST:-127.0.0.1}"
TIDB_PORT="${TIDB_PORT:-4000}"
TIDB_USER="${TIDB_USER:-root}"
TIDB_PASSWORD="${TIDB_PASSWORD:-}"
TIDB_SSL_CA="${TIDB_SSL_CA:-}"

# Where the two prepared encodings live. See README.md.
BLUESKY_RAW_URI="${BLUESKY_RAW_URI:-}"
BLUESKY_ESCAPED_URI="${BLUESKY_ESCAPED_URI:-}"
# raw exercises only the JSON parser; escaped also exercises the CSV unescape path.
ARM="${ARM:-raw}"

mysql_args=(-h "$TIDB_HOST" -P "$TIDB_PORT" -u "$TIDB_USER" --local-infile=1)
[[ -n "$TIDB_PASSWORD" ]] && mysql_args+=(-p"$TIDB_PASSWORD")
[[ -n "$TIDB_SSL_CA" ]] && mysql_args+=(--ssl-mode=VERIFY_IDENTITY --ssl-ca="$TIDB_SSL_CA")

# tidb_sql <database|""> [extra mysql args...]  — reads SQL from stdin or -e
tidb_sql() {
    local db="$1"; shift
    local args=("${mysql_args[@]}")
    [[ -n "$db" ]] && args+=(-D "$db")
    mysql "${args[@]}" "$@"
}

# tidb_scalar <database> <sql>  — one value, no header, no formatting
tidb_scalar() {
    local db="$1"; shift
    tidb_sql "$db" -N -B -e "$1"
}
