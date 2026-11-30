#!/usr/bin/env bash
# LIVE - the minimum the statement requires, in one flow (about 4 minutes, any member can run it):
# pipeline-selection menu -> one run -> results stored in PostgreSQL -> reporter with runtime and batch statistics.
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"; ensure_env && ensure_services || exit 1
name_card "${1:-P2}" "Live: menu, run, PostgreSQL, report"
DEMO_PIGFLAG=""; [ "${DEMO_AUTO:-0}" = 1 ] && DEMO_PIGFLAG="-p mongo"

step "1. Pipeline selection and one complete run" \
  "The tool shows its menu: Pig, MapReduce, MongoDB, Hive. Pick one (MongoDB, 3, is the quickest). It reads the log in batches of 10,000 records, the engine parses and aggregates each batch, then computes the final dataset-wide answer, and everything is stored in PostgreSQL." \
  "python -m nasa_etl $DEMO_PIGFLAG -i $DEMO_INPUT -b $DEMO_BATCH --max-batches 2 --no-report" \
  "python -m nasa_etl -i $DEMO_INPUT -b $DEMO_BATCH --max-batches 2 --no-report"

step "2. The aggregated output is in PostgreSQL" \
  "These rows were just written by the pipeline we chose: each carries the pipeline name, run ID, batch ID and the time it was recorded." \
  'demo_psql -c "select pipeline_name, run_id, batch_id, result_scope, resource_path, request_count, total_bytes, distinct_host_count, recorded_at from q2_top_resources where run_id = $(newest_run) order by result_scope desc, batch_id, request_count desc, resource_path limit 8"' \
  'psql ... -c "select pipeline_name, run_id, batch_id, result_scope, resource_path, request_count, ... from q2_top_resources where run_id = <this run> ..."'

step "3. Run metadata and batch statistics in PostgreSQL" \
  "The runs table keeps the batch size, the number of batches, the average batch size and the runtime measured from the first read to the last write." \
  'demo_psql -c "select run_id, pipeline_name, batch_size_config, non_empty_batches, total_processed_records, avg_batch_size, runtime_seconds, final_seconds from runs where run_id = $(newest_run)"' \
  'psql ... -c "select run_id, pipeline_name, batch_size_config, non_empty_batches, avg_batch_size, runtime_seconds from runs where run_id = <this run>"'

step "4. The reporting module" \
  "The reporter is a separate program that only reads PostgreSQL. It prints the pipeline, query, run ID, batch ID, batch size, runtime and average batch size, then the final and per-batch results." \
  'python -m nasa_etl.report --run-id "$(newest_run)" --max-rows 5' \
  'python -m nasa_etl.report --run-id <this run> --max-rows 5'

talk "Done" "That was the full workflow: selection, execution, results, PostgreSQL storage, reporting."
