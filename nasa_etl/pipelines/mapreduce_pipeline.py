from .base import NotImplementedPipeline


class MapReducePipeline(NotImplementedPipeline):
    name = "mapreduce"
    hint = ("Implement the same five methods with a Hadoop streaming / MR job whose "
            "mapper does the regex parse; keep tie-break rules from docs/PHASE1_DESIGN.pdf.")
