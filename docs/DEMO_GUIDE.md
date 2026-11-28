# Demo guide (live video)

Run everything in a Linux terminal from the working copy (path without spaces). Use a large terminal font, and keep `.env` and any password off screen.

## 0. Before recording

```bash
source scripts/env.sh                 # prints openjdk version "1.8.0_..." (must say 1.8)
source .venv/bin/activate
python scripts/manage.py start        # PostgreSQL + MongoDB (idempotent)
python -m nasa_etl.download_data --check
```

One full rehearsal first. Every member's name and webcam must be visible during the recording.

## 1. Choose a pipeline from the menu and run it

```bash
python -m nasa_etl -i data/raw/NASA_access_log_Jul95 -b 10000 --max-batches 2
```

The menu appears. Choose **1 (Pig)**. The tool processes two batches of 10,000 records, writes batch results, then the dataset-wide (final) results, and prints the report: *Execution metadata* (pipeline, query name, run ID, batch ID, batch size, process seconds, runtime, final seconds, average batch size), then the FINAL tables, then each batch.

## 2. Show the rows in PostgreSQL

```bash
psql "host=127.0.0.1 port=55432 dbname=etl_phase1_demo user=etl_user" \
  -c "select pipeline_name, run_id, batch_id, result_scope, resource_path, request_count, recorded_at from q2_top_resources order by id desc limit 6"
```

(`psql` asks for the password stored in `.env` as `PG_PASSWORD`; type it without showing the file.)

## 3. Second pipeline and comparison

```bash
python -m nasa_etl -p mapreduce -i data/raw/NASA_access_log_Jul95 -b 10000 --max-batches 2 --no-report
python -m nasa_etl.compare_runs PIG_RUN_ID MAPREDUCE_RUN_ID
```

Replace the IDs with the run IDs printed by the two runs. `PASS` means metadata, batch counts and every Q1–Q3 row (batch and final) are identical. Optionally run `-p mongo` or `-p hive` on the same input and add its ID to `compare_runs`.

## 4. Results

Show [docs/TEST_RESULTS.md](TEST_RESULTS.md) (all four engines match the independent reference on all 3,461,613 records, runtime tables) and the Git repository.

Suggested segments (one member each): intro and architecture; design and equivalence; live demo of Pig and MapReduce; MongoDB and Hive plus PostgreSQL rows; results and comparison; lessons learned (all members).

## Offline sample check

```bash
bash scripts/setup_wsl.sh --skip-system
bash scripts/demo.sh --sample
```

The sample demo runs all four engines, compares their stored results and prints the location of `results.json`. The five input lines form batches of 2, 2 and 1. The last line is malformed. [Saved sample output](../results/samples/sample_report.txt)
