"""Helpers shared by the Hadoop-family engines (Hive, Pig, MapReduce).

Nothing here parses log fields. It frames input chunks, builds one identical
subprocess environment for all three engines, and reads their delimited output."""
import os
import subprocess
from pathlib import Path

SEP = "\x01"  # field delimiter used by Hive, PigStorage and the MapReduce writer


def write_raw_chunk(path, lines):
    """Write the exact original bytes of each line followed by LF. Lines arrive as
    Latin-1 strings (the controller decodes bytes 1:1), so this is lossless. The
    missing final newline of Jul95 is handled because LF is always appended."""
    count = 0
    with Path(path).open("wb") as fh:
        for line in lines:
            fh.write(line.encode("latin-1"))
            fh.write(b"\n")
            count += 1
    return count


def read_delimited(directory):
    """Read non-null result columns verbatim, including literal backslashes."""
    directory = Path(directory)
    if not directory.is_dir():
        raise RuntimeError(f"Missing engine output directory: {directory}")
    rows = []
    for p in sorted(directory.glob("*")):
        if not p.is_file() or p.name.startswith((".", "_")):
            continue
        with open(p, encoding="utf-8", errors="replace", newline="\n") as fh:
            for line in fh:
                line = line.rstrip("\n")
                if line:
                    rows.append(tuple(line.split(SEP)))
    return rows


def hadoop_env(cfg, heap_mb=768):
    """Subprocess environment: Java 8 first, project-owned HADOOP_CONF_DIR, UTC and an
    identical JVM heap for every Hadoop-family engine."""
    env = os.environ.copy()
    java = env.get("JAVA_HOME")
    if java:
        env["PATH"] = f"{java}/bin{os.pathsep}{env.get('PATH', '')}"
    conf = (Path(cfg["_base_dir"]) / cfg.get("hadoop_conf_dir", "work/hadoop-conf")).resolve()
    env["HADOOP_CONF_DIR"] = str(conf)
    env["TZ"] = "UTC"
    env["HADOOP_CLIENT_OPTS"] = f"-Xmx{heap_mb}m"
    env["PIG_HEAPSIZE"] = str(heap_mb)
    return env


def check_java8(env):
    """Fail early with a clear message instead of a Hive/Pig stack trace."""
    java = Path(env.get("JAVA_HOME", "")) / "bin" / "java"
    if not java.is_file():
        raise RuntimeError("JAVA_HOME does not point to a Java 8 installation. Run: source scripts/env.sh")
    out = subprocess.run([str(java), "-version"], capture_output=True, text=True, env=env)
    if 'version "1.8.' not in out.stderr:
        raise RuntimeError("Hive, Pig and MapReduce need Java 8 here. Run: source scripts/env.sh "
                           f"(found: {out.stderr.splitlines()[0] if out.stderr else 'unknown'})")
    conf = Path(env["HADOOP_CONF_DIR"])
    if not (conf / "core-site.xml").is_file():
        raise RuntimeError(f"Hadoop conf dir {conf} is missing. Run: source scripts/env.sh "
                           "or python scripts/manage.py configure")


def run_logged(cmd, log_path, timeout, env, cwd, label):
    """Run an engine command, write its combined output to log_path and raise with the
    log tail on failure. Returns the combined output."""
    proc = subprocess.run([str(c) for c in cmd], env=env, capture_output=True, text=True,
                          errors="replace", timeout=timeout, cwd=cwd)
    output = proc.stdout + "\n" + proc.stderr
    Path(log_path).write_text(output, encoding="utf-8")
    if proc.returncode != 0:
        raise RuntimeError(f"{label} failed; full log: {log_path}\n{output[-5000:]}")
    return output
