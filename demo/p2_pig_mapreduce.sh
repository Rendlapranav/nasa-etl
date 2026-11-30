#!/usr/bin/env bash
# P2 - Live demo: choose Pig from the menu, then MapReduce, then compare (about 4 minutes)
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"; ensure_env && ensure_services || exit 1
name_card P2 "Live demo: pipeline menu, Pig and MapReduce"
# Live: no -p, so the menu appears. Rehearsal (DEMO_AUTO=1) has no keyboard, so it names the pipeline.
DEMO_PIGFLAG=""; [ "${DEMO_AUTO:-0}" = 1 ] && DEMO_PIGFLAG="-p pig"

step "Select a pipeline from the menu and run it" \
  "No -p flag, so the menu appears. Choose 1 for Pig, check the summary, press Enter at 'Start now?'. The tool reads two batches of 10,000 July records, Pig parses and aggregates each batch, then the final dataset-wide step runs." \
  "python -m nasa_etl $DEMO_PIGFLAG -i $DEMO_INPUT -b $DEMO_BATCH --max-batches 2" \
  "python -m nasa_etl -i $DEMO_INPUT -b $DEMO_BATCH --max-batches 2"

say "Point out in the report: Execution metadata (pipeline, query name, run ID, batch ID, batch size, process seconds, runtime, final seconds, average batch size), the FINAL tables, and the per-batch tables."

step "Same input, MapReduce" \
  "Now MapReduce, selected with -p. A Java Mapper parses each line, a single Reducer computes Q1, Q2 and Q3." \
  "python -m nasa_etl -p mapreduce -i $DEMO_INPUT -b $DEMO_BATCH --max-batches 2"

step "Prove Pig and MapReduce give identical results" \
  "compare_runs checks run metadata, batch counts and every Q1-Q3 row, per batch and final. PASS means identical." \
  'python -m nasa_etl.compare_runs "$(demo_run pig)" "$(demo_run mapreduce)"' \
  'python -m nasa_etl.compare_runs PIG_RUN_ID MAPREDUCE_RUN_ID'

talk "Hand over" "Next: MongoDB, Hive and the PostgreSQL rows (P3)."
