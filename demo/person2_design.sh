#!/usr/bin/env bash
# PERSON 2 - Design, data facts and equivalence strategy (about 3 minutes)
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"; ensure_env && ensure_services || exit 1

step "The official data" \
  "Both files are the official NASA logs with pinned SHA-256 checksums. We never modify them." \
  "python -m nasa_etl.download_data --check"

step "Data facts that shaped the design" \
  "18 lines contain bytes that are not valid UTF-8, so every engine decodes raw bytes as Latin-1. July has no final newline. Hadoop would split on a bare CR, so we split on LF only." \
  "LC_ALL=C grep -c -P '[\\x80-\\xff]' data/raw/NASA_access_log_Jul95 data/raw/NASA_access_log_Aug95; tail -c 80 data/raw/NASA_access_log_Jul95 | od -c | tail -3"

step "Validity rules (what counts as malformed)" \
  "No regex match, a NUL or SOH character, or an impossible calendar date is malformed. It is counted and reported, never silently dropped. A missing or '-' byte count becomes 0." \
  "sed -n '1,40p' java/nasa/etl/LogLine.java"

step "Equivalence strategy: an independent reference" \
  "An independent Python reference, used only by tests, parses the same logs. Every engine's stored rows must equal it, batch by batch and for the final dataset-wide rows." \
  "sed -n '1,35p' nasa_etl/verification/reference.py"

step "Offline test suite" \
  "33 tests, including live tests for all four engines when the services run." \
  "python -m unittest discover 2>&1 | tail -4"

step "PostgreSQL schema" \
  "Every result row carries pipeline_name, run_id, batch_id, recorded_at and result_scope: batch for per-batch answers, final for the dataset-wide answer computed by the engine." \
  "sed -n '/CREATE TABLE IF NOT EXISTS q2_top_resources/,/ix_q2_run_batch/p' sql/schema.sql"

step "OPTIONAL: full sample validation on all four engines (about 6 minutes)" \
  "Runs sample, edge, multi-batch, calendar and empty inputs on Mongo, Hive, Pig and MapReduce and checks every row against the reference. Press s to skip if time is short." \
  "python -m nasa_etl.validate --sample"

talk "Hand over" "Next: live demo of Pig and MapReduce (person 3)."
