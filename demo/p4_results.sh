#!/usr/bin/env bash
# P4 - Full-dataset results and runtime comparison (about 3 minutes)
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"; ensure_env || exit 1
name_card P4 "Full-dataset results and runtimes"

step "Correctness on the full dataset" \
  "All four engines match the independent reference on all 3,461,613 records, 48 of them malformed, for every per-batch row and every final row." \
  "sed -n '1,22p' docs/TEST_RESULTS.md"

step "Dataset-wide top 20 versus per-batch top 20" \
  "A per-batch top 20 cannot be merged, so each engine computes the final answer itself. Here is the true top 5 over the whole dataset, stored from the full run." \
  "head -6 results/full_nasa/whole_period/q2_top_resources.csv"

step "Runtime comparison (3 repeats, full dataset, 4 batches)" \
  "MapReduce 62 s, MongoDB 121 s, Pig 178 s, Hive 384 s. The order is the same in each repeat, and every run was verified against the reference." \
  "python - <<'PY'
import json
d = json.load(open('results/phase2_experiments/e2/timings.json'))
print(f\"{'pipeline':10} {'median s':>9} {'min':>7} {'max':>7} {'final step':>11}\")
for s in sorted(d['summary'], key=lambda s: s['median_seconds']):
    print(f\"{s['pipeline']:10} {s['median_seconds']:9.1f} {s['min_seconds']:7.1f} {s['max_seconds']:7.1f} {s['median_final_seconds']:11.1f}\")
PY" \
  "python (print the E2 timings table from results/phase2_experiments/e2/timings.json)"

step "Effect of the batch size" \
  "Smaller batches cost more for Hive (about 22 s fixed cost per batch), Pig (9 s) and MapReduce (4.5 s). MongoDB is flat. These sizes are single runs, so read them as a trend." \
  "python - <<'PY'
import json
d = json.load(open('results/phase2_experiments/e3/timings.json'))
rows = {}
for s in d['summary']:
    rows.setdefault(s['batch_size'], {})[s['pipeline']] = s['median_seconds']
print(f\"{'batch size':>10} \" + ' '.join(f'{p:>10}' for p in ('mapreduce', 'mongo', 'pig', 'hive')))
for size in sorted(rows):
    print(f'{size:>10} ' + ' '.join(f\"{rows[size][p]:10.1f}\" for p in ('mapreduce', 'mongo', 'pig', 'hive')))
PY" \
  "python (print the E3 timings table from results/phase2_experiments/e3/timings.json)"

step "The report" \
  "Architecture, design decisions per pipeline, schema, batching, experiments, comparison and limitations." \
  "bash run.sh open docs/PHASE2_REPORT.pdf" \
  "open docs/PHASE2_REPORT.pdf"

talk "Hand over" "Next: comparison and lessons, all members (all-hands segment)."
