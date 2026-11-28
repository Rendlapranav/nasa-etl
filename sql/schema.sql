-- PostgreSQL DDL. Every result row carries pipeline_name, run_id, batch_id, recorded_at.
CREATE TABLE IF NOT EXISTS runs (
    run_id                  BIGSERIAL PRIMARY KEY,
    pipeline_name           TEXT        NOT NULL,
    query_name              TEXT        NOT NULL DEFAULT 'Q1,Q2,Q3',
    batch_size_config       INTEGER     NOT NULL,
    input_files             TEXT,
    status                  TEXT        NOT NULL DEFAULT 'running',  -- running|completed|failed
    started_at              TIMESTAMP   NOT NULL DEFAULT CURRENT_TIMESTAMP,
    finished_at             TIMESTAMP,
    runtime_seconds         NUMERIC(12,3),   -- read start -> last result write committed
    non_empty_batches       INTEGER,
    total_processed_records BIGINT,
    avg_batch_size          NUMERIC(14,2),   -- total_processed_records / non_empty_batches
    malformed_count         BIGINT,
    recorded_at             TIMESTAMP   NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS batches (
    pipeline_name   TEXT      NOT NULL,
    run_id          BIGINT    NOT NULL REFERENCES runs(run_id) ON DELETE CASCADE,
    batch_id        INTEGER   NOT NULL,
    batch_size      INTEGER   NOT NULL,      -- records actually in this batch
    malformed_count INTEGER   NOT NULL,
    process_seconds NUMERIC(12,3),
    recorded_at     TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (run_id, batch_id)
);

CREATE TABLE IF NOT EXISTS q1_daily_traffic (
    id            BIGSERIAL PRIMARY KEY,
    pipeline_name TEXT      NOT NULL,
    run_id        BIGINT    NOT NULL REFERENCES runs(run_id) ON DELETE CASCADE,
    batch_id      INTEGER   NOT NULL,
    log_date      DATE      NOT NULL,
    status_code   INTEGER   NOT NULL,
    request_count BIGINT    NOT NULL,
    total_bytes   BIGINT    NOT NULL,
    recorded_at   TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE INDEX IF NOT EXISTS ix_q1_run_batch ON q1_daily_traffic (run_id, batch_id);

CREATE TABLE IF NOT EXISTS q2_top_resources (
    id                  BIGSERIAL PRIMARY KEY,
    pipeline_name       TEXT      NOT NULL,
    run_id              BIGINT    NOT NULL REFERENCES runs(run_id) ON DELETE CASCADE,
    batch_id            INTEGER   NOT NULL,
    resource_path       TEXT      NOT NULL,
    request_count       BIGINT    NOT NULL,
    total_bytes         BIGINT    NOT NULL,
    distinct_host_count BIGINT    NOT NULL,
    recorded_at         TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE INDEX IF NOT EXISTS ix_q2_run_batch ON q2_top_resources (run_id, batch_id);

CREATE TABLE IF NOT EXISTS q3_hourly_errors (
    id                   BIGSERIAL PRIMARY KEY,
    pipeline_name        TEXT          NOT NULL,
    run_id               BIGINT        NOT NULL REFERENCES runs(run_id) ON DELETE CASCADE,
    batch_id             INTEGER       NOT NULL,
    log_date             DATE          NOT NULL,
    log_hour             SMALLINT      NOT NULL CHECK (log_hour BETWEEN 0 AND 23),
    error_request_count  BIGINT        NOT NULL,
    total_request_count  BIGINT        NOT NULL,
    error_rate           NUMERIC(9,6)  NOT NULL,   -- rounded once, here, for both pipelines
    distinct_error_hosts BIGINT        NOT NULL,
    recorded_at          TIMESTAMP     NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE INDEX IF NOT EXISTS ix_q3_run_batch ON q3_hourly_errors (run_id, batch_id);

-- Apply these additions to existing installations as well as new databases.
-- Preserve the original display text: a legacy path can itself contain ", ".
ALTER TABLE runs ADD COLUMN IF NOT EXISTS input_paths TEXT[];
CREATE UNIQUE INDEX IF NOT EXISTS uq_q1_group ON q1_daily_traffic (run_id, batch_id, log_date, status_code);
CREATE UNIQUE INDEX IF NOT EXISTS uq_q3_group ON q3_hourly_errors (run_id, batch_id, log_date, log_hour);

DO $$
BEGIN
    IF NOT EXISTS (SELECT FROM pg_constraint WHERE conrelid = 'runs'::regclass AND conname = 'runs_status_check') THEN
        ALTER TABLE runs ADD CONSTRAINT runs_status_check CHECK (status IN ('running','completed','failed'));
    END IF;
    -- A B-tree UNIQUE index on the full path can reject long, distinct URLs.
    -- Hash exclusion rechecks equality, so even a hash collision is safe.
    IF NOT EXISTS (SELECT FROM pg_constraint WHERE conrelid = 'q2_top_resources'::regclass AND conname = 'uq_q2_group') THEN
        ALTER TABLE q2_top_resources ADD CONSTRAINT uq_q2_group EXCLUDE USING hash
            ((ARRAY[run_id::text, batch_id::text, resource_path] COLLATE "C") WITH =);
    END IF;
END $$;
