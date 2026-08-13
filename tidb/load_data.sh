#!/bin/bash
# Usage: load_data.sh <DB_NAME> <TABLE_NAME> <DATA_DIRECTORY> <NUM_FILES> <SUCCESS_LOG> <ERROR_LOG>
set -uo pipefail
source "$(dirname "$0")/_conn.sh"

DB_NAME="$1"; TABLE_NAME="$2"; DATA_DIRECTORY="$3"; NUM_FILES="$4"
SUCCESS_LOG="$5"; ERROR_LOG="$6"
touch "$SUCCESS_LOG" "$ERROR_LOG"

if [[ "$ARM" == "raw" ]]; then
    URI="$BLUESKY_RAW_URI"
    OPTS="FIELDS_TERMINATED_BY='\b', FIELDS_ENCLOSED_BY='', FIELDS_ESCAPED_BY=''"
    # A line has no raw 0x08, so the whole line lands in one field and the CSV
    # parser's escFlavor stays escapeFlavorNone: no unescaping happens at all.
    LOCAL_FIELDS="FIELDS TERMINATED BY '\b' ENCLOSED BY '' ESCAPED BY ''"
else
    URI="$BLUESKY_ESCAPED_URI"
    OPTS=""
    LOCAL_FIELDS="FIELDS TERMINATED BY ',' ENCLOSED BY '\"' ESCAPED BY '\\\\'"
fi

if [[ -n "$URI" ]]; then
    echo "Loading arm=$ARM from object storage with IMPORT INTO"
    SQL="IMPORT INTO \`$TABLE_NAME\` (data) FROM '$URI'"
    [[ -n "$OPTS" ]] && SQL="$SQL WITH $OPTS"
    if tidb_sql "$DB_NAME" -e "$SQL;"; then
        echo "[$(date '+%F %T')] IMPORT INTO succeeded for arm=$ARM" >> "$SUCCESS_LOG"
    else
        echo "[$(date '+%F %T')] IMPORT INTO failed for arm=$ARM" >> "$ERROR_LOG"
        exit 1
    fi
    exit 0
fi

echo "Loading arm=$ARM from $DATA_DIRECTORY with LOAD DATA LOCAL INFILE"
counter=0
TEMP_DIR=$(mktemp -d)
trap 'rm -rf "$TEMP_DIR"' EXIT
for file in $(ls "$DATA_DIRECTORY"/*.json.gz | sort); do
    counter=$((counter + 1))
    plain="$TEMP_DIR/$(basename "${file%.gz}")"
    gunzip -c "$file" > "$plain" || { echo "[$(date '+%F %T')] gunzip failed: $file" >> "$ERROR_LOG"; continue; }
    if [[ "$ARM" != "raw" ]]; then
        # Quote the whole line and escape " and \ so the default CSV dialect reads it back verbatim.
        sed -e 's/\\/\\\\/g' -e 's/"/\\"/g' -e 's/^/"/' -e 's/$/"/' "$plain" > "$plain.csv"
        mv "$plain.csv" "$plain"
    fi
    if tidb_sql "$DB_NAME" -e "LOAD DATA LOCAL INFILE '$plain' INTO TABLE \`$TABLE_NAME\` $LOCAL_FIELDS LINES TERMINATED BY '\n' (data);"; then
        echo "[$(date '+%F %T')] loaded $file" >> "$SUCCESS_LOG"
        rm -f "$plain"
    else
        echo "[$(date '+%F %T')] failed $file" >> "$ERROR_LOG"
    fi
    [[ $counter -ge $NUM_FILES ]] && break
done
