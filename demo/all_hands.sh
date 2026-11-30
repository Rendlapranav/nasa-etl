#!/usr/bin/env bash
# ALL MEMBERS - Comparison and lessons learned (about 1-2 minutes, every member says one point)
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
printf "\n%sAll members on camera: %s%s\n" "$B$CY" "$(all_names)" "$RS"

talk "Comparison of the four pipelines" \
  "MapReduce: fastest here (62 s as first built, about half after the combiner, parallel mappers and faster job polling in E4) and exact, but the most code (353 lines of Java) and no query language." \
  "MongoDB: second (121 s), compact aggregation pipelines, no cluster needed, good for ad-hoc analysis; regex parsing is not its strength." \
  "Pig: 178 s; short script, but traps: COUNT skips nulls, integer division truncates, regex escaping, no safe date parser." \
  "Hive: slowest here (384 s, about 22 s fixed cost per batch) but SQL-like and readable; needed Base64 framing and a Derby lock."

talk "Lessons learned (one per member)" \
  "Equivalence is a test problem: one reference, one regex, and every row compared, not just totals." \
  "Per-batch answers cannot be merged: the engines compute the final dataset-wide answer themselves." \
  "Real data surprises: 18 non-UTF-8 lines and a missing final newline forced Latin-1 and LF-only splitting." \
  "Environment traps cost time: Java 11 versus 8, Hadoop configuration, slow downloads." \
  "Limits: one machine, local mode, single runs for the batch-size sweep."

talk "Thank you" "Everyone: say goodbye on camera."
