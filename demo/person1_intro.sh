#!/usr/bin/env bash
# PERSON 1 - Introduction and architecture (about 2 minutes)
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"; ensure_env && ensure_services || exit 1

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

talk "Hand over" "Next: design and equivalence strategy (person 2)."
