"""MapReduce pipeline (Java MapReduce API, LocalJobRunner on file:///). Python only writes
the raw chunk, launches the job and reads the result files. The Mapper parses each line and
the Reducer aggregates Q1-Q3 (see java/nasa/etl/NasaBatchJob.java)."""
from pathlib import Path

from .hadoop_common import ChunkPipeline


class MapReducePipeline(ChunkPipeline):
    name = "mapreduce"
    section = "mapreduce"

    def prepare(self, section, base):
        self.hadoop = Path(section["hadoop"])
        self.jar = (base / section["jar"]).resolve()
        if not self.hadoop.is_file():
            raise RuntimeError("Hadoop not found. Run: source scripts/env.sh (HADOOP_HOME) or manage.py configure.")
        if not self.jar.is_file():
            raise RuntimeError(f"Missing {self.jar}. Run: python scripts/manage.py configure (builds the job jar).")

    def command(self, batch_id):
        return [self.hadoop, "jar", self.jar, "nasa.etl.NasaBatchJob",
                "-D", "fs.defaultFS=file:///", "-D", "mapreduce.framework.name=local",
                "-D", f"hadoop.tmp.dir={self.work / 'tmp'}", self.chunk, self.out, self.parsed]

    def final_command(self, final_out):
        return [self.hadoop, "jar", self.jar, "nasa.etl.NasaFinalJob",
                "-D", "fs.defaultFS=file:///", "-D", "mapreduce.framework.name=local",
                "-D", f"hadoop.tmp.dir={self.work / 'tmp_final'}", self.work / "parsed", final_out]
