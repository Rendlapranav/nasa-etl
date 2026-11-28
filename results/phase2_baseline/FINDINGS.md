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
