# Phase 2 Plan: Multi-Pipeline NASA Log ETL (handover version)

**Purpose:** a self-contained plan for the person or team who will **execute** Phase 2. The planner is not executing. Nothing here depends on any earlier conversation.
**Date:** 28 Nov 2026. **Course:** DAS 839 NoSQL Systems, end-semester project. **Source documents:** the project statement PDF and the Phase 1 submission (a Python/PostgreSQL ETL tool with Hive and MongoDB pipelines).
**Status:** plan only. One machine was used as a **pilot for Stage A** (§5). Its results are recorded as facts, and everything else is a proposal.

## 1. How to use this document

1. Read §2 (the task) and §4 (decisions). Confirm or change the defaults in §4 with your group **before Stage C**. D1 must be confirmed before Stage D.
2. Work through the **stages A to G in order** (§6). Each stage ends with a **review gate**. Do not start the next stage until the gate passes.
3. The technical specification for each work package (WP) is in §7. The stages say which WPs to do.
4. Keep a findings log (template in Appendix B). Log every anomaly and what you did about it.
5. Your machine may differ from the pilot machine (§5.3). Run the environment check in WP0 step 0 first.

**Legend:** *Verified* means someone ran it on the pilot machine. *Proposed* means not yet run.

---

## 2. The task in brief

**What the PDF requires** (project statement, 4 pages):
- One tool that runs the **same ETL and the same three queries** on **Pig, MapReduce, MongoDB or Hive**, chosen by the user, on the **official NASA HTTP logs** (Jul95 + Aug95 from `ita.ee.lbl.gov`), with **no preprocessing outside the chosen pipeline**.
- Parse each line into host, timestamp, log date, log hour, method, resource path, protocol version, status code and bytes. Bytes `-` or missing means 0. **Malformed lines must be counted and reported, never silently dropped.**
- **Queries:** Q1 daily traffic (date, status → request count, total bytes); Q2 top 20 resources (count, bytes, distinct hosts); Q3 hourly errors (date, hour → error count for status 400–599, total, error rate, distinct error hosts).
- **Batching:** batch size = number of input records, IDs start at 1, a short final batch counts, average batch size = total records / non-empty batches. Same batch size for every pipeline in an experiment.
- **Runtime:** from the start of reading input until the final results are written to MySQL/PostgreSQL. Download, installation and report rendering are excluded.
- **Results** go to PostgreSQL with pipeline name, run ID, batch ID and execution time. A **separate reporter** shows results and run metadata (pipeline, query name, runtime, batch ID, batch size, average batch size).
- **Core processing must really run in the chosen technology.** No partial substitution.
- **Phase 2 deliverables:** full implementation, **live-demo video** (all members on webcam with names, everyone takes part), compact **PDF report**, **Git link**, schema and load scripts, sample outputs if asked.

**What Phase 1 already delivers** (verified): Hive (HiveQL, local mode, embedded Derby) and MongoDB (aggregation pipelines) pipelines; a shared controller (`nasa_etl/main.py`) with batching, timing, PostgreSQL writes and reporting; an independent Python reference oracle; validation scripts; 26 tests (22 offline, 4 live); full-dataset runs on 3,461,613 records (48 malformed), Mongo 286.5 s and Hive 781.7 s at batch size 1,000,000.

**What Phase 2 must add:** the **Pig** and **MapReduce** pipelines (currently stubs), an interface that visibly selects a pipeline, dataset-wide ("final") results, experiments, the report, the video and the Git repository.

---

## 3. Requirement traceability (every rule in the PDF)

Status: ✅ done · 🟡 partial · ❌ missing.

| # | PDF rule (paraphrased) | Status | Planned action | Proof |
| --- | --- | --- | --- | --- |
| R1 | Workload runs on Pig, MapReduce, MongoDB or Hive | 🟡 2/4 | WP4 Pig, WP5 MapReduce | `validate --sample` and `--nasa` pass for all 4 |
| R2 | Raw logs → parse → transform → queries → load into PostgreSQL | 🟡 | Same flow for Pig and MR through `BasePipeline` | Integration tests |
| R3 | Separate reporter shows results and run metadata | ✅ | WP7 adds the final-result view and an explicit metadata table | Report output in the video |
| R4 | Same dataset, logical ETL steps and query definitions in every pipeline | 🟡 | One written spec implemented in 4 native languages. A test asserts the regex is identical in all four sources | `test_native_regexes_match` extended to 4 |
| R5 | No dataset changes, no per-pipeline simplification, no preprocessing outside the pipeline | 🟡 | Controller only slices lines (D2/D3). Same batch size and full data in experiments. Engine resources equalized | §8 protocol. Report explains the transport choice |
| R6 | Only official raw files. Decompression allowed | ✅ | Keep `download_data` checksums. Re-run `--check` after experiments | `download_data --check` log |
| R7 | Extract at least the nine structured fields | 🟡 | Pig and MR materialize all nine fields | Unit test on the parsed schema |
| R8 | Bytes missing or `-` ⇒ 0 | 🟡 | Same CASE logic in Pig and Java | Edge fixture rows |
| R9 | Malformed records counted and reported, not dropped | 🟡 | Pig flag, MR counters. The `records == input_count` guard catches any loss | 48 malformed for all 4 engines |
| R10 | Interface selects exactly one of the four pipelines | 🟡 | Keep `-p`. Add an interactive numbered menu when `-p` is omitted on a TTY (D7) | Shown in the video |
| R11 | Identical parsing, cleaning, filtering, grouping, aggregation | 🟡 | Spec plus cross-engine tests on sample, edge (54 lines) and empty inputs | `compare_runs` across 4 runs |
| R12 | PostgreSQL rows carry pipeline name, run ID, batch ID, execution time | ✅ | D1 adds final rows that still carry a batch ID | Schema plus export |
| R13 | Report shows pipeline, query name, runtime, batch ID, batch size, average batch size | 🟡 | WP7 adds an "Execution metadata" table naming each field. Runtime is per run and per batch, not per query (the three queries run together in every engine) | Report output |
| R14 | Q1 columns `log date, status code, request count, total bytes` | ✅ | Pig and MR emit `Q1_SCHEMA` | `normalize()` |
| R15 | Q2 top 20 paths: count, bytes, distinct hosts | 🟡 | Per batch it is correct. A global top 20 needs D1 | Final Q2 and Q3 equal the saved whole-period CSVs. Final Q1 equals a new CSV generated by WP8 |
| R16 | Q3 per date/hour: errors 400–599, total, rate, distinct error hosts | ✅ | Pig and MR use double division (Pig `long/long` truncates) | Edge fixture |
| R17 | Same output schema in every pipeline | ✅ | `normalize()` in `BasePipeline` | Existing |
| R18 | Batch IDs from 1, short final batch counts | ✅ | Shared controller | Existing tests |
| R19 | Average batch size = total / non-empty batches | ✅ | Unchanged | `test_average_rounds_once_in_postgres` |
| R20 | Runtime window excludes download, install, report rendering | ✅ | Pig and MR inside the same timer. D1's final merge inside the timer and also reported as `final_seconds`. Jar builds and downloads happen in setup | Code review of `main.execute` |
| R21 | Same batch size for every pipeline in an experiment | ✅ | `validate`/`benchmark` pass one size to every engine. Generalize to 4 | §8 |
| R22 | One coherent tool, backend switchable | ✅ | Pig and MR plug into the registry and `BasePipeline` | Architecture section |
| R23 | Core processing really runs in the chosen technology | 🟡 | Pig: parse, filter and aggregate in Pig Latin (the Java loader only reads lines). MR: Java Mapper/Reducer. Python never parses fields | Code plus report |
| R24 | Phase 2: full implementation, video, report, Git link | ❌ | WP0 (Git), WP10 (report), WP11 (video) | §11 checklist |
| R25 | Report covers architecture, design, pipeline decisions, schema, batching, comparison of four pipelines | ❌ | WP10 outline maps to each item | §9 |
| R26 | Live video: selection, run, results, PostgreSQL rows, report. All members visible | ❌ | WP11 script | §10 |
| R27 | Submit source, Git link, PDF, video, schema and load scripts, samples if asked | 🟡 | §11 checklist | §11 |

---

## 4. Decisions (defaults chosen by the planner)

The planner picked a recommended default for each. The executing group may override one with a written reason. **D1 and D11 need an explicit group decision.**

| ID | Decision | Default |
| --- | --- | --- |
| D1 | Add dataset-wide ("final") results, computed inside each engine | **Option A: yes.** Fallback Option B (per-batch only plus one single-batch experiment) if time runs out. Details below |
| D2 | How Pig and MapReduce receive input | Exact raw byte slice per batch, LF-only, decoded as Latin-1 by a small Java loader (the loader never parses fields) |
| D3 | Hive's Base64 transport | Keep unchanged (lossless framing, validated on the full dataset) |
| D4 | MapReduce implementation | Native Java MapReduce API, one job per batch, one reducer |
| D5 | Execution mode | Local mode (LocalJobRunner on `file:///`) for Hive, Pig and MR, with a **project-owned Hadoop conf dir**. **Required, see §5.5 pitfall 2** |
| D6 | Hive version | 3.1.3 on Hadoop 3.3.6 and JDK 8, as validated in Phase 1 |
| D7 | Pipeline selection interface | Keep the CLI. Add an interactive numbered menu when `-p` is omitted on a TTY. No TTY and no `-p` exits with code 2 |
| D8 | Experiment batch sizes | Headline 1,000,000 (4 batches) plus sweep 250,000 / 500,000 / 3,461,613 (14 / 7 / 1 batches) |
| D9 | Where the Git repo lives | Inside the Linux/WSL filesystem, with `.gitattributes` forcing LF. CSV exports are `-text` |
| D10 | Report authoring tool | Whatever the group already has (Word, Google Docs, Overleaf) exported to PDF. LaTeX only if already installed |
| D11 | **Personal paths in archived Phase 1 results** | **Open.** Two files contain absolute home paths with Linux usernames: `results/full_nasa/exports/runs.csv` (2 rows) and `results/live_verification/paired-retry.log` (3 lines). Choose before the first push: (1) keep, (2) sanitize in a later commit (history still holds them), (3) sanitize inside the snapshot commit before anything is pushed (clean history, but the `phase1-submitted` tag is then no longer byte-identical to what was submitted). Option 3 is the usual choice for a public repository |

### D1 in detail

- **Problem.** The PDF asks for *the* top 20 resources and for "final aggregated results". Per-batch top-20 lists cannot be combined: a path ranked 21st in every batch can be 1st overall, and distinct-host counts cannot be summed. Today the only correct dataset-wide Q2/Q3 answer needs a batch size of at least 3,461,613, which defeats batching.
- **Option A.** Keep per-batch snapshots as they are. After the last batch, **each engine** runs Q1–Q3 over all records it parsed in this run and stores them with `result_scope='final'`. Parsed records stay inside the engine (Mongo collection, Hive partitioned ORC table, Pig `BinStorage`, MR SequenceFiles).
  - Merging stays **inside the engine**, never in Python or PostgreSQL, because R23 forbids substituting another technology.
  - The final step runs **inside the timer** (R20). Its duration is stored as `runs.final_seconds`, and report tables show both the total and `runtime − final_seconds`, so the batch-size comparison stays honest.
  - Final rows carry `batch_id = N` ("cumulative through batch N").
  - Optional: with exactly one batch, the final result equals that batch's result, so the engine may skip the second pass. Decide in WP6 and state it in the report.
- **Option B.** Per-batch only. Document the limitation and add one single-batch experiment for the true global answers.
- **Check.** Final Q1/Q2/Q3 equal the independent reference over all processed lines for every batch size. On the full dataset they also equal the saved CSVs (`whole_period/q2_*.csv`, `q3_*.csv`) and the Q1 CSV from WP8.

### Rejected alternatives (so nobody re-opens them)

- Base64 framing for Pig: Pig has no built-in decoder.
- Transcoding input to UTF-8: it is a content conversion. 18 real log lines are invalid UTF-8 and would change.
- Plain Pig `TextLoader` or Hadoop `Text` decoding: same UTF-8 problem, and bare CR would split lines in test fixtures.
- Hadoop Streaming with a Python mapper: invites "Python did the processing" criticism (R23).
- YARN or HDFS, Hive 4, MySQL, a web UI, native Windows execution: extra risk, no extra requirement met.

---

## 5. Verified facts

### 5.1 Official data (verified twice by independent runs)

Downloaded from the exact PDF URLs. Compressed and raw SHA-256 values match `data/raw/manifest.json`.

| Property | Jul95 | Aug95 |
| --- | ---: | ---: |
| Lines | 1,891,715 | 1,569,898 |
| Final newline | **no** | yes |
| CRLF / bare CR / NUL / blank lines | 0 / 0 / 0 / 0 | 0 / 0 / 0 / 0 |
| Lines with bytes > 0x7F (all invalid UTF-8) | 8 | 10 |
| Lines with SOH (`\x01`) | 1 | 6 |
| Lines with a tab | 1 | 0 |

- **48 malformed** lines in total (20 Jul, 28 Aug) under the project's reference parser.
- 8 *valid* lines contain non-ASCII bytes (6 Jul, 2 Aug), all status 404, for example `/facts\xe9faq12.html`. Jul line 118,929 contains a `\x80` byte. So Pig and MR **must decode Latin-1** to group identically to Mongo and Hive.
- All 7 SOH lines are malformed even without the SOH rule, so the rule changes no official result. It only protects Hive's `\x01` delimiter.
- Tabs occur in a line, so Pig output must use `\x01` as delimiter.

### 5.2 Tools, downloads and checksums (verified)

| Tool | Where | Integrity |
| --- | --- | --- |
| NASA logs | `python -m nasa_etl.download_data` (about 37 MB) | SHA-256 pinned in `download_data.py` |
| Hive 3.1.3 (327 MB) | `scripts/manage.py configure` downloads it from `archive.apache.org`, which is **throttled to 30–100 KB/s**. A mirror, `https://repo.huaweicloud.com/apache/hive/hive-3.1.3/apache-hive-3.1.3-bin.tar.gz`, ran at about 7–9 MB/s and serves the identical 326,940,667 bytes | SHA-256 pinned in `manage.py`: `0c9b6a6359a7341b6029cc9347435ee7b379f93846f779d710b13f795b54bb16`. Download the mirror file into `work/tools/apache-hive-3.1.3-bin.tar.gz`; `configure` then verifies it before extracting |
| Pig 0.18.0 (469 MB) | `https://dlcdn.apache.org/pig/pig-0.18.0/pig-0.18.0.tar.gz` (about 6.6 MB/s). `archive.apache.org` gave 100 KB/s. Same 491,682,007 bytes | **Apache publishes only `.md5` and `.asc` for Pig 0.18.0 (no `.sha512`, the URL returns 404).** PGP verified: signature **good**, key fingerprint `D961 BBE2 8EF3 56AF 8ABD BB89 3A88 5284 EE04 E820` (Apache Pig release manager), keys from `https://downloads.apache.org/pig/KEYS`. Published MD5 matches. **SHA-256 to pin: `6845adb936a3c3bcc71451765953cae4103e410ba2f6c5a47cc9becade0a434a`** |
| Hadoop 3.3.6 | Reuse an existing install via `HADOOP_HOME`, or `configure` downloads 730 MB | SHA-512 pinned in `manage.py` |

- `pig-0.18.0-core-h3.jar` **exists** at the top level of the Pig tarball. Use that name in `javac -cp`.
- Verify the archive signature with a **throwaway keyring** (`GNUPGHOME=$(mktemp -d)`) so the user's own keyring is untouched.
- A third-party mirror is acceptable only because the digest is pinned and checked before extraction.

### 5.3 Pilot machine and results (Stage A, verified)

**Pilot environment (a reference, yours may differ):** Windows 11 host, WSL2 Ubuntu 24.04.5, Python 3.12.3, OpenJDK 8u514 with `javac` (apt), PostgreSQL 16.15 server (system cluster on 5432), MongoDB 8.0.38, Hadoop 3.3.6 pre-installed with an HDFS/YARN configuration, 16 logical CPUs, **7.4 GB RAM visible to WSL** (host 15.3 GB), no Pig, no Hive, no LaTeX.

**Stage A pilot results:**
- `env.sh` (Appendix A) fixes the Java 11 shell environment. Verified in a real interactive shell.
- Working copy, Git snapshot (byte-identical to the submitted Phase 1 tree), venv, Hive 3.1.3 configure (Derby metastore), private PostgreSQL on port 55432 and `mongod` (0.25 GB cache) all start cleanly with `setup_wsl.sh --skip-system`.
- Official NASA data downloaded and hash-verified.
- **All 26 tests pass with every live flag** (`ETL_TEST_POSTGRES=1 ETL_TEST_INTEGRATION=1 ETL_TEST_HIVE=1`) in about 39 s, **but only after the Hadoop conf fix** (pitfall 2). The first attempt passed 25 of 26 and failed on Hive.
- **Toolchain gate passed:** Pig `-x local` ran on Java 8 with Hadoop 3.3.6 and no HDFS/YARN contact (read 5 records, stored 4). `hadoop jar … wordcount` ran in LocalJobRunner mode. `PigStorage('\\u0001')` produced a real `\x01` delimiter. The Pig literal escapes `'\\S'`, `'\\['`, `'\\]'` reached the regex engine correctly.
- **`validate --sample` passed** ("ALL CHECKS PASSED"): sample (5 records), edge (54 records, 16 malformed) and empty inputs, Mongo and Hive agree with each other and with the independent reference. It took about 2 min. The 26-test run took about 33 s with no skips.
- **The Stage A gate on the pilot machine is therefore closed.** The executor must still repeat Stage A on their own machine (nothing from the pilot machine is shared).

### 5.4 Environment check (do this first, WP0 step 0)

```bash
lsb_release -ds; python3 --version            # need Python >= 3.11.4 with venv
ls /usr/lib/jvm | grep java-8; javac -version  # need OpenJDK 8 and javac
ls /usr/lib/postgresql/*/bin/initdb            # PostgreSQL server binaries (no system service needed)
mongod --version | head -1; mongosh --version  # MongoDB 7/8 and mongosh
ls -d ~/apps/hadoop-3.3.6 "$HADOOP_HOME" 2>&1  # Hadoop 3.3.6, or let configure download it
gpg --version | head -1                        # needed for the Pig signature check
nproc; free -g | head -2; df -h ~ | tail -1    # CPUs, RAM visible to Linux, free disk
grep -nE 'JAVA_HOME|HADOOP' ~/.bashrc          # look for variables that will override the project
grep -nE '^\s*export\s+JAVA_HOME' "$HADOOP_HOME/etc/hadoop/hadoop-env.sh" 2>/dev/null
```

If anything is missing: `sudo apt install openjdk-8-jdk-headless postgresql gnupg gawk` and the MongoDB repository per `scripts/setup_wsl.sh` (supports Ubuntu 22.04 and 24.04). The code uses `fcntl` and bash: **Linux or WSL only, never native Windows Python.**

### 5.5 Pitfalls found (each one cost time in the pilot)

1. **`~/.bashrc` can export `JAVA_HOME` (Java 11) and put Java 11 first on `PATH`.** `python-dotenv` never overrides existing variables, and `manage.py configure` aborts on its Java 8 check. Fix: `source scripts/env.sh` in every terminal.
2. **The Hadoop install's own `hadoop-env.sh` can hard-code `JAVA_HOME` (Java 11).** The `hadoop` launcher, and Hive's `bin/hive` which calls it, source that file and **override Java 8**. Hive 3.1.3 then fails with `AppClassLoader cannot be cast to URLClassLoader`. Fix: point `HADOOP_CONF_DIR` at a **project-owned conf dir without `hadoop-env.sh`**. Check with `hadoop envvars | grep JAVA_HOME`.
3. **A first `env.sh` that relied on `~/.bashrc` for Hadoop's `bin` on `PATH` broke non-interactive shells.** The final `env.sh` builds `PATH` itself.
4. **`archive.apache.org` is throttled.** Use the CDN and mirrors in §5.2 and start large downloads first, in the background.
5. **CSV exports are written with CRLF** (Python `csv` default). A blanket `eol=lf` rule rewrites archived evidence. Use `*.csv -text` until the exporter writes `\n` (WP6).
6. **A bare Hadoop conf dir gives `log4j.properties is not found`.** Copy Hadoop's `log4j.properties` into the project conf dir.
7. **The project path may contain spaces.** Hive's metastore setup needs a path without spaces, so work in a copy under the Linux home directory.
8. **Possible, not yet observed:** WSL may stop background daemons (mongod, private PostgreSQL) when no terminal is open. Always run `python scripts/manage.py start` first. It is idempotent.

---

## 6. Staged execution with review gates

### The review gate (identical for every stage)

A stage is done only when its gate passes. Do the five checks, log every finding in the findings log, fix it, and only then continue.

1. **PDF re-trace.** For every §3 row the stage touched, point at the file or output that now satisfies it.
2. **Tests.** Full suite with all live flags: `ETL_TEST_POSTGRES=1 ETL_TEST_INTEGRATION=1 ETL_TEST_HIVE=1 python -m unittest discover -v` (plus `ETL_TEST_PIG=1`/`ETL_TEST_MAPREDUCE=1` once they exist), then `python -m nasa_etl.validate --sample`. Zero failures and **zero unexplained skips**. Keep the logs under `results/phase2_*/`.
3. **Anomaly sweep.** Look for: engine lists hard-coded to `('mongo','hive')`; stale "Phase 1" wording; docs or README claims that no longer match the CLI; numbers that do not add up; tests that pass for the wrong reason; leftover files; `git status` surprises. Cross-check any figure that appears in more than one place.
4. **Identifier sweep.** Search everything that will go into Git or the report for personal data: `grep -rnE '/home/[a-z]|/Users/|@[a-z0-9-]+\.[a-z]{2,}|password|token|secret' --exclude-dir=.git --exclude-dir=.venv --exclude-dir=work .` and the text of the PDFs (`pdftotext`, `pdfinfo`). Apply decision D11. `.env`, `work/` and raw logs must never be tracked.
5. **Direction check.** Does this stage's output give the next stage what it needs? Is the plan still right? Are you inside the effort budget? Write one paragraph.

### Stages

| Stage | Goal | WPs | Exit criteria (besides the gate) |
| --- | --- | --- | --- |
| **A** | Machine ready, repo baseline, toolchain proven | WP0, WP0b | 26/26 tests and `validate --sample` pass on the **unchanged** Phase 1 code. Pig and `hadoop jar` smoke tests pass. Baseline logs saved |
| **B** | Foundation refactor | WP1, WP2 | Config skips engine sections by default, all call sites and tests updated, shared Hadoop helpers, Hive running under the shared environment. Phase 1 results unchanged |
| **C** | Pig and MapReduce | WP3, WP4, WP5 | Both pass sample, edge and empty validation and match Hive and Mongo row for row. Then a 100,000-record prefix run on all four |
| **D** | Dataset-wide results (**needs D1**) | WP6 | Final rows equal the reference and whole-period CSVs for every batch size tested. Per-batch rows still equal the archived Phase 1 exports |
| **E** | Interface, verification, benchmark | WP7, WP8, WP9 | Menu works, report shows the metadata table, all four engines in `validate` and `benchmark`, Q1 oracle generated |
| **F** | Experiments | E-pre, E0–E3 | Every reported timing was validated against the reference. Input hashes unchanged |
| **G** | Report, docs, video, submission | WP10, WP11 | §11 checklist complete. Final audit |

---

## 7. Work package specifications

Effort: WP0 2.5 h, WP0b 1.5, WP1 2.5, WP2 2, WP3 3, WP4 5, WP5 5, WP6 6, WP7 2, WP8 3.5, WP9 1, WP10 6, WP11 3. **Total about 43 h plus about 7 h contingency (about 50 h)**, plus 6–8 h of unattended experiment time. Dropping WP6 (Option B) saves about 6 h.

After every WP: unit tests stay green. After any change touching Hive or Mongo: `validate --sample` must also pass.

### WP0: Environment and repository baseline (Stage A) · 2.5 h plus downloads

0. Run the §5.4 environment check.
1. **Working copy without spaces in the path**, on the Linux filesystem:
   `cp -a "<path to the Phase 1 submission folder>" ~/nasa-etl && cd ~/nasa-etl`. Windows drives show every file as mode 777, so normalise (`find . -type f -exec chmod 644 {} +`, directories 755, `scripts/*.sh` and `scripts/*.py` 755) before the first commit.
2. **Git (D9, D11).** In the working copy: a first commit of `.gitattributes` (Appendix A), then `git init`, commit the untouched tree, tag `phase1-submitted`, **check the snapshot is byte-identical** to the original (`cmp` every tracked file). Set a repo-local `user.name` and `user.email` if none are configured. Create the remote and push only after D11 is decided.
3. **Do not install a PostgreSQL service** if server binaries exist. `PG_MANAGED=1` (the `.env.example` default) starts a private cluster on port 55432 with `initdb`/`pg_ctl` from `/usr/lib/postgresql/*/bin`.
4. **Create `scripts/env.sh`** (Appendix A) and `source scripts/env.sh` in **every** new terminal, including the video.
5. **Start the big downloads now, in the background** (§5.2): Hive tarball into `work/tools/` (mirror, digest-checked), Pig tarball plus `.asc` and `KEYS` into `work/tools/`.
6. `source scripts/env.sh && bash scripts/setup_wsl.sh --skip-system` (venv, Hive configure, private PostgreSQL, mongod).
7. `python -m nasa_etl.download_data` then `--check`.
8. **Baseline proof**, saved under `results/phase2_baseline/`: `ETL_TEST_POSTGRES=1 ETL_TEST_INTEGRATION=1 ETL_TEST_HIVE=1 python -m unittest discover -v` and `python -m nasa_etl.validate --sample`.

### WP0b: Toolchain gate (Stage A) · 1.5 h

Nothing from Stage B on starts until all four pass.

1. **Verify Pig:** `gpg --import pig-KEYS`, `gpg --verify pig-0.18.0.tar.gz.asc pig-0.18.0.tar.gz` (throwaway `GNUPGHOME`), compare the MD5, compute SHA-256 and compare with §5.2. **Leave the tarball unextracted in `work/tools/`** so WP3's pinned-digest extraction can verify it.
2. **Throwaway extraction** to `~/pig-gate/`. Confirm `pig-0.18.0-core-h3.jar`.
3. **Pig smoke test:** `pig -x local` over `data/samples/sample.log`, with `HADOOP_CONF_DIR` set to a conf dir containing only `core-site.xml` (`fs.defaultFS=file:///`) and `mapred-site.xml` (`mapreduce.framework.name=local`). A `TextLoader`, `REGEX_EXTRACT_ALL`, `FILTER` and `STORE … PigStorage('\\u0001')` script should read 5 records and store 4, with `\x01` delimiters and no HDFS/YARN contact.
4. **MapReduce smoke test:** `hadoop jar $HADOOP_HOME/share/hadoop/mapreduce/hadoop-mapreduce-examples-3.3.6.jar wordcount -D fs.defaultFS=file:/// -D mapreduce.framework.name=local <in> <out>`.
5. Save versions and output under `results/phase2_baseline/`. (Use `pig -version 2>&1 | grep -i 'apache pig version'` and `hadoop version | head -1`.)

If Pig 0.18.0 cannot run on this Hadoop, stop and raise it. Options are Pig 0.17.0 or the `-hadoop2` tarball.

### WP1: Generalize configuration and the registry (Stage B) · 2.5 h

- `nasa_etl/pipelines/__init__.py`: remove the Phase 2 extension-hook block (lines 17–18). Add `ENGINE_SECTIONS = ("hive", "mongo", "pig", "mapreduce")`. Delete `NotImplementedPipeline` from `base.py`.
- `config.load_config(path, *, exclude=(), engine=None)`: **skip every engine section except the requested one.** With no `engine=`, all four are skipped, so unset `${PIG_HOME}` or `${HIVE_HOME}` never matter to tools that need only PostgreSQL. `exclude` keeps working. Plugin engines keep their behaviour.
- **Update every call site** (the hard-coded `exclude=…` is now redundant):
  - `nasa_etl/report.py:106`, `compare_runs.py:62`, `validate.py:68`, `scripts/export_results.py:21`, `scripts/manage.py:204` and `:323`.
  - `scripts/benchmark.py:64` works unchanged (it needs only `input`). Use `load_config(engine=…)` where engine settings are needed.
  - **Tests that would break:** `tests/test_integration.py:28` becomes `load_config(engine='hive', exclude=('postgres',))`, `:57` becomes `load_config(engine='mongo')`, and `tests/test_postgres.py:12` drops its exclude.
  - `.github/workflows/tests.yml`: no `PIG_HOME` needed once the above is done.
- `config/default.yaml`: add a `pig:` section (`home: ${PIG_HOME}`, script paths, `heap_mb`, `timeout_seconds`), a `mapreduce:` section (`hadoop: ${HADOOP_HOME}/bin/hadoop`, `jar`, `heap_mb`, `timeout_seconds`) and a shared `hadoop_conf_dir: ./work/hadoop-conf`.
- **Tests:** replace `test_phase_two_hooks_fail_clearly` with "all four names resolve to real `BasePipeline` subclasses". New: `load_config(engine=X)` works with only X's variables set; `load_config()` works with none. Keep `test_missing_config_variable_names_only_the_variable` and `test_cli_input_uses_cwd_and_config_input_uses_project_root` passing unchanged.
- Reword stale "Phase 1" text as files are touched: `nasa_etl/__init__.py:1`, `main.py:42`, `pipelines/__init__.py:8-9,18`, `base.py:88`, `queries.hql:1`, `tests/test_core.py:39`.

### WP2: Shared Hadoop-family helpers (Stage B) · 2 h

New `nasa_etl/pipelines/hadoop_common.py`:
- `write_raw_chunk(path, lines) -> count`: exact original bytes, LF after every line. Handle the missing final newline in Jul95.
- `read_delimited(dir)`: moved verbatim from `HivePipeline._read`, so Hive, Pig and MR share one `\x01` reader.
- `hadoop_env(cfg)`: subprocess environment with `JAVA_HOME` (Java 8), Java 8 first on `PATH`, `HADOOP_HOME`, **`HADOOP_CONF_DIR`**, `TZ=UTC`, and an identical heap (`HADOOP_CLIENT_OPTS=-Xmx768m`, `PIG_HEAPSIZE=768`).
- `check_java8(env)`: in `setup()`, outside the timer. Fail with a clear message, not a Hive stack trace.
- `run_logged(cmd, log_path, timeout)`: same failure and diagnostics behaviour as Hive. The work directory is kept on failure.
- `manage.py configure` writes `work/hadoop-conf/{core-site,mapred-site}.xml` and copies Hadoop's `log4j.properties` (this replaces the stop-gap generation in `env.sh`).
- **Hive adopts `hadoop_env`** so all three Hadoop-family engines run under an identical environment. **Gate:** after this switch `validate --sample` and a 100,000-record prefix run must still match the reference.
- Tests: byte round-trip including `\xff`, `\r` and the missing final newline. Hive's existing reader test keeps passing against the moved function.

### WP3: Java module and Pig provisioning (Stage C) · 3 h

- `java/nasa/etl/LfLatin1LineLoader.java` (Pig `LoadFunc`, D2), `NasaBatchJob.java` (MR driver, Mapper, Reducer, D4) and, with D1-A, `NasaFinalJob.java` reusing the same Reducer.
- **One literal copy of the regex** in Java, Pig, HQL and Mongo Python. Reviewers should see real Pig and Java code. The extended unit test proves the four copies are identical after un-escaping.
- Built by `manage.py configure`: `javac -source 8 -target 8 -cp "$(hadoop classpath):$PIG_HOME/pig-0.18.0-core-h3.jar"` → `work/build/nasa-etl-hadoop.jar`. Building happens at setup, never in the timed window.
- **Pig provisioning:** add `"pig-0.18.0": ("sha256", "6845adb9…a434a")` (full digest in §5.2) to `TOOL_HASHES` in `scripts/manage.py`, with a comment: "PGP-verified against Apache's KEYS on <date>; Apache publishes no SHA-2 sidecar for 0.18.0". Add a `tool_dir("PIG_HOME", "pig-0.18.0", url)` call to `configure`; it verifies a cached tarball before extracting. `configure` then writes `PIG_HOME` to `.env`. Check that `tarfile.extractall(filter="data")` accepts the Pig archive.
- **Fallback mirrors:** let `tool_dir` try a second URL when the first is too slow or fails (the digest check keeps it safe).
- **Java validity rules:** `Pattern.matcher(line).matches()`; NUL or SOH ⇒ malformed; `LocalDate.of(y,m,d)` throwing ⇒ malformed (proleptic Gregorian, same as Mongo and Python); `-` or missing bytes ⇒ 0 before `Long.parseLong`; error ⇔ `400 ≤ status ≤ 599`; rate = `(double) err / total`.
- Q2 top 20: bounded `TreeSet` ordered by (count desc, path asc via `String.compareTo`, which equals code-point order for Latin-1 and matches Hive, Mongo `simple` collation and PostgreSQL `"C"`).
- One reducer and one input split (`split.minsize = Long.MAX_VALUE`), so the Q2 top 20 is global within the batch and custom-delimiter split edge cases disappear.

### WP4: Pig pipeline (Stage C) · 5 h

`nasa_etl/pipelines/pig_pipeline.py` plus `nasa_etl/pipelines/pig/batch.pig` (and `final.pig` under D1-A), invoked as `pig -x local -param chunk=… -param out=… batch.pig` under the WP2 environment.

Skeleton:

```pig
REGISTER '$jar';
raw   = LOAD '$chunk' USING nasa.etl.LfLatin1LineLoader() AS (line:chararray);
m     = FOREACH raw GENERATE line, REGEX_EXTRACT_ALL(line, '<same regex>') AS f;
p     = FOREACH m GENERATE f.$0 AS host, /* day,mon,year,hh,mm,ss → ts, log_date, log_hour */
        f.$7 AS http_method, f.$8 AS resource_path, f.$9 AS protocol_version,
        (int)f.$10 AS status_code,
        (f.$11 IS NULL OR f.$11 == '-' ? 0L : (long)f.$11) AS bytes_transferred,
        (f IS NOT NULL AND NOT (line MATCHES '(?s).*[\\u0000\\u0001].*')
           AND /* day <= days_in_month(month, leap(year)) via CASE */ ... ? 1 : 0) AS is_valid;
stats = FOREACH (GROUP p ALL) GENERATE COUNT_STAR(p), COUNT_STAR(p) - SUM(p.is_valid);
valid = FILTER p BY is_valid == 1;
-- Q1: GROUP BY (log_date,status_code) → COUNT_STAR, SUM(bytes)
-- Q2: GROUP BY resource_path { h = DISTINCT valid.host; } → ORDER BY count DESC, path ASC → LIMIT 20
-- Q3: GROUP BY (log_date,log_hour) { e = FILTER … status 400–599; eh = DISTINCT e.host; }
--     rate = (double)err / (double)total
STORE stats/q1/q2/q3 INTO '$out/…' USING PigStorage('\\u0001');
```

Easy-to-get-wrong rules, each covered by a test:
- `COUNT` skips tuples whose first field is null: use `COUNT_STAR`.
- `long / long` truncates: cast to `double`.
- Calendar validity uses explicit leap-year arithmetic (`y%4==0 AND y%100!=0 OR y%400==0`), not `ToDate`, which throws and fails the job on 31 Feb.
- The protocol group is null when absent, as expected.
- A blank line must come back from the loader as `""` and be counted malformed.
- Outputs are `\x01`-delimited because paths can contain tabs. Pig writes nulls as empty text where Hive writes `\N`. This is harmless because Q1–Q3 outputs have no null columns.
- **Literal escaping is verified in the pilot:** inside Pig single-quoted strings write `\\S`, `\\[`, `\\]` and `\\u0001` (double backslash). Re-check every construct the real regex uses (`\z`, `{3}`, `(?: …)`) in an actual run.

**Checks:** `validate --sample --engines pig`; Pig vs Hive vs Mongo `compare_runs`; the regex-identity test; a new opt-in `ETL_TEST_PIG=1` test reusing `boundary_records()`.

### WP5: MapReduce pipeline (Stage C) · 5 h

`nasa_etl/pipelines/mapreduce_pipeline.py` runs `hadoop jar work/build/nasa-etl-hadoop.jar nasa.etl.NasaBatchJob -D fs.defaultFS=file:/// -D mapreduce.framework.name=local -D hadoop.tmp.dir=<run work>/tmp <chunk> <out>` and reads `stats`, `q1`, `q2`, `q3` with `read_delimited`.
- The Mapper parses each line and emits tagged keys `1|date|status`, `2|path`, `3|date|hour`. The single Reducer computes Q1, Q2 (host HashSet plus bounded top 20 with the same tie-break) and Q3, writing through `MultipleOutputs` to `q1/q2/q3`. Counters `RECORDS`/`MALFORMED` are written by the driver to a `stats` file in the same `\x01` format.
- **Checks:** same as WP4 with `ETL_TEST_MAPREDUCE=1`; the `RECORDS` counter equals the controller's batch size; output matches `Q*_SCHEMA` through `normalize()`.

### WP6: Final dataset-wide results (Stage D, needs D1-A) · 6 h

**Schema (`sql/schema.sql`).** The file is re-applied on every `validate` run (`--init-db`) and by `manage.py start`, so **every statement must be a no-op the second time.**
- `ALTER TABLE q1/q2/q3 ADD COLUMN IF NOT EXISTS result_scope TEXT NOT NULL DEFAULT 'batch'`; the `CHECK (result_scope IN ('batch','final'))` is added inside a `DO` block that tests `pg_constraint` first.
- **New unique objects with new names** (`uq_q1_group_v2`, `uq_q3_group_v2`, and an `EXCLUDE USING hash` constraint `uq_q2_group_v2`), each including `result_scope`. A one-time `DO` block drops the old `uq_q1_group`, `uq_q3_group`, `uq_q2_group` **only if they exist**. **Delete the old `CREATE UNIQUE INDEX IF NOT EXISTS uq_q1_group` / `uq_q3_group` lines from the file**, or they come back on every apply and a final row for batch N collides with batch N's own row.
- `runs.final_seconds NUMERIC(12,3)`. Existing rows default to `'batch'`.

**`BasePipeline`:** optional hook `finalize(last_batch_id)`, called by `main.execute` after the last batch and **before** the runtime timer stops. Final rows are written in one transaction. The controller times the call as `final_seconds`.

**Engines:**
- **Mongo:** parse with `$merge` into one run-scoped `parsed_<uuid>` collection (index `batch_id`) instead of a per-batch `$out`. *Verified:* `$merge` works on MongoDB 8.0.38 even when the parse stage projects `_id: 0`. Per-batch Q1–Q3 add `{"$match": {"batch_id": k}}`; final queries omit it. `cleanup_batch` must stop dropping `parsed` after each batch.
- **Hive:** a run-scoped ORC table `parsed_<uuid>` `PARTITIONED BY (batch_id)` replaces `TEMPORARY parsed_all`. **Create it EXTERNAL or with `TBLPROPERTIES('transactional'='false')`**, because the project uses `DummyTxnManager` and an ACID table would break. Per-batch queries filter on the partition; `final.hql` scans the table. Drop it at teardown, keep it on failure. The shared Derby metastore makes it visible across the per-batch beeline sessions.
- **Pig:** `STORE valid INTO 'parsed/batch_$k' USING BinStorage()`; `final.pig` loads `parsed/batch_*`.
- **MR:** the Mapper also writes parsed valid records to a SequenceFile named output; `NasaFinalJob` reads them with the same Reducer.

**Consumers to update:** `db.write_final`; `report` (final section first, per-batch behind `--batch-id`/`--all-batches`, keeping existing flags because `test_readme.py` checks them); `compare_runs.snapshot`; `validate.check_reference` (reference over all processed lines, honouring `--max-batches`); `export_results` (scope column, and **write `lineterminator="\n"`**, then drop the `*.csv -text` rule for new files); `scripts/check_q1.awk` (WP8).

**Regression proof:** per-batch rows of Hive and Mongo on the full dataset at batch size 1,000,000 equal the archived `results/full_nasa/exports/*.csv` (**compare data columns only**, not `run_id` or `recorded_at`); final rows equal the Python reference and the whole-period CSVs.

### WP7: Interface and report (Stage E) · 2 h

- Interactive menu (D7) in `main.py`; `--pipeline` no longer `required=True`; the menu runs **before** `load_config(engine=…)`. Unit test with mocked stdin; no TTY without `-p` exits 2.
- Report header becomes an **Execution metadata** table:

  | pipeline | query name | run ID | batch ID | batch size | process s | run runtime s | final s | avg batch size |
  | --- | --- | --- | --- | --- | --- | --- | --- | --- |

  One row per batch, plus malformed count and status. Each result table title names its query (`Q1 Daily Traffic` …).

### WP8: Verification additions (Stage E) · 3.5 h

- `test_native_regexes_match` covers HQL, Mongo, Pig and Java.
- Edge fixture additions: a valid line with a `\x80` byte in its path (mirrors real Jul line 118,929); a valid line ending in `\x01` junk; **`29/Feb/1500` as an experiment only**: Python and Mongo treat 1500 as non-leap. If all four engines agree, keep it. If Hive disagrees, **remove the fixture, do not change the validated HQL**, and record the finding under limitations.
- `validate`, `scenario` and `check_q1.awk` default to all four engines in one fixed order; `compare()` checks all four pairwise against the first.
- **Q1 whole-period oracle:** `results/full_nasa/whole_period/` holds only Q2 and Q3 CSVs. Generate `q1_daily_traffic.csv` from the Python reference over all 3,461,613 lines (288 date/status groups) and cross-check it with `check_q1.awk` on the raw files.
- **`scripts/check_q1.awk`:** it is hard-wired to `mongo` and `hive` (lines 10 and 24–26) and to fixed column positions, and sums every row it reads. Make it read the CSV header, loop over the engines found, and sum only rows with `result_scope == 'batch'`.
- Full-dataset proof for every engine; run `download_data --check` before and after.
- Keep GitHub Actions offline-only for Pig and MR (no Hadoop on runners) and say so in `docs/TEST_RESULTS.md`.

### WP9: Benchmark runner for four engines (Stage E) · 1 h

`scripts/benchmark.py`: replace the hard-coded `('mongo','hive')` in `summarize`, `batch_costs` and `main` with an `--engines` list; rotate engine order each trial (4-cycle); record `final_seconds` and fit `batch_costs` on `runtime − final_seconds`; keep recording the environment.

### WP10: Documentation and the compact report (Stage G) · 6 h

Update `README.md` (four pipelines, `scripts/env.sh`, menu, Linux/WSL-only note, "run `manage.py start` first"), `docs/DEMO_GUIDE.md`, `docs/TEST_RESULTS.md` (new Phase 2 section with dates, versions, run IDs). Keep `test_readme.py` passing (it checks README links and flags). Write the report (D10) and export `docs/PHASE2_REPORT.pdf`. The Phase 1 PDFs stay as history.

### WP11: Video (Stage G) · 3 h including rehearsal. See §10.

---

## 8. Experiment protocol (Stage F)

| ID | Purpose | Inputs | Engines | Batch size | Repeats |
| --- | --- | --- | --- | --- | --- |
| E0 | Equivalence on fixtures | sample (5), edge (54+), empty | all 4 | 2 / 1000 / 2 | 1 |
| E-pre | Time estimate before scheduling | first 100,000 July records | all 4 | 100,000 | 1 |
| E1 | **Correctness on the full dataset** | Jul + Aug, 3,461,613 records | all 4 | 1,000,000 | part of E2 |
| E2 | **Runtime comparison (headline)** | full | all 4, rotated order | 1,000,000 | **3** (median, min, max) |
| E3 | Batching behaviour | full | all 4 | 250,000 · 500,000 · 3,461,613 | 1 each, stated as single observations |

**Fairness rules (write them into the report):**
- Same machine, idle apart from the services; one engine at a time; close other heavy applications.
- Do not change the VM or WSL memory limit between experiments. If you raise it, do it before E-pre and record it.
- Same JDK 8 and heap (`-Xmx768m`) for Hive, Pig and MR. If one runs out of memory, raise all three and report it.
- MongoDB keeps its 0.25 GB cache setting; `mongod` and PostgreSQL stay running idle in every run, as in Phase 1.
- Working copy and engine data on the Linux filesystem, never on a mounted Windows drive.
- Every run is validated against the reference. No unverified time is ever reported.
- Same runtime window for all engines (R20). Setup, downloads and jar building are outside it.
- Tables show total runtime and `runtime − final_seconds`.

E-pre decides whether E2 needs an overnight slot. Phase 1 reference: Mongo about 5 min (286.5 s), Hive about 13 min (781.7 s) for one full run.

---

## 9. Compact report outline (6–8 pages, PDF)

| Section | Content |
| --- | --- |
| 1. Architecture | One diagram: controller → registry → 4 engines → PostgreSQL → reporter |
| 2. Parsing and ETL | Shared regex, validity rules (calendar, NUL/SOH, `-`→0), the 9 fields, malformed handling, the §5.1 data facts |
| 3. Pipeline-specific decisions | Hive (Base64 framing, ORC, Derby lock), Mongo (raw docs → `$regexFind` → `$merge`), Pig (LF/Latin-1 loader only reads lines, nested DISTINCT, BinStorage), MR (tagged keys, single reducer, counters). Why Python never parses fields. One sentence that Hive's Base64 framing is a lossless container, not preprocessing |
| 4. Query implementation | Q1–Q3 side by side in HiveQL, Mongo, Pig and Java. Tie-break, error range, rate rounded once in PostgreSQL |
| 5. Batching and timing | IDs, short final batch, averaging, per-batch vs final scope (D1), timer boundaries, `final_seconds` |
| 6. Result schema | Tables, keys, `result_scope`. `sql/schema.sql` and `nasa_etl/db.py` are the load scripts |
| 7. Experiments and comparison | E1–E3 tables, one runtime chart, and a comparison table: **correctness / runtime / difficulty of implementation / suitability for semi-structured log analytics** |
| 8. Limitations | Local mode only, single machine, memory limit, few repeats in E3, any calendar finding from WP8 |
| Appendix | Git link, reproduce commands, environment versions, Pig provenance note |

---

## 10. Video plan (live; all members on webcam with names)

Give each segment to a different member. 12–15 minutes.
1. **Intro (1 min):** names on screen, problem, architecture slide.
2. **Design (2–3 min):** parsing rules, equivalence strategy, schema.
3. **Live demo (6–8 min), not screenshots:**
   - In a Linux terminal: `source scripts/env.sh`, `python scripts/manage.py start`, then `python -m nasa_etl -i data/raw/NASA_access_log_Jul95 -b 10000 --max-batches 2` with no `-p`. The **menu appears. Choose Pig.**
   - `psql`: show `q2_top_resources` rows with `pipeline_name, run_id, batch_id, recorded_at`.
   - `python -m nasa_etl.report --run-id …`: runtime, batch IDs, batch sizes, average batch size.
   - Repeat with **MapReduce**, then `compare_runs` for Pig vs MapReduce. Optionally a full MongoDB run (about 5 min).
4. **Results (2 min):** E1–E3 tables, produced by the same tool and reproducible from the Git repo.
5. **Comparison and lessons (1–2 min, all members).**

**Pre-flight:** services started; `env.sh` sourced and `java -version` says 1.8; large font; one full rehearsal recorded; no `.env` or password on screen; every member's name and webcam visible.

---

## 11. Final submission checklist (R27)

- [ ] Git repo pushed, tags `phase1-submitted` and `phase2-final`, `.gitattributes` committed, link in the report and the submission form.
- [ ] Source and scripts for all 4 pipelines (`nasa_etl/`, `java/`, `scripts/`).
- [ ] `sql/schema.sql` and `nasa_etl/db.py` named in the README as the schema and load scripts.
- [ ] `docs/PHASE2_REPORT.pdf`.
- [ ] Video link or file in the format the instructor asked for.
- [ ] Sample outputs under `results/phase2/` (exports, reports, `results.json`, benchmark JSON) and `results/full_nasa/whole_period/q1_daily_traffic.csv`.
- [ ] `download_data --check` passes after all experiments. No raw logs, `.env` or personal paths in Git (D11 applied).
- [ ] `results/phase2_baseline/` committed (versions, Pig provenance, baseline logs).

---

## 12. Risks

| Risk | Likelihood | Mitigation |
| --- | --- | --- |
| Shell or Hadoop config forces Java 11 (§5.5 pitfalls 1–2) | **High** (hit in the pilot) | `env.sh`, project `HADOOP_CONF_DIR`, `check_java8` in `setup()` |
| Pig or `hadoop jar` fails in local mode on a different machine | Medium | WP0b gate before any code |
| Slow downloads (Hive, Pig, Hadoop) | High | §5.2 mirrors, background downloads first |
| CRLF breaks shell scripts or alters archived CSVs | Medium | D9, `.gitattributes` |
| WP1 breaks tests or CI | Medium | WP1 lists every call site and test |
| Pig literal escaping changes the regex | Medium | Identity test, edge fixture, cross-engine compare |
| Silent record loss or duplication (CR, splits, blank lines) | Medium | `records == input_count` guard, single split, LF-only delimiter, `boundary_records()` live tests |
| D1 regresses Hive or Mongo | Medium | Compare data columns with the archived exports before merging WP6 |
| JVM out of memory (about 7 GB of RAM) | Low | Pig spills bags; raise all JVM heaps equally and report it |
| Experiments take too long | Medium | E-pre estimate, E2 overnight, E3 single repeats |
| Graders read Mongo raw-line documents or Hive Base64 as "preprocessing" | Low–medium | Report §3: lossless container of the unparsed line; parsing happens only in the engine. Pig and MR use plain raw slices |
| Personal paths in a public repository | Medium | Decide D11 before the first push |

## 13. Deliberately not doing

- Changing the parsing or validity rules (Phase 1 validated them on the full data).
- Native Windows execution, YARN or HDFS, Hive 4, MySQL, a web UI.
- The MongoDB `$facet` optimization noted in Phase 1 (one engine only, unverified).
- Merging batch results in Python or SQL (R23).

---

## Appendix A: files to create

**`scripts/env.sh`** (tested in the pilot with `HADOOP_HOME=$HOME/apps/hadoop-3.3.6`). Adjust the Java and Hadoop paths to your machine, then `source` it from the project root.

```bash
# Source this file (do not execute it) from the project root, before EVERY command:  source scripts/env.sh
_nasa_java8=/usr/lib/jvm/java-8-openjdk-amd64
if [ ! -x "$_nasa_java8/bin/java" ]; then
    echo "env.sh: Java 8 not found at $_nasa_java8" >&2; return 1 2>/dev/null || exit 1
fi
export HADOOP_HOME="${NASA_HADOOP_HOME:-$HOME/apps/hadoop-3.3.6}"
# Rebuild PATH without jdk11/Hadoop entries from ~/.bashrc; Java 8 and Hadoop first.
_nasa_path=$(printf '%s' "$PATH" | tr ':' '\n' | grep -v -e '/jdk11/bin$' -e '/hadoop-3.3.6/bin$' -e '/hadoop-3.3.6/sbin$' | paste -sd: -)
export JAVA_HOME="$_nasa_java8"
export PATH="$JAVA_HOME/bin:$HADOOP_HOME/bin:$_nasa_path"
# Project-owned local-mode Hadoop conf. REQUIRED: hadoop-env.sh in the Hadoop install may hard-code JAVA_HOME=jdk11.
_nasa_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export HADOOP_CONF_DIR="$_nasa_root/work/hadoop-conf"
if [ ! -f "$HADOOP_CONF_DIR/core-site.xml" ]; then
    mkdir -p "$HADOOP_CONF_DIR" "$_nasa_root/work/hadoop-tmp"
    cat > "$HADOOP_CONF_DIR/core-site.xml" <<EOF
<?xml version="1.0"?>
<configuration>
  <property><name>fs.defaultFS</name><value>file:///</value></property>
  <property><name>hadoop.tmp.dir</name><value>$_nasa_root/work/hadoop-tmp</value></property>
</configuration>
EOF
    cat > "$HADOOP_CONF_DIR/mapred-site.xml" <<'EOF'
<?xml version="1.0"?>
<configuration>
  <property><name>mapreduce.framework.name</name><value>local</value></property>
</configuration>
EOF
    cp "$HADOOP_HOME/etc/hadoop/log4j.properties" "$HADOOP_CONF_DIR/" 2>/dev/null || true
fi
unset HIVE_HOME PIG_HOME HIVE_CONF_DIR   # manage.py configure writes these into .env
unset _nasa_java8 _nasa_path _nasa_root
echo "env.sh: $(java -version 2>&1 | head -1) | HADOOP_HOME=$HADOOP_HOME"
```

**`.gitattributes`** (first commit):

```
* text=auto eol=lf
*.sh text eol=lf
*.awk text eol=lf
*.hql text eol=lf
*.pig text eol=lf
*.java text eol=lf
# Phase 1 exports were written by csv.writer (CRLF). Keep them byte-for-byte.
*.csv -text
*.pdf binary
*.png binary
*.jar binary
```

## Appendix B: findings log (template and pilot results)

Columns: `# | Stage | Finding | Severity | Fix | Status`.

| # | Stage | Finding | Severity | Fix | Status |
| --- | --- | --- | --- | --- | --- |
| F1 | A | Archived CSV exports have CRLF; `eol=lf` would rewrite them | Medium | `*.csv -text`; exporter fix in WP6 | Mitigated |
| F2 | A | Two files contain personal home paths (D11) | Medium | Decide D11 before the first push | **Open** |
| F3 | A | `env.sh` without Hadoop on `PATH` fails in non-interactive shells | Medium | `env.sh` builds `PATH` itself | Fixed |
| F4 | A | `archive.apache.org` throttled | Medium | CDN and digest-checked mirrors; add fallback URL in WP3 | Fixed |
| F5 | A | Stale "Phase 1" wording in 6 files | Low | Reword in WP1/WP7 | Open |
| F6 | A | Bare Hadoop conf warns about `log4j.properties` | Low | Copy it (WP2) | Stop-gap in `env.sh` |
| F7 | A | Pig provenance recorded (PGP good, digest, jar name) | Info | Pin in WP3 | Recorded |
| F9 | A | Hadoop's `hadoop-env.sh` forced Java 11 and broke Hive (25/26 tests) | **High** | Project-owned `HADOOP_CONF_DIR` | Fixed (26/26) |
| F10 | A | Possible: daemons stop when WSL is idle | Low | Always `manage.py start` first | Unverified |
| F11 | A | Baseline after the fixes: 26/26 tests, `validate --sample` printed `ALL CHECKS PASSED` | Info | — | Pilot closed |

Treat Stage A as **not closed on your machine** until your own run prints the same results.
