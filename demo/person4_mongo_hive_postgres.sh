#!/usr/bin/env bash
# PERSON 4 - MongoDB, Hive and the PostgreSQL rows (about 4 minutes)
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"; ensure_env && ensure_services || exit 1

step "MongoDB on the same input" \
  "Raw lines are stored as documents; the aggregation pipeline parses them inside MongoDB with a regex." \
  "python -m nasa_etl -p mongo -i $DEMO_INPUT -b $DEMO_BATCH --max-batches 2 --no-report"

step "Hive on the same input" \
  "HiveQL parses and aggregates in local mode with an embedded Derby metastore. Hive is the slowest here: it takes about two minutes for this small run, so explain while it runs." \
  "python -m nasa_etl -p hive -i $DEMO_INPUT -b $DEMO_BATCH --max-batches 2 --no-report"

step "The rows in PostgreSQL" \
  "Every result row carries pipeline_name, run_id, batch_id, result_scope and recorded_at. Four pipelines, one schema." \
  "demo_psql -c \"select pipeline_name, run_id, batch_id, result_scope, resource_path, request_count, distinct_host_count, recorded_at from q2_top_resources where run_id in (select max(run_id) from runs where status='completed' group by pipeline_name) and result_scope='final' and request_count > 0 order by pipeline_name, request_count desc limit 12\"" \
  "psql ... -c \"select pipeline_name, run_id, batch_id, result_scope, resource_path, request_count, distinct_host_count, recorded_at from q2_top_resources ...\""

step "Run metadata for all four pipelines" \
  "runs holds the pipeline name, run ID, batch size, average batch size, runtime and the final-step seconds." \
  "demo_psql -c \"select run_id, pipeline_name, batch_size_config, non_empty_batches, total_processed_records, avg_batch_size, runtime_seconds, final_seconds from runs where status='completed' order by run_id desc limit 4\"" \
  "psql ... -c \"select run_id, pipeline_name, batch_size_config, ..., runtime_seconds, final_seconds from runs ...\""

step "All four pipelines agree" \
  "Pig, MapReduce, MongoDB and Hive: the stored results are identical row for row." \
  'python -m nasa_etl.compare_runs "$(latest_run pig)" "$(latest_run mapreduce)" "$(latest_run mongo)" "$(latest_run hive)"' \
  'python -m nasa_etl.compare_runs PIG_ID MAPREDUCE_ID MONGO_ID HIVE_ID'

step "The separate reporter" \
  "The reporter is its own program. Here: run metadata and one batch of the Hive run." \
  'python -m nasa_etl.report --run-id "$(latest_run hive)" --batch-id 1 --max-rows 5' \
  'python -m nasa_etl.report --run-id HIVE_RUN_ID --batch-id 1 --max-rows 5'

talk "Hand over" "Next: full-dataset results and the comparison (person 5)."
