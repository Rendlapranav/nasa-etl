"""Pig pipeline (local mode). Python only writes the raw chunk, launches batch.pig and reads
the result files. Parsing, validation, aggregation and ranking all happen in Pig Latin;
the small Java loader only splits the chunk into lines (LF-only, Latin-1)."""
from pathlib import Path

from .hadoop_common import ChunkPipeline


class PigPipeline(ChunkPipeline):
    name = "pig"
    section = "pig"

    def prepare(self, section, base):
        home = Path(section["home"])
        self.pig = home / "bin" / "pig"
        self.script = (base / section["script"]).resolve()
        self.jar = (base / section["jar"]).resolve()
        if not self.pig.is_file():
            raise RuntimeError("Pig not found. Run: python scripts/manage.py configure (check PIG_HOME in .env).")
        if not self.jar.is_file():
            raise RuntimeError(f"Missing {self.jar}. Run: python scripts/manage.py configure (builds the loader jar).")
        self.env["PIG_HOME"] = str(home)

    def command(self, batch_id):
        return [self.pig, "-x", "local", "-param", f"jar={self.jar}", "-param", f"chunk={self.chunk}",
                "-param", f"out={self.out}", self.script]
