#!/usr/bin/env bash
# P3 - MongoDB, Hive and the PostgreSQL rows (about 5 minutes)
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"; ensure_env && ensure_services || exit 1
name_card P3 "MongoDB, Hive and PostgreSQL"

step "PostgreSQL schema (where all four pipelines write)" \
  "Every result row carries pipeline_name, run_id, batch_id, recorded_at and result_scope: batch for a per-batch answer, final for the dataset-wide answer computed by the engine. sql/schema.sql is the schema and nasa_etl/db.py the load code." \
  "sed -n '/CREATE TABLE IF NOT EXISTS q2_top_resources/,/ix_q2_run_batch/p' sql/schema.sql"

step "MongoDB on the same input" \
  "Raw lines are stored as documents; the aggregation pipeline parses them inside MongoDB with a regex." \
  "python -m nasa_etl -p mongo -i $DEMO_INPUT -b $DEMO_BATCH --max-batches 2 --no-report"

step "Hive on the same input" \
  "HiveQL parses and aggregates in local mode with an embedded Derby metastore. Hive is the slowest here: it takes about two minutes for this small run, so explain while it runs." \
  "python -m nasa_etl -p hive -i $DEMO_INPUT -b $DEMO_BATCH --max-batches 2 --no-report"

step "The rows in PostgreSQL" \
  "Every result row carries pipeline_name, run_id, batch_id, result_scope and recorded_at. Four pipelines, one schema." \
  "demo_psql -c \"select pipeline_name, run_id, batch_id, result_scope, resource_path, request_count, distinct_host_count, recorded_at from (select *, row_number() over (partition by pipeline_name order by request_count desc, resource_path) as rn from q2_top_resources where result_scope='final' and run_id in (select max(run_id) from runs where status='completed' and batch_size_config=$DEMO_BATCH and non_empty_batches=2 group by pipeline_name)) t where rn <= 3 order by pipeline_name, rn\"" \
  "psql ... -c \"select pipeline_name, run_id, batch_id, result_scope, resource_path, request_count, ... top 3 final rows per pipeline ...\""

step "Run metadata for all four pipelines" \
  "runs holds the pipeline name, run ID, batch size, average batch size, runtime and the final-step seconds." \
  "demo_psql -c \"select run_id, pipeline_name, batch_size_config, non_empty_batches, total_processed_records, avg_batch_size, runtime_seconds, final_seconds from runs where status='completed' order by run_id desc limit 4\"" \
  "psql ... -c \"select run_id, pipeline_name, batch_size_config, ..., runtime_seconds, final_seconds from runs ...\""

step "All four pipelines agree" \
  "Pig, MapReduce, MongoDB and Hive: the stored results are identical row for row." \
  'python -m nasa_etl.compare_runs "$(demo_run pig)" "$(demo_run mapreduce)" "$(demo_run mongo)" "$(demo_run hive)"' \
  'python -m nasa_etl.compare_runs PIG_ID MAPREDUCE_ID MONGO_ID HIVE_ID'

step "The separate reporter" \
  "The reporter is its own program. Here: run metadata and one batch of the Hive run." \
  'python -m nasa_etl.report --run-id "$(demo_run hive)" --batch-id 1 --max-rows 5' \
  'python -m nasa_etl.report --run-id HIVE_RUN_ID --batch-id 1 --max-rows 5'

talk "Hand over" "Next: full-dataset results and the comparison (P4)."
