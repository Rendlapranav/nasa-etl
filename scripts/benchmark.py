#!/usr/bin/env python3
"""Compare both native engines on identical input at several batch sizes."""
import argparse
from datetime import datetime, timezone
import json
import os
from pathlib import Path
import platform
from statistics import linear_regression, median
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))
from nasa_etl import config
from nasa_etl.paths import DEFAULT_CONFIG
from nasa_etl.validate import official_files, scenario


def environment(work_dir):
    cpu = next((line.split(':', 1)[1].strip() for line in Path('/proc/cpuinfo').read_text().splitlines()
                if line.startswith('model name')), platform.machine())
    ram = next(line.split(':', 1)[1].strip() for line in Path('/proc/meminfo').read_text().splitlines()
               if line.startswith('MemTotal:'))
    mount = subprocess.check_output(['findmnt', '-n', '-o', 'SOURCE,FSTYPE', '-T', str(work_dir)], text=True)
    disks = subprocess.check_output(['lsblk', '-d', '-n', '-o', 'NAME,MODEL,ROTA'], text=True)
    return {'kernel': platform.platform(), 'cpu': cpu, 'logical_cpus': len(os.sched_getaffinity(0)),
            'ram': ram, 'work_filesystem': mount.strip(), 'block_devices': disks.splitlines()}


def summarize(trials):
    summaries = []
    for size in sorted({trial['batch_size'] for trial in trials}):
        for engine in ('mongo', 'hive'):
            times = [run['runtime_seconds'] for trial in trials if trial['batch_size'] == size
                     for run in trial['runs'] if run['pipeline'] == engine]
            summaries.append({'batch_size': size, 'pipeline': engine, 'repeats': len(times),
                              'median_seconds': median(times), 'min_seconds': min(times), 'max_seconds': max(times)})
    return summaries


def batch_costs(summaries, record_count):
    """Fit median seconds = per-batch cost * batches + input-wide cost."""
    estimates = {}
    for engine in ('mongo', 'hive'):
        rows = [row for row in summaries if row['pipeline'] == engine]
        counts = [(record_count + row['batch_size'] - 1) // row['batch_size'] for row in rows]
        if len(set(counts)) >= 2 and record_count:
            fit = linear_regression(counts, [row['median_seconds'] for row in rows])
            estimates[engine] = {'seconds_per_batch': fit.slope, 'seconds_per_record': fit.intercept / record_count}
    return estimates


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--config', type=Path, default=DEFAULT_CONFIG)
    ap.add_argument('--batch-sizes', type=int, nargs='+', default=[10000, 100000, 1000000])
    ap.add_argument('--repeats', type=int, default=3)
    ap.add_argument('--sample', action='store_true', help='exercise the runner with the five-record fixture')
    args = ap.parse_args()
    if args.repeats < 1 or min(args.batch_sizes) < 1 or len(args.batch_sizes) != len(set(args.batch_sizes)):
        ap.error('provide distinct positive batch sizes and a positive repeat count')
    cfg_path = args.config.resolve()
    cfg = config.load_config(cfg_path)
    files = [ROOT / 'data/samples/sample.log'] if args.sample else official_files(cfg)
    work = Path(cfg['_base_dir']) / cfg.get('work_dir', 'work')
    out = work / 'benchmarks' / datetime.now(timezone.utc).strftime('%Y%m%dT%H%M%S%fZ')
    out.mkdir(parents=True)
    summary = {'environment': environment(work), 'inputs': [str(f) for f in files], 'trials': []}
    for repeat in range(args.repeats):
        for index, size in enumerate(args.batch_sizes):
            engines = ('mongo', 'hive') if (repeat + index) % 2 == 0 else ('hive', 'mongo')
            name = f'size_{size}_repeat_{repeat + 1}'
            trial = scenario(name, files, size, cfg_path, out, engines=engines)
            summary['trials'].append({'repeat': repeat + 1, 'batch_size': size, **trial})
            summary['summary'] = summarize(summary['trials'])
            summary['estimated_costs'] = batch_costs(summary['summary'], trial['records'])
            tmp = out / 'timings.json.tmp'
            tmp.write_text(json.dumps(summary, indent=2) + '\n')
            tmp.replace(out / 'timings.json')
            print(f'Saved verified trial to {out / "timings.json"}', flush=True)


if __name__ == '__main__':
    main()
