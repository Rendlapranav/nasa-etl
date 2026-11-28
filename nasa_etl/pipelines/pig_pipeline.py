from .base import NotImplementedPipeline


class PigPipeline(NotImplementedPipeline):
    name = "pig"
    hint = ("Implement load_batch (stage chunk file), parse_and_count (Pig REGEX_EXTRACT_ALL "
            "script) and query_q1..q3 (GROUP/ORDER/LIMIT), returning the schemas in base.py.")
