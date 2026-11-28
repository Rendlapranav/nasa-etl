# Phase 1 demo

From the project root, run the setup command for your environment, then run the sample.

```bash
bash scripts/setup_wsl.sh
bash scripts/demo.sh --sample
```

On a machine that already has the native tools, use `bash scripts/setup_wsl.sh --skip-system` for setup. The sample demo runs Hive and MongoDB, compares their stored results, and prints the location of `results.json`. The five input lines form batches of 2, 2 and 1. The last line is malformed. Across the two populated batches, four requests transfer 10,230 bytes. [Setup requirements](../README.md#setup)

Open `sample_report.txt` in the validation output to see the first batch. To request another batch, take a numeric run ID from the **sample** entry in that directory's `results.json`. The demo finishes with a separate empty-input run.

```bash
source .venv/bin/activate
python -m nasa_etl.report --run-id RUN_ID --batch-id 2
```

Replace `RUN_ID` with your sample run ID. For a real-data demo, run `bash scripts/demo.sh --nasa-smoke`. It fetches and verifies the NASA logs, then processes the first 20,000 July records through both engines. [Saved sample output](../results/samples/sample_report.txt)
