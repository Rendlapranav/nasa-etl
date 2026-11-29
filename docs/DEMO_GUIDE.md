# Demo guide (live video)

Everything runs through `run.sh` (on Windows, `run.cmd`, which runs it inside WSL). Each segment prints what to say, shows the command, and waits for **Enter** before running it (`s` skips a step, `q` ends the segment). Java 8, the virtualenv and the databases are prepared automatically.

## Before recording (once per machine)

```bash
bash run.sh setup     # first time; asks for the sudo password, downloads about 1.5 GB
bash run.sh check     # must end with "Ready to record."
bash run.sh rehearse  # optional: runs every segment without pausing (about 15 minutes) and proves they work
```

Use a large terminal font, keep `.env` and any password off screen (the scripts never print the password), and record one full rehearsal. Every member's name and webcam must be visible.

## Who does what: four parts, P1 to P4 (about 15 minutes)

| Part | Command | What is shown |
| --- | --- | --- |
| **P1** | `bash run.sh p1` | Introduction, layout, the shared pipeline interface, registry, the one-regex-four-copies test, data checks and data facts, validity rules, the independent reference, test suite, optional full sample validation (about 6 minutes, `s` skips) |
| **P2** | `bash run.sh p2` | **Live:** the pipeline menu (choose 1 = Pig), then MapReduce, then `compare_runs` |
| **P3** | `bash run.sh p3` | PostgreSQL schema, MongoDB and Hive runs, the rows in PostgreSQL (`psql`), run metadata, four-way `compare_runs`, the reporter |
| **P4** | `bash run.sh p4` | Full-dataset correctness, true dataset-wide top 20, runtime and batch-size tables, the PDF report |
| **All** | `bash run.sh lessons` | Comparison of the four pipelines and one lesson learned per member |

**Every member can run every part.** Each part is self-contained: it prepares the environment itself and, if a run it needs does not exist yet, it creates it first. So any of you can rehearse any part, take over another's part, or run all of them (`bash run.sh all`). For the video, each presenter runs their own part on camera in order P1, P2, P3, P4, then the all-hands segment.

To type commands live instead, use `bash run.sh shell` (a terminal with everything prepared). Useful commands there:

```bash
python -m nasa_etl -i data/raw/NASA_access_log_Jul95 -b 10000 --max-batches 2    # menu appears
python -m nasa_etl -p hive -i data/raw/NASA_access_log_Jul95 -b 10000 --max-batches 2
python -m nasa_etl.report --run-id 12 --batch-id 1
python -m nasa_etl.compare_runs 12 13
```

## Publishing the repository

After recording, push with `bash run.sh publish https://github.com/YOU/REPO.git` (add `--squash` for one clean commit). It asks for your name and e-mail once, removes any tool-attribution trailers (such as `Co-Authored-By`), rewrites every commit's author to you so that GitHub's contributor list shows only the team, checks the result, and pushes the branch and the tags. You must be logged in to GitHub first (`gh auth login`, or a personal access token when git asks for a password).

## Offline sample check

```bash
bash run.sh test        # offline tests, seconds
bash scripts/demo.sh --sample
```

The sample demo runs all four engines, compares their stored results and prints the location of `results.json`. The five input lines form batches of 2, 2 and 1. The last line is malformed. [Saved sample output](../results/samples/sample_report.txt)
