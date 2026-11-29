# Team guide: what to do from here

The implementation, the experiments, the PDF report and the demo scripts are finished and pushed. What is left is the **video** (all members on webcam, everyone speaks), filling in the **names and Git link in the report**, and **submitting**.

## 1. Get the project running (once per person)

**Linux or Ubuntu on WSL:**
```bash
git clone https://github.com/Rendlapranav/nasa-etl.git
cd nasa-etl
bash run.sh setup        # asks for the sudo password; downloads about 1.5 GB; 10-30 minutes
bash run.sh check        # must end with: Ready to record.
```
**Windows:** install WSL2 once (administrator PowerShell: `wsl --install -d Ubuntu-24.04`, restart, open "Ubuntu" once and create a user). Then clone the repo in Windows or in Ubuntu, and double-click `run.cmd` (or `run.cmd setup` in a terminal in the folder). `run.cmd` runs everything inside WSL and works on a copy in the Ubuntu home folder `~/nasa-etl`, because Hive and the Linux tools need a path without spaces and are slow on `C:`. Do not use native Windows Python.

Ubuntu 22.04 and 24.04 are installed automatically by `setup`; on any other system install JDK 8, PostgreSQL, MongoDB 7+ and Python 3.11+ yourself and run `bash run.sh setup --skip-system`.

## 2. Rehearse

`bash run.sh rehearse` runs every part without pausing (about 15 minutes) and proves your machine works. Then each person tries their own part interactively: `bash run.sh p1` (or `p2`, `p3`, `p4`). Every step shows what to say and the command, and waits for Enter. `s` skips a step, `q` quits the part. Any member can run any part.

| Part | Presenter (fill in) | Time |
| --- | --- | --- |
| P1 intro, design, equivalence | | 5 min |
| P2 live: Pig menu, MapReduce, compare | | 4 min |
| P3 PostgreSQL, MongoDB, Hive, reporter | | 5 min |
| P4 results and runtime comparison | | 3 min |
| All: comparison and lessons (`bash run.sh lessons`) | everyone | 2 min |

## 3. Record the video

Large terminal font, every member's name and webcam visible, no `.env` or password on screen (the scripts never print it). One member shares the screen and runs their part, then hands over. `bash run.sh shell` gives a prepared terminal if you prefer typing commands. Details: [DEMO_GUIDE.md](DEMO_GUIDE.md).

## 4. Fill in the report and submit

1. Edit `docs/report_meta.tex`: team names and the repository URL. Rebuild: `cd docs && pdflatex PHASE2_REPORT.tex && pdflatex PHASE2_REPORT.tex` (needs a LaTeX install; or open the `.tex` in Overleaf together with `report_meta.tex`).
2. Commit and push (`git add -A && git commit -m "Report: names and link" && git push`).
3. Submit: the Git link, `docs/PHASE2_REPORT.pdf`, the video, and note that the schema and load scripts are `sql/schema.sql` and `nasa_etl/db.py`. Sample outputs are in `results/`.

## 5. Where things are

| Need | Look at |
| --- | --- |
| What the tool is and how to run it | [README.md](../README.md) |
| All numbers (correctness, runtimes, batch sizes) | [TEST_RESULTS.md](TEST_RESULTS.md) |
| The report | `docs/PHASE2_REPORT.pdf` (source `docs/PHASE2_REPORT.tex`) |
| Findings and fixes during the work | `results/phase2_baseline/FINDINGS.md` |
| Saved experiment data and exports | `results/phase2_experiments/`, `results/phase2_e1/`, `results/phase2/exports_e1/` |
| The original plan | `docs/PHASE2_PLAN.md` |

## 6. If something goes wrong

- `bash run.sh check` tells you which requirement fails.
- **Java 11 errors or "AppClassLoader cannot be cast"**: you are not using `run.sh` (it selects Java 8 and the project Hadoop config). Use `bash run.sh shell` for manual commands.
- **Services stopped** (WSL closes background services when idle): `bash run.sh status` restarts them.
- **A Hive run says another run holds the Derby lock**: wait for the other run, or close the other terminal.
- **Slow Hive/Pig downloads**: setup already tries a faster mirror first and checks the checksum.
- The full-dataset experiments (about 2 hours) are **not** needed for the video; their results are saved in the repo.
