#!/usr/bin/env python3
"""Standalone reporter: prints run/batch metadata and Q1-Q3 tables for a run_id."""
import argparse
from decimal import Decimal

from . import config as cfgmod, db
from .paths import DEFAULT_CONFIG


def _fmt(v, column=None):
    if v is None:
        return "NULL"
    if isinstance(v, bool):
        return str(v)
    if isinstance(v, int):
        return f"{v:,}"
    if isinstance(v, (float, Decimal)):
        precision = {"runtime_seconds": 3, "process_seconds": 3, "error_rate": 6, "avg_batch_size": 2}.get(column)
        return f"{v:,.{precision}f}" if precision is not None else str(v)
    return str(v)


def table(title, headers, rows, max_rows=None):
    shown = rows if not max_rows else rows[:max_rows]
    cells = [[_fmt(v, column) for column, v in zip(headers, r)] for r in shown]
    widths = [max(len(h), *(len(c[i]) for c in cells)) if cells else len(h)
              for i, h in enumerate(headers)]
    line = "+-" + "-+-".join("-" * w for w in widths) + "-+"
    print(f"\n{title}")
    print(line)
    print("| " + " | ".join(h.ljust(w) for h, w in zip(headers, widths)) + " |")
    print(line)
    for c in cells:
        print("| " + " | ".join(v.rjust(w) if _num(v) else v.ljust(w)
                                for v, w in zip(c, widths)) + " |")
    print(line)
    if max_rows and len(rows) > max_rows:
        print(f"... {len(rows) - max_rows} more rows (use --max-rows 0 for all)")


def _num(s):
    return s.replace(",", "").replace(".", "", 1).replace("-", "", 1).isdigit()


def _q(conn, sql, params):
    with conn.cursor() as cur:
        cur.execute(sql, params)
        return [d[0] for d in cur.description], cur.fetchall()


QUERIES = [
    ("Q1  Daily Traffic", "q1_daily_traffic",
     "log_date, status_code, request_count, total_bytes", "log_date, status_code"),
    ("Q2  Top 20 Resources", "q2_top_resources",
     "resource_path, request_count, total_bytes, distinct_host_count",
     'request_count DESC, resource_path COLLATE "C"'),
    ("Q3  Hourly Error Analysis (400-599)", "q3_hourly_errors",
     "log_date, log_hour, error_request_count, total_request_count, error_rate, "
     "distinct_error_hosts", "log_date, log_hour"),
]


def print_report(conn, run_id, batch_id=None, latest=False, max_rows=20):
    h, rows = _q(conn, "SELECT pipeline_name, query_name, runtime_seconds, batch_size_config, "
                       "avg_batch_size, non_empty_batches, total_processed_records, "
                       "malformed_count, status FROM runs WHERE run_id=%s", (run_id,))
    if not rows:
        raise SystemExit(f"run_id {run_id} not found")
    r = rows[0]
    print("=" * 78)
    print(f"RUN {run_id}  pipeline={r[0]}  query_name={r[1]}  status={r[8]}")
    print(f"runtime={_fmt(r[2], 'runtime_seconds')}s  batch_size(config)={r[3]}  avg_batch_size={_fmt(r[4], 'avg_batch_size')}  "
          f"batches={r[5]}  records={_fmt(r[6])}  malformed_count={_fmt(r[7])}")
    print("=" * 78)

    bh, brows = _q(conn, "SELECT pipeline_name AS pipeline, batch_id, batch_size, "
                         "malformed_count, process_seconds FROM batches WHERE run_id=%s "
                         "ORDER BY batch_id", (run_id,))
    if batch_id is not None:
        brows = [b for b in brows if b[1] == batch_id]
        if not brows:
            raise SystemExit(f"batch {batch_id} not found in run {run_id}")
    elif latest and brows:
        brows = brows[-1:]
    table("Batch metadata", bh, brows, max_rows)

    for b in brows:
        bid = b[1]
        for title, tbl, cols, order in QUERIES:
            ch, data = _q(conn, f"SELECT {cols} FROM {tbl} WHERE run_id=%s AND batch_id=%s "
                                f"ORDER BY {order}", (run_id, bid))
            table(f"[batch {bid}] {title}", ch, data, max_rows)


def main():
    ap = argparse.ArgumentParser(description="Print Q1-Q3 + metadata for a run")
    ap.add_argument("--run-id", type=int, help="default: latest run")
    selection = ap.add_mutually_exclusive_group()
    selection.add_argument("--batch-id", type=int, help="default: all batches")
    selection.add_argument("--latest-batch", action="store_true", help="only the last batch")
    ap.add_argument("--max-rows", type=int, default=20, help="rows per table (0 = all)")
    ap.add_argument("--config", default=str(DEFAULT_CONFIG))
    a = ap.parse_args()
    if a.max_rows < 0:
        ap.error("max rows must be >= 0")
    conn = db.connect(cfgmod.load_config(a.config, exclude=("mongo", "hive")))
    try:
        run_id = a.run_id
        if run_id is None:
            run_id = _q(conn, "SELECT max(run_id) FROM runs", ())[1][0][0]
            if run_id is None:
                raise SystemExit("No runs found")
        print_report(conn, run_id, a.batch_id, a.latest_batch, a.max_rows)
    finally:
        conn.close()


if __name__ == "__main__":
    main()
