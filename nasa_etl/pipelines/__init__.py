"""Pipeline registry. Add a pipeline by subclassing BasePipeline and either
editing REGISTRY or adding `plugins: {name: "module:Class"}` to config/default.yaml."""
import importlib

REGISTRY = {
    "hive": "nasa_etl.pipelines.hive_pipeline:HivePipeline",
    "mongo": "nasa_etl.pipelines.mongo_pipeline:MongoPipeline",
    "pig": "nasa_etl.pipelines.pig_pipeline:PigPipeline",              # Phase 2
    "mapreduce": "nasa_etl.pipelines.mapreduce_pipeline:MapReducePipeline",  # Phase 2
}


def pipeline_target(name, cfg):
    table = {**REGISTRY, **(cfg.get("plugins") or {})}
    if name not in table:
        raise SystemExit(f"Unknown pipeline '{name}'. Available: {', '.join(sorted(table))}")
    if name in ("pig", "mapreduce") and name not in (cfg.get("plugins") or {}):
        raise SystemExit(f"{name} is a Phase 2 extension hook. Phase 1 implements hive and mongo.")
    return table[name]


def get_pipeline(name, cfg):
    module, cls = pipeline_target(name, cfg).split(":")
    return getattr(importlib.import_module(module), cls)(cfg)
