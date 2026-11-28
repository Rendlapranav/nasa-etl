# NASA Log ETL

This Phase 1 project processes the July and August 1995 NASA HTTP access logs with two interchangeable pipelines, Apache Hive and MongoDB. Python reads the logs in batches and writes the results and run statistics to PostgreSQL. Each engine parses the raw records, counts malformed lines, and computes three reports for each batch.

- **Q1 — Daily traffic** by date and HTTP status code
- **Q2 — Top 20 resources** by request count, with bytes transferred and distinct host counts
- **Q3 — Hourly HTTP errors** with request counts, error rates, and distinct hosts that received errors

An independent Python reference verifies both pipelines. In the full dataset run, both engines agreed with the reference on all query results and batch counts across **3,461,613 records**, including **48 malformed records**. [Design (PDF)](docs/PHASE1_DESIGN.pdf) · [Phase 1 report (PDF)](docs/PHASE1_REPORT.pdf) · [Validation results](docs/TEST_RESULTS.md) · [Full dataset CSV exports](results/full_nasa/exports/)

You can review the report and saved results directly on any machine with a PDF reader and a CSV viewer. Running the pipelines locally uses the environment described under [Setup](#setup).

## Repository layout

| Path | Contents |
| --- | --- |
| `nasa_etl/` | ETL command-line interface, dataset downloader, validation, and reporting |
| `nasa_etl/pipelines/` | HiveQL queries and MongoDB aggregations |
| `nasa_etl/verification/` | Independent Python reference implementation |
| `config/` | Default database connections, input paths, and batch settings |
| `sql/` | PostgreSQL schema for run metadata and query results |
| `scripts/` | Setup, service management, validation runner, and result export |
| `data/samples/` | Small sample log |
| `data/raw/` | Official dataset URLs and checksums, plus logs downloaded on demand |
| `tests/` | Offline regressions and opt-in Hive, MongoDB and PostgreSQL tests |
| `docs/` | Phase 1 design and report, demo guide, and test results |
| `results/` | Saved validation reports and CSV exports |

Setup and runs generate local service data, staging files, and validation output under `work/`.

## Setup

The local demo runs in a Linux shell and has been tested on Ubuntu under WSL2. It uses Bash and Unix file locks. Hive runs on Java 8 and Hadoop, MongoDB runs the second pipeline, and PostgreSQL stores the results. On Windows, run the commands inside Ubuntu on WSL2.

Start inside the supplied folder. Hive 3.1.3 needs a working path without spaces for metastore setup. These commands create a fresh working copy under your Linux home directory and enter it. Run the setup and demo commands below from that copy.

```bash
project_dir=$(mktemp -d "$HOME/nasa-etl.XXXXXX")
cp -a . "$project_dir/"
cd "$project_dir"
```

For **Ubuntu 24.04**, the included installer uses APT for system packages and configures the MongoDB 8.0 repository when MongoDB is missing. Run it once to create the Python environment, configure Hive and start the databases. Package and tool downloads require internet access.

```bash
bash scripts/setup_wsl.sh
```

If Python 3.11.4 or newer with `venv`, Java 8, PostgreSQL and MongoDB are already installed in your Linux environment, run the same setup with `--skip-system` to use those tools. Set `PYTHON_BIN` to select your Python interpreter. Set `HADOOP_HOME` and `HIVE_HOME` to reuse existing installations. Otherwise, setup downloads and checksum-verifies Hadoop 3.3.6 and Hive 3.1.3.

Setup generates a private PostgreSQL password on first configuration and preserves existing credentials. Setup and `python scripts/manage.py start` apply `sql/schema.sql`, including upgrades to an existing database. New runs store exact filenames in the `input_paths` array. Older runs retain their original `input_files` display text.

The default configuration starts a local PostgreSQL instance on port `55432` with database `etl_phase1_demo` and connects to MongoDB on port `27017`. The managed MongoDB service binds to loopback without authentication for single-user demos. On a shared host, point `MONGO_URI` at an authenticated service. To reclaim staging collections left by interrupted runs from this checkout, use `python scripts/manage.py cleanup`. It checks ownership records created by this version, skips active runs and respects `mongo.keep_raw`.

Edit `.env` for connection settings and `config/default.yaml` for input files and batch size.

## Run the demo

After setup, run the local sample validation from the project root.

```bash
bash scripts/demo.sh
```

The default run starts the services, runs the regression tests, and validates both pipelines on the sample log, an edge-case fixture, and empty input. A successful run prints `ALL CHECKS PASSED` and saves reports, logs, and `results.json` under `work/validation/`.

```bash
bash scripts/demo.sh --nasa-smoke  # First 20,000 July records
bash scripts/demo.sh --nasa        # Full July and August datasets
```

Use the NASA smoke test for a short Phase 1 demonstration with real data. Both NASA modes download the official archives on demand, decompress them under `data/raw/`, and verify their SHA-256 checksums. The full run processes 3,461,613 records in four batches. [Demo guide](docs/DEMO_GUIDE.md)

## Run the NASA pipelines individually

Run these commands from the project root in the activated virtual environment after downloading the dataset.

```bash
python scripts/manage.py start  # Start the local database services and initialize the reporting schema
```

### Download the NASA dataset for manual runs

From the project root, activate the virtual environment after setup. Run the download command to prepare both official logs before running the NASA pipelines manually.

```bash
source .venv/bin/activate
python -m nasa_etl.download_data  # Download as needed, verify SHA-256 checksums, and unpack both logs into data/raw/
```

### Smoke run on the first 20,000 July records

```bash
# Process two batches of 10,000 July records through MongoDB.
python -m nasa_etl -p mongo -i data/raw/NASA_access_log_Jul95 -b 10000 --max-batches 2 --no-report

# Process the same two batches through Hive.
python -m nasa_etl -p hive -i data/raw/NASA_access_log_Jul95 -b 10000 --max-batches 2 --no-report
```

### Full run on July and August

With the default `config/default.yaml`, these commands read July followed by August. Each pipeline processes all **3,461,613 records** in four batches.

```bash
python -m nasa_etl -p mongo -b 1000000 --no-report  # Run MongoDB on both logs
python -m nasa_etl -p hive -b 1000000 --no-report   # Run Hive on both logs
```

### View and compare the results

```bash
python -m nasa_etl.report --latest-batch --max-rows 5  # Show up to five rows per table for the newest run's last batch
```

Pass `--run-id` to report on a specific run. To compare matching MongoDB and Hive runs, use the IDs printed by each pipeline.

```bash
python -m nasa_etl.compare_runs MONGO_ID HIVE_ID  # Compare stored query results and batch statistics
```

Replace `MONGO_ID` and `HIVE_ID` with the numeric IDs from your run.

## Validate the full NASA dataset

After downloading the logs and starting the services, run the full validation.

```bash
python -m nasa_etl.validate --nasa --batch-size 1000000  # Run both engines and verify all stored results
```

This checks every per-batch result against an independent Python reference. To get the exact July–August top 20 and distinct-host counts in one snapshot, run the same command with `--batch-size 3461613`. With a single batch, each engine groups all requests together. Summing the four saved top-20 tables would omit candidates and can count a host more than once.

Validation defaults to MongoDB followed by Hive. Select one or more installed backends with `--engines`, for example `python -m nasa_etl.validate --sample --engines mongo`. Each selected engine is checked against the reference.

### Recorded runtime comparison

On the first 100,000 July records in one batch, MongoDB took 5.709 seconds and Hive took 48.582 seconds. Each engine wrote the same 70 query rows to PostgreSQL. All rows matched the independent reference. [Paired run results](results/live_verification/paired-retry.log)

## Run the sample log individually

Use these commands to run each pipeline directly and inspect the Hive results for the first sample batch.

```bash
source .venv/bin/activate
python scripts/manage.py start
python -m nasa_etl -p mongo -i data/samples/sample.log -b 2
python -m nasa_etl -p hive -i data/samples/sample.log -b 2
python -m nasa_etl.report --batch-id 1
```

Repeat `-i` to supply multiple log files. Relative CLI input paths start in your current directory. YAML input paths start at the configured project root.

## Run the tests

Run from the project root in the activated virtual environment.

### Run the suite

```bash
python -m unittest discover -v  # Offline suite; live service tests are opt-in
```

After setup, start the services to include database and native Hive integration tests.

```bash
python scripts/manage.py start
ETL_TEST_POSTGRES=1 ETL_TEST_INTEGRATION=1 ETL_TEST_HIVE=1 python -m unittest discover -v
```

### Run one test at a time

```bash
# Verify batching preserves raw content, spans files, handles empty input, and rejects zero-sized batches.
python -m unittest -v tests.test_core.CoreTests.test_batches_preserve_raw_content_and_span_files

# Verify the CLI rejects invalid batch sizes and batch limits before connecting to a database.
python -m unittest -v tests.test_core.CoreTests.test_cli_rejects_invalid_limits_before_connections

# Verify batch cleanup runs when a query fails or parsed record counts do not add up.
python -m unittest -v tests.test_core.CoreTests.test_cleanup_on_query_failure_and_record_loss

# Check the Python reference against known sample totals for requests, bytes, and malformed lines, plus hourly errors.
python -m unittest -v tests.test_core.CoreTests.test_reference_has_known_sample_answers

# Check malformed counts, the top-20 limit, and selected resource and hourly error totals on the edge-case fixture.
python -m unittest -v tests.test_core.CoreTests.test_reference_edge_cases_and_top_twenty

# Verify the report renderer prints a heading for an empty table.
python -m unittest -v tests.test_core.CoreTests.test_empty_tables_render

# With PostgreSQL running, verify that 57 / 8 rounds once to 7.13 and an empty run stores 0.00.
ETL_TEST_POSTGRES=1 python -m unittest -v tests.test_postgres.PostgresTests.test_average_rounds_once_in_postgres
```

### Run end-to-end validation

Start the services first. Download the dataset before the NASA smoke check.

```bash
python -m nasa_etl.validate --sample  # Compare both engines against the Python reference on sample, edge-case, and empty inputs
python -m nasa_etl.download_data --check  # Verify both local NASA logs and any existing archives
python -m nasa_etl.validate --nasa --batch-size 10000 --max-batches 2  # Verify both engines on the first 20,000 July records
```
