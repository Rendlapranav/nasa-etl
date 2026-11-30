# Video: how to record it, and what to say

## What the statement requires (and where this kit shows it)

| Requirement | Where it is shown |
| --- | --- |
| Live demo of the tool, no static slides | P2 and `bash run.sh live` run the real tool |
| Interface for pipeline selection | the numbered menu at the start of P2 (and `live`) |
| At least one run | P2 (Pig, MapReduce), P3 (MongoDB, Hive) |
| Generated results | the reporter output at the end of each run |
| Aggregated output stored in PostgreSQL | P3 and `live`: `psql` on `q2_top_resources` and `runs` |
| Reporting output with runtime and batch statistics | "Execution metadata" table: runtime, batch size, batch ID, average batch size |
| All members visible, names on, webcams on, everyone speaks | one call with four cameras, name cards, four parts + all-hands |

## Recording (simplest way that satisfies the rules)

1. **Everyone joins one Google Meet or Zoom call.** Set each display name to your full name. All four cameras stay on for the whole recording. Press *Record* in the call (or record with OBS, with the call window and the shared screen both visible).
2. **Before recording:** put the four names in `demo/team.conf`; on each machine run `bash run.sh check` (must end with "Ready to record."). Do one silent rehearsal: `bash run.sh rehearse` (about 15 minutes).
3. **Each presenter shares their own terminal, in turn**, and runs their part: `bash run.sh p1`, then `p2`, `p3`, `p4`, then everyone together `bash run.sh lessons`. If one machine only is set up, that person runs it and the presenter speaks while the others stay on camera; this is allowed but less convincing, so prefer each person on their own machine.
4. Terminal font large (Ctrl + `+`). Do not show `.env`. Close notifications.
5. Each step waits for **Enter**, so you can talk first and press Enter when ready. `s` skips a step, `q` ends the part.
6. If a run is slow (Hive takes about 2 minutes for the small demo run), keep talking: the script below has filler for it.
7. Mistake mid-part? Press `q`, say "let me redo that", run the part again. Trim in the editor afterwards.

Fast fallback that shows every required item in 4 minutes: `bash run.sh live P2`.

---

## Opening (everyone, 30 seconds)

> **All, one by one:** "Hi, I'm ___." "And I'm ___." "I'm ___." "And I'm ___."
>
> **P1:** "This is our NoSQL Phase 2 project: one tool that runs the same ETL and the same three queries on the NASA July and August 1995 web logs. You choose Pig, MapReduce, MongoDB or Hive, and whichever you pick, the results go into PostgreSQL in the same schema. We'll show it live, not on slides. I'll start with the design."

## P1 (about 5 min): design and why the results are comparable

*Run: `bash run.sh p1`.*

> "This is the repository. The controller is Python, and its only jobs are reading the file in batches, calling the engine and timing it. The actual parsing and aggregation happen inside Pig Latin, Java MapReduce, MongoDB aggregation pipelines and HiveQL, in `nasa_etl/pipelines` and `java`. Python never parses a field."
>
> *(layout)* "Here's the layout: the four engines, `sql/schema.sql` and `db.py` for PostgreSQL, and the tests."
>
> *(BasePipeline)* "Every engine implements the same template: load the batch, parse and count, then Q1, Q2 and Q3, then a final step. The output schema is checked in one place, so a pipeline can't return different columns."
>
> *(regex)* "To make sure all four parse identically, we wrote one regular expression in four languages, and this test proves the four copies are identical."
>
> *(data)* "We use the two official NASA files, with pinned checksums. We never edit them. Real data surprises: 18 lines aren't valid UTF-8, so every engine reads bytes as Latin-1, and the July file has no final newline, so we split on line feed only."
>
> *(validity)* "A line is malformed if it doesn't match, has a control character or an impossible date. It's counted and reported, never silently dropped. A missing byte count becomes zero."
>
> *(reference)* "To prove correctness, an independent Python reference parses the same logs, and every stored row has to equal it. 33 tests, including live ones for all four engines."
>
> *(handover)* "That's the design. ___ will now run the tool live."

*Optional filler while `validate --sample` runs (press `s` to skip): "This validates five scenarios on all four engines: normal, edge cases, tiny batches, calendar errors and empty input."*

## P2 (about 4 min): live, pipeline menu, Pig and MapReduce

*Run: `bash run.sh p2`. Pick **1** in the menu.*

> "Now the live part. I start the tool with no pipeline specified, so it shows its menu: Pig, MapReduce, MongoDB, Hive. If I type something invalid it asks again. I'll choose 1, Pig."
>
> *(while Pig runs, about a minute)* "The controller reads two batches of 10,000 July records. For each batch Pig parses the lines and computes the three queries. Then Pig computes the final dataset-wide answer itself, because the top 20 of each batch can't be merged into a global top 20. Everything is written to PostgreSQL."
>
> *(report appears)* "And the report. At the top is the execution metadata: pipeline, query name, run ID, batch ID, batch size, runtime, and the average batch size. Runtime runs from the first read to the last write in PostgreSQL. Below are the final results and then the per-batch ones. Q1 is traffic by day and status, Q2 the top 20 resources, Q3 hourly errors."
>
> *(MapReduce)* "Same input, now MapReduce. A Java mapper parses every line, and a reducer computes the three queries."
>
> *(compare_runs)* "Now we compare. `compare_runs` checks the metadata, the batch counts and every row of Q1 to Q3, per batch and final. PASS means Pig and MapReduce are identical."
>
> "Next, ___ continues with MongoDB, Hive and PostgreSQL."

## P3 (about 5 min): MongoDB, Hive and the PostgreSQL rows

*Run: `bash run.sh p3`.*

> "This is where all four engines store their results: one schema. Every row carries the pipeline name, run ID, batch ID, recorded time and a scope, either batch or final."
>
> *(MongoDB)* "Now MongoDB on the same input. We store the raw lines as documents and parse them with an aggregation pipeline inside MongoDB. It's the quickest here."
>
> *(Hive)* "And Hive. It runs HiveQL in local mode with an embedded metastore. Hive has a fixed start-up cost per batch, so this takes about two minutes even for a small run. That's a real finding: with small batches Hive pays that cost on every batch. Our experiment shows it at about 22 seconds per batch."
>
> *(psql)* "Let's look at what's actually in PostgreSQL. These are the top three final rows per pipeline from the stored results. Four pipelines, one table, and the same numbers. And this is the runs table: batch size, number of batches, average batch size, runtime and the final-step seconds for each run."
>
> *(four-way compare)* "Comparing all four runs: PASS, identical row for row."
>
> *(reporter)* "The reporter is a separate program that reads only PostgreSQL. Here is the Hive run, batch 1. Same metadata, same format, whichever engine produced it."
>
> "___ now shows the full-dataset results."

## P4 (about 3 min): full dataset and runtimes

*Run: `bash run.sh p4`.*

> "We also ran the complete data: 3,461,613 records, 48 of them malformed. All four engines match the independent reference on every row, per batch and final."
>
> "This is the real dataset-wide top 5. It is not a merge of the batches, it is computed by the engine over all valid records."
>
> "Runtimes, three repeats, full dataset, four batches, median seconds: MapReduce 62, MongoDB 121, Pig 178, Hive 384. The order was the same in every repeat."
>
> "For batch size: smaller batches hurt Hive, Pig and MapReduce, which pay a fixed cost per batch, and MongoDB barely changes. These sizes are single runs, so treat them as a trend, not a precise number."
>
> "And the report PDF has the architecture, design decisions, experiments and limitations. Finally, we'll all give our takeaways."

## All-hands (about 2 min): `bash run.sh lessons`, one point each

> **P1:** "Pig, MapReduce, MongoDB and Hive can give identical answers, but only if you test it: one reference, one regex, every row compared, not just totals."
>
> **P2:** "Per-batch answers can't be merged, so a top 20 over the whole dataset has to be computed by the engine itself. And MapReduce was fastest but needed the most code."
>
> **P3:** "Real data surprises: non-UTF-8 lines and a missing final newline forced Latin-1 and line-feed splitting. Hive is the most readable but the slowest here, with that per-batch cost."
>
> **P4:** "Limits: one machine, local mode, single runs for the batch-size sweep. And environment issues like Java 11 versus 8 cost real time."
>
> **All:** "Thanks for watching." (everyone waves)

## If asked in the Q&A

- *Why is the runtime window defined that way?* From the start of input reading to the last PostgreSQL write; setup and report printing are outside.
- *How do you know it is correct?* Row-for-row equality with an independent reference and between the four engines, on the sample and on the full data.
- *Why compute the final answer in the engine?* Per-batch top-20 lists can't be merged exactly.
