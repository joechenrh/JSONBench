-- Mirrors the expression index the PostgreSQL arm builds on the same five
-- paths. TiDB cannot index an expression over a JSON column directly, so the
-- paths are materialized as stored generated columns first.
CREATE TABLE bluesky (
    data       JSON NOT NULL,
    kind       VARCHAR(32)     AS (data->>'$.kind')               STORED,
    operation  VARCHAR(32)     AS (data->>'$.commit.operation')   STORED,
    collection VARCHAR(128)    AS (data->>'$.commit.collection')  STORED,
    did        VARCHAR(64)     AS (data->>'$.did')                STORED,
    time_us    BIGINT UNSIGNED AS (CAST(data->>'$.time_us' AS UNSIGNED)) STORED,
    KEY idx_bluesky (kind, operation, collection, did, time_us)
);
