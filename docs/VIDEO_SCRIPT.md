# Video script: what each person does and says

Companion to [VIDEO_DEMO_GUIDE.md](VIDEO_DEMO_GUIDE.md) (setup, rehearsal, error table). This file is the script to read from.

**How to read it.** `DO` is what you type or press. `SAY` is what you say out loud; use your own words if you like, but keep every number and every point. `POINT` is what to show on screen. `CODE` means show a file in your editor next to the terminal. Replace `[your name]` with your real name.

**Start state.** Terminal open in the project, `bash run.sh` running, main menu visible, status line says `PostgreSQL: connected`. Editor open on the project. All four members on camera with real names visible.

**Same answers for every run:** engine as told, Data `2`, Records per batch `10000`, Scope Enter, Start Enter.

## Equal weight for every member

Every member presents the same four things: **one engine** (how it is built, shown in code, and a live run), **one core requirement** of the demo, **one lesson**, and the introduction. Nobody presents only a side topic.

| Member | Engine (code + live run) | Core requirement they own | Minutes |
| --- | --- | --- | --- |
| 1 | **Apache Pig** | Architecture and the **pipeline selection interface**; the **report** with runtime and batch statistics | 4 |
| 2 | **Hadoop MapReduce** | **Equivalence design** (one regex, independent reference, tests); **error handling** | 4 |
| 3 | **MongoDB** | **Storage in PostgreSQL** (real `psql`, live SQL) | 4 |
| 4 | **Apache Hive** | **Proof of equivalence** (comparison PASS) and the **full-dataset results** | 4 |

Plus 1 minute of introductions and 1.5 minutes of lessons, shared equally. Total: about 18 minutes.

The runs happen in this order: Pig, MapReduce, MongoDB, Hive. Hive goes last because the comparison needs all four runs.

---

## Requirement coverage: every point in the project statement

| # | Requirement (project statement) | Where it is satisfied | Who | Proof on screen |
| --- | --- | --- | --- | --- |
| 1 | A **live demonstration of the tool** | Every engine is started and finished on camera; nothing is pasted in | 1, 2, 3, 4 | Progress lines and the `Run N finished` box |
| 2 | Show the **interface for pipeline selection** | Main menu option 1: the four-engine menu with descriptions; invalid input is rejected | 1 | Menu with Pig, MapReduce, MongoDB, Hive |
| 3 | **Execution of at least one run** | Four runs, one per member, identical settings | 1, 2, 3, 4 | Four `Run N finished` boxes |
| 4 | **Generation of results** | Q1 daily traffic, Q2 top 20 resources, Q3 hourly errors, per batch and for the whole run | 1 | The FINAL tables in the report |
| 5 | **Storage of the aggregated output in PostgreSQL** | Option 6 opens the real `psql`; stored rows, schema, and the member's own SQL | 3 | `psql` command line, `q2_top_resources` rows, `\d runs` |
| 6 | **Reporting output with runtime and batch statistics** | Report: run runtime, final-step seconds, per-batch size, malformed count, processing seconds, average batch size | 1 | "Execution metadata" table |
| 7 | **Not** static slides, screenshots or pre-recorded tables | The four runs and the database queries are live. The one pre-computed step (full dataset, Member 4) is announced as pre-computed | 1, 2, 3, 4 | Said out loud |
| 8 | The group makes its **effort clearly visible** | Each member states their contribution, shows their own engine's code and runs it; the design, equivalence proof and lessons show the work behind the tool | All | Code on screen plus live runs |
| 9 | A clear demo that **convincingly shows the working system** | Same input and settings on four engines, then `RESULT: PASS - all runs produced identical results.`; bad input handled without crashing | 2, 4 | The PASS line |
| 10 | **Presence and involvement of all members** | All four speak in the introductions and the lessons; each presents one engine and one core topic | All | Four faces and four voices |
| 11 | **Names and webcams on** | Real names as call display names; webcams on for the whole recording; each member says their name | All | Names visible throughout |
| 12 | **Not delivered by one person** | Hand-overs between all four; the keyboard moves with the speaker | All | "Over to Member N" at each hand-over |

Also covered, beyond the requirements: the equivalence proof across engines (row-for-row comparison), robustness under bad input, and the experiments on the full dataset.

---

## Part 0. Introductions (all four, about 1 minute)

**Member 1**

SAY: "Hello, we are group [group name], and this is our NoSQL end-semester project: one tool that runs the same ETL and the same three queries on the NASA web server logs from July and August 1995, with four different engines. I am [your name]. I will present Apache Pig."

**Member 2**

SAY: "I am [your name]. I will present Hadoop MapReduce, and how we made sure all four engines give identical answers."

**Member 3**

SAY: "I am [your name]. I will present MongoDB, and show how the results are stored in PostgreSQL."

**Member 4**

SAY: "I am [your name]. I will present Apache Hive, and prove that the four engines agree. Today everything is live: choose an engine, run it, store the results in PostgreSQL, and read the report. We each take one engine. Member 1 starts."

---

## Part 1. Member 1: architecture, selection interface, Pig, report (about 4 minutes)

### 1a. Architecture (1 minute)

DO: in a second terminal, run `bash run.sh p1` (Presentation part P1). The script pauses at each step. Enter runs the step, `s` skips it. The first screen is "Introduce yourselves": press Enter. Then Enter for steps 1, 2 and 3. Then type `q` to leave the segment and switch back to the application terminal.

**Step 1 (project layout)**

SAY: "The controller is written in Python. The four engines live in the pipelines folder: Pig Latin, HiveQL, MongoDB aggregations, and a Java MapReduce job. The PostgreSQL schema is in `sql/schema.sql`."

**Step 2 (one interface for every pipeline)**

SAY: "Every engine implements the same template: load a batch, parse it, compute Query 1, Query 2 and Query 3, finalize. The result format is enforced in one place. Python never parses fields itself, so the work really happens in the chosen engine."

**Step 3 (the registry)**

SAY: "These are the four names: pig, mapreduce, mongo and hive. The user selects exactly one for each run."

### 1b. My engine: Pig (45 seconds)

CODE: open `nasa_etl/pipelines/pig/batch.pig` in the editor. POINT: the `m = FOREACH raw GENERATE ... REGEX_EXTRACT_ALL` statement, then the `is_valid` expression.

SAY: "My engine is Apache Pig. The whole ETL is one Pig Latin script of about 60 lines. It loads the raw lines, parses each one with a single regular expression, casts the fields, checks validity, including a real calendar date with leap years, and then computes the three queries. A tiny Java loader only reads lines; it never parses fields, so the processing really is done by Pig."

### 1c. The selection interface and the live Pig run (1 minute 15 seconds)

DO: type `1`, Enter.

SAY: "This is the pipeline selection interface. The tool asks which of the four engines should process the logs. Each one has a short description."

DO: type `9`, Enter.

SAY: "If I type something invalid, it tells me what is allowed and asks again."

DO: type `1`, Enter (Apache Pig). Then `Data`: `2`, Enter. `Records per batch`: `10000`, Enter. `Scope`: Enter.

SAY: "I choose the July file only, 10,000 records per batch, and the quick demo: the first two batches, 20,000 records."

POINT: the "Ready to run" box.

SAY: "Before anything starts, the tool shows a summary: engine, input, batch size, scope, and that the results go to PostgreSQL. Nothing runs until I confirm."

DO: Enter at `Start now?`.

SAY (while the progress line moves, about 27 seconds): "Pig reads the first 10,000 lines, parses them and computes the three queries inside Pig. When a batch finishes, its result is written to PostgreSQL and the bar moves on. After the last batch, Pig also computes the final answer for the whole dataset, because per-batch top-20 lists cannot be merged."

POINT: the green box `Run N finished: Apache Pig`.

SAY: "Pig finished in about 27 seconds: 20,000 records, results stored in PostgreSQL."

### 1d. The report with runtime and batch statistics (1 minute)

DO: Enter at `Show the report`, then Enter at `Report [1]` (summary).

POINT: the top line, then the Execution metadata table.

SAY: "This is the reporting output. At the top: the pipeline, the run ID, the total runtime, and the time of the final dataset-wide step. The Execution metadata table has one row per batch: batch size, malformed count, processing seconds, and the average batch size for the run."

DO: scroll down to the FINAL tables.

SAY: "Below are the three required queries for the whole run: Query 1, daily traffic by status code; Query 2, the top 20 requested resources; and Query 3, hourly error analysis."

DO: Enter to return to the main menu.

SAY: "Member 2 will now run MapReduce on exactly the same input."

---

## Part 2. Member 2: MapReduce, equivalence design, error handling (about 4 minutes)

### 2a. My engine: MapReduce (45 seconds)

CODE: open `java/nasa/etl/NasaBatchJob.java`. POINT: `ParseMapper` (line 39), then `AggregateReducer` (line 86).

SAY: "My engine is Hadoop MapReduce, written in Java. The Mapper parses each line with the same regular expression, and a single Reducer computes Query 1, Query 2 and Query 3. In total it is about 260 lines of Java, the most code of the four engines, and it runs in Hadoop's local runner."

### 2b. Live MapReduce run (1 minute)

DO: type `1`, Enter, then `2` (Hadoop MapReduce). Same answers: `2`, `10000`, Enter, Enter, Enter. At the report question, type `n`, Enter.

SAY (while it runs, about 7 seconds): "Same input, same settings, different engine. The user can switch the backend without changing anything else. Each batch becomes one MapReduce job, and at the end a second job computes the dataset-wide answer."

POINT: the `Run N finished` box.

SAY: "About 7 seconds. On this small run MongoDB (3 seconds) will turn out faster, but on the full dataset MapReduce is the fastest of the four, as we will see later."

DO: Enter to return to the main menu.

### 2c. Equivalence design (1 minute 15 seconds)

DO: in the second terminal, run `bash run.sh p1` again. Press: Enter (intro), then `s` four times (steps 1 to 4), Enter (step 5, regex), `s` (step 6), Enter (step 7, data facts), `s` (step 8), Enter (step 9, reference), Enter (step 10, tests). At step 11 type `q`, then switch back to the application terminal.

**Step 5 (one regex, four copies)**

SAY: "For all engines to give the same answer, they must parse a log line the same way. We wrote the same regular expression in Pig, HiveQL, MongoDB and Java, and this test proves the four texts are identical."

POINT: the `OK` at the end of the test output.

**Step 7 (data facts)**

SAY: "Real data has surprises. Eighteen lines contain bytes that are not valid UTF-8, so every engine reads the file as Latin-1. The July file has no final newline, and Hadoop would split on a bare carriage return, so we split on line feeds only."

**Step 9 (independent reference)**

SAY: "To prove correctness we wrote an independent Python reference that parses the same logs. Every engine's stored rows must equal the reference, batch by batch and for the final answer."

**Step 10 (offline tests)**

SAY: "And all the offline tests pass."

### 2d. Error handling (1 minute)

DO: type `7`, Enter (Compare runs). At `Run IDs`, type `5 5`, Enter.

SAY: "A tool must not break on bad input. Comparing a run with itself is refused."

DO: type `999 1000`, Enter.

SAY: "Unknown run IDs are reported."

DO: type `abc`, Enter.

SAY: "Text that is not a run ID is rejected. In every case the application stays open. If PostgreSQL is stopped, the main menu says so and tells us how to restart it. If one engine fails, its run is marked failed and the other engines still run. Member 3 will now show MongoDB and PostgreSQL."

DO: type `q`, Enter, then Enter to return to the main menu.

---

## Part 3. Member 3: MongoDB and storage in PostgreSQL (about 4 minutes)

### 3a. My engine: MongoDB (45 seconds)

CODE: open `nasa_etl/pipelines/mongo_pipeline.py`. POINT: `parse_pipeline` (line 27), then the Query 1 `$group` stage (around line 108) and the `$sort` and `$limit` of Query 2 (around line 118).

SAY: "My engine is MongoDB. The raw lines are stored as documents, and an aggregation pipeline does all the parsing and all three queries inside MongoDB: `$regexFind` with the same regular expression, then `$group`, `$sort` and `$limit` for the top 20. Python only sends the pipeline. There is no cluster to set up, which makes MongoDB good for ad-hoc analysis."

### 3b. Live MongoDB run (30 seconds)

DO: type `1`, Enter, then `3` (MongoDB). Same answers: `2`, `10000`, Enter, Enter, Enter. At the report question, type `n`, Enter.

SAY: "Same input, same settings. MongoDB finished in about three seconds."

DO: Enter to return to the main menu.

### 3c. Storage in PostgreSQL (3 minutes)

DO: type `3`, Enter.

SAY: "Here is what is stored in PostgreSQL: one run per engine so far, with the batch size, the number of records and the runtime. Hive will be added in a minute."

DO: Enter, then type `6`, Enter.

SAY: "To show that the results are really in PostgreSQL, this opens the real psql client, not a display we wrote ourselves."

DO: type `3` (Runs).

POINT: the `psql` command shown at the top, and the table.

SAY: "This is the psql command and the runs table. Every engine wrote its metadata here: pipeline, batch size, records, runtime."

DO: type `7` (Q2 top resources).

POINT: the columns `pipeline_name`, `run_id`, `result_scope`.

SAY: "Here are the stored rows of Query 2 from the MongoDB run. The most requested resource is the NASA logo image, with 1,344 requests from 1,068 different hosts in these 20,000 records. Each row carries the pipeline name, the run ID, and whether it is a per-batch or a final result."

DO: type `1` (psql prompt). At the `etl_phase1_demo=#` prompt, type each line and press Enter:

```sql
SELECT pipeline_name, run_id, result_scope, resource_path, request_count FROM q2_top_resources WHERE result_scope='final' ORDER BY run_id DESC, request_count DESC LIMIT 5;
SELECT pipeline_name, count(*) FROM q1_daily_traffic GROUP BY pipeline_name;
\d runs
\q
```

SAY (after the first query): "Now I am typing SQL myself. These are the top five resources of the newest run."

SAY (after the second): "This counts the Query 1 rows per engine. Every engine writes to the same table."

SAY (after `\d runs`): "And this is the structure of the runs table: runtime, batch size, average batch size, record count."

DO: type `q` to leave the PostgreSQL menu, then Enter to return to the main menu.

SAY: "Four engines, one schema. Member 4 will now run Hive and prove that the answers are identical."

---

## Part 4. Member 4: Hive, proof of equivalence, full-dataset results (about 4 minutes)

### 4a. My engine: Hive (45 seconds)

CODE: open `nasa_etl/pipelines/queries.hql`. POINT: the `raw_stage` table at the top, then the `parsed_all` table.

SAY: "My engine is Apache Hive. Parsing and the three queries are written in HiveQL, about 140 lines in total, and they run in Hive's local mode with an embedded metastore. Each raw line is first passed through as Base64 so that Hive keeps the bytes exactly, then one regular expression parses it. The code is readable and SQL-like."

### 4b. Live Hive run (1 minute 45 seconds)

DO: type `1`, Enter, then `4` (Apache Hive). Same answers: `2`, `10000`, Enter, Enter, Enter. At the report question, type `n`, Enter.

SAY (talk through the wait of about a minute and a half): "Hive is the slowest here. Each batch has a fixed start-up cost of about 22 seconds, because every query starts the Hive engine in local mode. In return you get readable SQL-like code. It is running on the same 20,000 lines as the others, and when it finishes we compare all four."

POINT: the finished box. SAY: "About 84 seconds."

DO: Enter to return to the main menu, type `3`, Enter.

SAY: "Now all four engines are stored in PostgreSQL: Pig, MapReduce, MongoDB and Hive, each with 20,000 records."

### 4c. Proof of equivalence (45 seconds)

DO: Enter, then type `7`, Enter (Compare runs). At `Run IDs`, press Enter.

SAY: "The tool suggests the newest run of each engine with the same settings. The comparison checks the run metadata, the batch counts, and every row of Query 1, Query 2 and Query 3, per batch and for the final result."

POINT: the three `PASS` lines and the final `RESULT: PASS` line.

SAY: "It says PASS: Pig, MapReduce, MongoDB and Hive produced identical results. This is the main claim of the project: the backend can be switched while the problem and the outputs stay the same."

DO: Enter to return to the main menu.

### 4d. Full-dataset results, pre-computed (1 minute)

DO: in the second terminal, run `bash run.sh p4` (Presentation part P4). Press Enter for the correctness step, `s` for the top-20 step, Enter for the runtime step, Enter for the batch-size step (skip it with `s` if you are short of time), `s` for the PDF step. Then `q` to leave the segment.

SAY: "Up to now everything was live on 20,000 records. These last tables were produced earlier with the same tool on the complete dataset, so they are not live."

SAY (correctness step): "On the full dataset of 3,461,613 records, 48 of them malformed, all four engines matched the independent reference for every row."

SAY (runtime step): "Full-dataset runtimes, as the median of three runs: MapReduce 62 seconds, MongoDB 121, Pig 178, Hive 384. The order is the same in each repeat."

SAY (batch-size step): "Smaller batches cost more for Hive, Pig and MapReduce, because each batch has a fixed start-up cost. MongoDB is flat. These batch-size results are single runs, so we read them as a trend."

SAY: "Over to all of us for the lessons."

---

## Part 5. All four: one lesson each, and goodbye (about 1.5 minutes)

DO: in the second terminal, run `bash run.sh lessons`. Press Enter to move between screens. Each member says their lesson when their turn comes.

**Member 1 (Pig)**

SAY: "Pig took 178 seconds on the full dataset. The script is short, but it has traps: counting skips nulls, integer division truncates, regex escaping, and there is no safe date parser. My project lesson: equivalence is a test problem. One reference, one regex, and every row compared, not just totals."

**Member 2 (MapReduce)**

SAY: "MapReduce was the fastest at 62 seconds and exact, but needed the most code, 353 lines of Java, and has no query language. My project lesson: per-batch answers cannot be merged, so each engine must compute the final dataset-wide answer itself."

**Member 3 (MongoDB)**

SAY: "MongoDB was second at 121 seconds, with compact aggregation pipelines and no cluster needed. Regex parsing is not its strength. My project lesson: real data surprises. Eighteen non-UTF-8 lines and a missing final newline forced Latin-1 and line-feed-only splitting."

**Member 4 (Hive)**

SAY: "Hive was the slowest at 384 seconds, because of about 22 seconds of fixed cost per batch, but it is SQL-like and readable. It needed Base64 framing and a Derby lock workaround. My project lesson: environment traps cost time, Java 11 versus Java 8, Hadoop configuration, slow downloads. And the limits: everything ran on one machine in local mode, and the batch-size experiments are single runs."

**All four, together**

SAY: "Thank you for watching."

DO: type `q` at each menu until the application says `Goodbye.`, then stop the recording.

---

## Last-minute checklist

* Every member's name and webcam visible the whole time.
* Same answers (Data `2`, `10000`, quick demo) for all four engines, otherwise the comparison fails.
* Run order is Pig, MapReduce, MongoDB, Hive. Do not change it: Member 4's comparison needs all four runs.
* Talk during the Hive wait; do not stay silent.
* Say clearly that the full-dataset step (Member 4) is pre-computed.
* No `.env` or password on screen.
* If a step fails, see section 9 of [VIDEO_DEMO_GUIDE.md](VIDEO_DEMO_GUIDE.md).
