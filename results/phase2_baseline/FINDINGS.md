# Phase 2 findings log (Appendix B of the plan)

| # | Stage | Finding | Severity | Fix | Status |
| --- | --- | --- | --- | --- | --- |
| F1 | A | Archived CSV exports have CRLF; `eol=lf` would rewrite them | Medium | `*.csv -text` in `.gitattributes`; exporter fix in WP6 | Mitigated |
| F2 | A | Phase 1 results contain personal home paths (D11) | Medium | Decide D11 before the first push | **Open** |
| F9 | A | `~/.bashrc` exports JDK 11 and the Hadoop in `~/apps` has `JAVA_HOME=jdk11` in `hadoop-env.sh` | High | `scripts/env.sh` selects JDK 8, a project-owned `HADOOP_CONF_DIR`, and the clean Hadoop 3.3.6 under `~/bigdata-tools` | Fixed |
| F12 | A | This machine differs from the pilot: Ubuntu 26.04 (setup_wsl.sh knows only 22.04/24.04), PostgreSQL 18, MongoDB 9.0.8, Python 3.14 | Medium | Used `--skip-system`; all 26 tests and `validate --sample` pass unchanged | Closed |
| F13 | A | `env.sh` hard-coded the pilot's Java and Hadoop paths | Low | Paths overridable with NASA_JAVA8, NASA_HADOOP_HOME; NASA_EXTRA_PATH for mongod | Fixed |
| F14 | A | Pig and Hive tarballs obtained once; Pig also available in the local download cache with the same pinned digest | Info | Digests and PGP recorded in `toolchain_versions.txt` | Recorded |

Stage A gate (this machine): 26/26 tests with every live flag, 0 skips; `validate --sample` printed `ALL CHECKS PASSED`; Pig local run read 5, stored 4 with `\x01` delimiters; `hadoop jar wordcount` completed in LocalJobRunner.

## Stages B and C (this machine)

| # | Stage | Finding | Severity | Fix | Status |
| --- | --- | --- | --- | --- | --- |
| F15 | C | A MapReduce batch with no valid record produced no `q1/q2/q3` directories (MultipleOutputs creates them lazily) | Medium | Driver creates all query directories after the job | Fixed |
| F16 | C | `benchmark.py`, `check_q1.awk` still hard-code mongo and hive | Medium | WP8/WP9 | Open |
| F17 | C | `validate` default engines were two; now all four in a fixed order | Low | Changed | Fixed |

Stage B gate: 29/29 tests with live flags, `validate --sample` and a 100,000-record prefix pass for Mongo and Hive after the refactor.
Stage C gate: 31/31 tests (Pig and MapReduce live tests included, 0 skips); `validate --sample` and the 100,000-record prefix pass for all four engines (4 engines in 43 s); the regex is identical in HQL, Mongo, Pig and Java.
