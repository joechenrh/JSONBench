# TiDB

Runs the JSONBench workload against TiDB, storing each Bluesky event in a single
`JSON` column.

## Connecting

The harness talks to the cluster with the `mysql` client. Point it at an
existing cluster, or leave `TIDB_HOST` unset and `install.sh` starts a local
`tiup playground`.

```bash
export TIDB_HOST=... TIDB_PORT=4000 TIDB_USER=root TIDB_PASSWORD=...
export TIDB_SSL_CA=/etc/ssl/cert.pem   # managed clusters only
export TIDB_EXTERNAL=1                 # skip playground management
```

## Loading

TiDB has no native ndjson reader, so each line is loaded as one CSV field. The
same trick the PostgreSQL arm uses (`quote e'\x01', delimiter e'\x02'`) applies
here: pick a delimiter that valid JSON can never contain as a raw byte.

Two encodings of the same data are supported, selected with `ARM`:

| `ARM` | Encoding | CSV parser behavior |
| --- | --- | --- |
| `raw` (default) | one unquoted field per line | `FIELDS ESCAPED BY ''` makes `escFlavor` `escapeFlavorNone`, so no unescaping runs and only the JSON parser is exercised |
| `escaped` | one quoted field per line, `"` and `\` escaped | the IMPORT INTO defaults, so both the unescape path and the JSON parser run |

Both carry byte-identical JSON, so the difference between the arms isolates the
cost of CSV unescaping. This is what makes the dataset usable for measuring
changes to either path independently.

Loading from object storage is much faster than `LOAD DATA LOCAL INFILE` and is
used whenever a URI is set:

```bash
export BLUESKY_RAW_URI='s3://your-bucket/bluesky-raw/data/*.csv?role-arn=...'
export BLUESKY_ESCAPED_URI='s3://your-bucket/bluesky-escaped/data/*.csv?role-arn=...'
```

Without a URI the harness falls back to `LOAD DATA LOCAL INFILE` over the
`*.json.gz` files in the data directory, converting to the selected encoding on
the fly.

## Running

```bash
./main.sh 2                     # 10m rows, raw arm
ARM=escaped ./main.sh 2         # 10m rows, escaped arm
DDL_FILE=ddl_tuned.sql ./main.sh 2
```

`ddl.sql` stores only the JSON column. `ddl_tuned.sql` additionally materializes
the five queried paths as stored generated columns and indexes them, which is
the counterpart of the expression index the PostgreSQL arm builds.

## Notes on the numbers

- **Size**: `data_size`, `index_size` and `total_size` sum `APPROXIMATE_SIZE`
  from `information_schema.TIKV_REGION_STATUS`, which is per region, in MiB, and
  counts one replica. That is the closest analogue to `pg_table_size`. It is a
  storage-layer estimate, not an exact byte count.
- **Caches**: the other arms drop the OS page cache between runs. There is no
  portable way to do that against a remote cluster, so these numbers are
  warm-cluster latencies unless you set `TIDB_DROP_CACHES=1` on a local
  playground.
- **Timing** is measured client-side around each `mysql` invocation, including
  connection setup, matching how the `psql`-based arms report `Time:`.
- **TiFlash** is not used here. A columnar arm needs `ALTER TABLE ... SET
  TIFLASH REPLICA`; note that TiFlash pushes down `JSON_EXTRACT`, `JSON_UNQUOTE`
  and `CAST(json AS CHAR)` but not `CAST(json AS SIGNED/UNSIGNED)`, so
  `CAST(data->>'$.time_us' AS UNSIGNED)` (cast over the *unquoted string*) is
  the form that stays pushable. The queries here are already written that way.
