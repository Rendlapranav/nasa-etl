# Video demo guide: terminal application, four presenters

Everything is shown through the menu-driven terminal application. Nobody types a long command on camera; the only typing is menu numbers, the batch size, and a few SQL lines at the `psql` prompt.

Target length: **about 18 minutes**. Each member presents one engine and one core topic, and is on camera with their name visible for the whole video.

## 1. What the video must prove, and where

The full mapping of every sentence of the project statement to a moment in the video is in the "Requirement coverage" table of [VIDEO_SCRIPT.md](VIDEO_SCRIPT.md). In short:

| Requirement from the project statement | Where it happens | Who |
| --- | --- | --- |
| Interface for pipeline selection | Main menu, option 1, engine menu | Member 1 |
| Execution of at least one run (live) | One live run per member: Pig, MapReduce, MongoDB, Hive | 1, 2, 3, 4 |
| Generation of results | Report: Q1, Q2, Q3 | Member 1 |
| Aggregated output stored in PostgreSQL | Main menu, option 6 (real `psql`) | Member 3 |
| Reporting with runtime and batch statistics | Report: "Execution metadata" table (per-batch size, malformed, seconds, run runtime, final seconds, average batch size) | Member 1 |
| Same results from every engine | Main menu, option 7: PASS across four runs | Member 4 |
| All names and webcams on, everyone participates | Whole video; every member presents an engine and a core topic | All |
| Not static slides or screenshots | Every number on screen comes from a run or a query made in the video, except the one announced pre-computed step | All |

## 2. Roles: equal weight

Every member presents **one engine** (how it is built, shown in code, plus a live run), **one core requirement**, and **one lesson**.

| Member | Engine (code and live run) | Core requirement | Minutes |
| --- | --- | --- | --- |
| 1 | Apache Pig | Architecture, the pipeline selection interface, the report with runtime and batch statistics | 4 |
| 2 | Hadoop MapReduce | Equivalence design (one regex, independent reference, tests) and error handling | 4 |
| 3 | MongoDB | Storage in PostgreSQL (real `psql`, live SQL) | 4 |
| 4 | Apache Hive | Proof of equivalence (comparison PASS) and the full-dataset results | 4 |

Plus 1 minute of introductions and 1.5 minutes of lessons, shared equally: about 18 minutes in total. The runs happen in the order Pig, MapReduce, MongoDB, Hive, because Member 4's comparison needs all four.

Use the real names of the four members in the video.

## 3. Before recording

### 3.1 Choose the recording setup

* **Best: one machine runs everything.** The four of you sit together, or share one screen with remote control (Zoom: Request Remote Control). Each member takes the keyboard for their own part. All four runs end up in the same database, so the comparison works.
* **If each member uses their own laptop:** each laptop must have its own four matching runs in its database before recording. See 3.4.
* Record a call with every webcam on and every display name set to the real name, or one camera that shows all four faces beside the shared screen. Record the screen and the webcams in the same video.

### 3.2 Environment (each machine, once)

In WSL:

```bash
cd /path/to/nasa-etl-main        # the project folder (on Windows drives: /mnt/d/...)
bash run.sh check      # must end with "Ready to record."
```

Terminal: black background, font large enough to read in the video, at least **130 columns wide** (the widest table, "Execution metadata", is about 125 characters; if lines wrap, make the font one step smaller). Keep `.env` and any password off screen.

### 3.3 Optional clean slate (your decision)

Your database still holds old test runs from 28 November (zero-record runs, one failed run). They would show up under "List recent runs" and skew "Engines side by side". To start the video with only demo runs, open the app, choose 6 (psql), then 1 (psql prompt), and run:

```sql
TRUNCATE runs RESTART IDENTITY CASCADE;
\q
```

This permanently deletes every stored run and its result rows from the demo database. The files in `results/` are not touched. Skip this step if you want to keep the old runs.

### 3.4 Rehearse, then record

1. Rehearse the whole video once, in order, with the same settings you will use live (section 4). This leaves four matching runs in the database, which also makes the comparison work on any laptop.
2. Run the timing check in section 7 so nobody is surprised by Hive.
3. Close other windows, mute notifications, then start the recording.

## 4. The settings used for every run

Use **exactly the same answers** for every engine, so the comparison can pass:

| Prompt | Answer |
| --- | --- |
| `Your choice [1-4]` | the engine for your part |
| `Data [1]` | `2` (NASA_access_log_Jul95 only) |
| `Records per batch [100,000]` | `10000` |
| `Scope [1]` | Enter (quick demo: first 2 batches, 20,000 records) |
| `Start now? [Y/n]` | Enter |
| `Report [1]` | Enter (summary) |

## 5. Cue sheet

The step-by-step cue sheet, with the exact keystrokes and the words each member says, is in [VIDEO_SCRIPT.md](VIDEO_SCRIPT.md). It is kept in one place so the two files cannot disagree.

Start the application: `bash run.sh` (on Windows: double-click `run.cmd`). The main menu opens. The status line near the top should say `PostgreSQL: connected`.

## 6. What the application does when something goes wrong

All of these were exercised in tests, and the first four also live against the real database.

| Situation | What the user sees | What happens next |
| --- | --- | --- |
| Invalid menu choice or answer | One line saying what is valid | Asked again |
| Batch size that is zero, negative, text or too large for PostgreSQL | "Please enter a whole number from 1 to 2,147,483,647" | Asked again |
| `q` at any prompt before a run starts | "Cancelled. Nothing was run." | Back to the menu |
| Ctrl-C during a run | "Stopped. Back to the main menu." | The run is marked `failed` in PostgreSQL; the menu stays open |
| PostgreSQL not reachable | Status line "NOT reachable"; a short message with the fix | Menu stays open |
| One engine fails in "Run all four" | "<engine> FAILED: reason" | The other engines still run; comparison uses the ones that completed |
| Input log file missing | The file name and how to download it | Back to the menu |
| Run ID that does not exist, is duplicated, or is not completed | Which ID and why | Asked again |
| Two runs with different settings | "FAIL" plus a reminder that settings must match | Menu stays open |
| `psql` not installed | How to install it, and the alternative option 5 | Menu stays open |
| Any other error | The error type and the first lines of the message | Menu stays open |

Not covered by the application: an engine that hangs is stopped by its own time limit (30 minutes, set in `config/default.yaml`) and the run is marked failed.

## 7. Timing check (do this during the rehearsal)

Write down how long each of these takes on your machine; the video time depends on Hive.

| Step | Expected |
| --- | --- |
| Pig, 2 batches of 10,000 | 27 s (measured) |
| MapReduce, same settings | 7 s (measured, after the E4 optimisations; it was 20 s before) |
| MongoDB, same settings | 3 s (measured) |
| Hive, same settings | 84 s (measured) |

These were measured on the development laptop through the application; yours may differ by a few seconds.

The script plans for about 18 minutes. If the rehearsal runs far over, cut equally from every member (for example skip the optional batch-size step in Member 4's part and one P1 step each for Members 1 and 2), and never cut a live run: Hive's wait is covered by Member 4 explaining their engine, so it is not dead time.

## 8. Things that cost marks

* **Showing numbers that were not produced on camera.** All four engine runs and the database queries are live. Only Member 4's full-dataset step (P4) is pre-computed, and it is announced as such.
* **One person talking for everyone.** Each member must speak and be visible.
* **Mixed settings.** If one engine uses a different batch size, the comparison fails.
* **Silent waiting during Hive.** Talk through the wait.
* **Passwords on screen.** The application never prints the password. Do not open `.env` on camera.
* **A wrong name on the report.** The cover page of `docs/PHASE2_REPORT.pdf` lists all four members and the repository link; P4 opens that PDF, so check it before recording.

## 9. If something fails during the recording

| Symptom | Fix |
| --- | --- |
| Status line says `NOT reachable` | In the app: `8` > `7` (System check), or in WSL `python scripts/manage.py start` |
| `Input file not found` | `python -m nasa_etl.download_data` in the prepared shell (`bash run.sh shell`) |
| Compare says the runs differ in metadata | Re-run the engine that used different settings (section 4) |
| Hive fails | Press Enter to return to the menu, run it once more; a failed run stays marked `failed` and is ignored by the comparison |
| Command not found / wrong Java | You are outside the prepared environment: start with `bash run.sh`, not `python -m nasa_etl` from a plain shell |
