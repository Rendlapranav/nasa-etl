#!/usr/bin/env bash
# P1 - Introduction, architecture, design and equivalence strategy (about 5 minutes)
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"; ensure_env && ensure_services || exit 1
name_card P1 "Introduction, architecture and design"

talk "Introduce yourselves" \
  "Each member says their name on camera." \
  "Problem: one tool that runs the SAME ETL and the SAME three queries on the NASA July+August 1995 logs with Pig, MapReduce, MongoDB or Hive, chosen by the user, and stores results in PostgreSQL."

step "Project layout" \
  "The controller is Python. The four engines live in nasa_etl/pipelines (HiveQL, Pig Latin, Mongo aggregations) and java/ (MapReduce). sql/schema.sql and nasa_etl/db.py are the PostgreSQL schema and load code." \
  "ls; echo; ls nasa_etl nasa_etl/pipelines nasa_etl/pipelines/pig java/nasa/etl"

step "One interface for every pipeline" \
  "BasePipeline is a template: load batch, parse and count, Q1, Q2, Q3, finalize. Every engine implements it, and the result schema is enforced in one place. Python never parses fields." \
  "sed -n '/^class BasePipeline/,/def process_batch/p' nasa_etl/pipelines/base.py | head -50"

step "The pipeline registry" \
  "Four names map to four classes. The user selects exactly one per run." \
  "sed -n '1,20p' nasa_etl/pipelines/__init__.py"

step "The command line and the pipeline menu" \
  "Without -p on a terminal the tool shows a menu. We will use it in the live demo." \
  "python -m nasa_etl --help"

step "Equivalence rule: one regex, four copies" \
  "The same regular expression is written in HiveQL, Mongo, Pig and Java, and a test proves the four texts are identical." \
  "python -m unittest -v tests.test_review.ReviewTests.test_native_regexes_match 2>&1 | tail -6"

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

step "OPTIONAL: full sample validation on all four engines (about 6 minutes)" \
  "Runs sample, edge, multi-batch, calendar and empty inputs on Mongo, Hive, Pig and MapReduce and checks every row against the reference. Press s to skip if time is short." \
  "python -m nasa_etl.validate --sample"

talk "Hand over" "Next: the live demo of Pig and MapReduce (P2)."
