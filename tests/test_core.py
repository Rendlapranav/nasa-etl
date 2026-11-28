import contextlib
import io
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest
from unittest import mock

from nasa_etl.main import iter_batches
from nasa_etl.pipelines import get_pipeline
from nasa_etl.pipelines.base import BasePipeline
from nasa_etl.verification.reference import expected, edge_lines
from nasa_etl import report

ROOT = Path(__file__).resolve().parents[1]


class CoreTests(unittest.TestCase):
    def test_batches_preserve_raw_content_and_span_files(self):
        with tempfile.TemporaryDirectory() as temp:
            a, b = Path(temp) / 'a', Path(temp) / 'b'
            a.write_bytes(b'one\x00\x01\xff\t\r\n\n')
            b.write_bytes(b'three\nfour')
            self.assertEqual(list(iter_batches([a, b], 3)),
                             [(1, ['one\x00\x01\xff\t', '', 'three']), (2, ['four'])])
            self.assertEqual(list(iter_batches([], 2)), [])
            with self.assertRaises(ValueError):
                list(iter_batches([a], 0))

    def test_cli_rejects_invalid_limits_before_connections(self):
        for flag, value in [('-b', '0'), ('-b', '-1'), ('--max-batches', '0')]:
            p = subprocess.run([sys.executable, '-m', 'nasa_etl', '-p', 'mongo', flag, value],
                               capture_output=True, text=True)
            self.assertEqual(p.returncode, 2, p.stderr)
            self.assertIn('must be >= 1', p.stderr)

    def test_menu_selects_each_pipeline_and_reprompts(self):
        from nasa_etl.main import choose_pipeline
        sink = io.StringIO()
        for answer, name in [('1', 'pig'), ('2', 'mapreduce'), ('3', 'mongo'), ('4', 'hive'), (' Hive ', 'hive')]:
            self.assertEqual(choose_pipeline(lambda _: answer, sink), name)
        answers = iter(['0', 'spark', '5', 'mongo'])
        self.assertEqual(choose_pipeline(lambda _: next(answers), sink), 'mongo')
        self.assertIn('Please enter 1-4', sink.getvalue())

    def test_no_pipeline_without_terminal_exits_2(self):
        p = subprocess.run([sys.executable, '-m', 'nasa_etl'], stdin=subprocess.DEVNULL,
                           capture_output=True, text=True, cwd=ROOT)
        self.assertEqual(p.returncode, 2, p.stderr)
        self.assertIn('--pipeline is required', p.stderr)

    def test_raw_chunk_round_trips_exact_bytes(self):
        from nasa_etl.pipelines.hadoop_common import write_raw_chunk
        raw = [b'a \xff b', b'cr\rinside', b'', b'\x80\x01 tab\t', b'no final newline']
        lines = [b.decode('latin-1') for b in raw]
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / 'chunk'
            self.assertEqual(write_raw_chunk(path, lines), len(raw))
            self.assertEqual(path.read_bytes(), b'\n'.join(raw) + b'\n')
            self.assertEqual(path.read_bytes().split(b'\n')[:-1], raw)

    def test_hadoop_env_pins_java_conf_and_heap(self):
        from nasa_etl.pipelines.hadoop_common import hadoop_env
        env = hadoop_env({'_base_dir': '/proj'}, 512)
        self.assertEqual(env['HADOOP_CONF_DIR'], '/proj/work/hadoop-conf')
        self.assertEqual((env['TZ'], env['HADOOP_CLIENT_OPTS'], env['PIG_HEAPSIZE']), ('UTC', '-Xmx512m', '512'))

    def test_all_four_pipelines_resolve_to_pipeline_classes(self):
        import importlib
        from nasa_etl.pipelines import REGISTRY, pipeline_target
        self.assertEqual(set(REGISTRY), {'hive', 'mongo', 'pig', 'mapreduce'})
        for name in REGISTRY:
            module, cls = pipeline_target(name, {}).split(':')
            self.assertTrue(issubclass(getattr(importlib.import_module(module), cls), BasePipeline), name)

    def test_config_skips_engine_sections_that_were_not_requested(self):
        from nasa_etl import config
        with mock.patch.dict(os.environ), mock.patch.object(config, 'load_dotenv', None):
            for var in ('HIVE_HOME', 'PIG_HOME', 'HADOOP_HOME'):
                os.environ.pop(var, None)
            cfg = config.load_config(exclude=('postgres',))
            for section in ('hive', 'mongo', 'pig', 'mapreduce'):
                self.assertNotIn(section, cfg)
            self.assertIn('mongo', config.load_config(engine='mongo', exclude=('postgres',)))
            with self.assertRaisesRegex(ValueError, 'PIG_HOME'):
                config.load_config(engine='pig', exclude=('postgres',))
            with mock.patch.dict(os.environ, {'PIG_HOME': '/p', 'HADOOP_HOME': '/h'}):
                cfg = config.load_config(engine='pig', exclude=('postgres',))
            self.assertEqual(cfg['pig']['home'], '/p')
            self.assertNotIn('hive', cfg)
            self.assertNotIn('mapreduce', cfg)

    def test_cleanup_on_query_failure_and_record_loss(self):
        class Broken(BasePipeline):
            cleaned = False
            def load_batch(self, bid, lines): pass
            def parse_and_count(self, bid): return (1, 0)
            def query_q1(self, bid): raise RuntimeError('query failed')
            def query_q2(self, bid): return []
            def query_q3(self, bid): return []
            def cleanup_batch(self, bid): self.cleaned = True
        p = Broken({})
        with self.assertRaisesRegex(RuntimeError, 'query failed'):
            p.process_batch(1, ['x'])
        self.assertTrue(p.cleaned)
        p.cleaned = False
        with self.assertRaisesRegex(ValueError, 'lost records'):
            p.process_batch(1, ['x', 'y'])
        self.assertTrue(p.cleaned)

    def test_reference_has_known_sample_answers(self):
        r = expected((ROOT / 'data/samples/sample.log').read_text().splitlines())
        self.assertEqual(r['malformed'], 1)
        self.assertEqual(sum(row[2] for row in r['q1']), 4)
        self.assertEqual(sum(row[3] for row in r['q1']), 10230)
        self.assertEqual(r['q3'][0][2:], (0, 4, 0, 0))

    def test_reference_edge_cases_and_top_twenty(self):
        r = expected(edge_lines())
        self.assertEqual(len(edge_lines()), 54)
        self.assertEqual(r['malformed'], 16)
        self.assertEqual(len(r['q2']), 20)
        shared = next(row for row in r['q2'] if row[0] == '/shared')
        self.assertEqual(shared[1:], (7, 50, 2))
        hour = next(row for row in r['q3'] if str(row[0]) == '1995-07-01' and row[1] == 0)
        self.assertEqual(hour[2], 2)
        self.assertEqual(hour[-1], 2)

    def test_empty_tables_render(self):
        with contextlib.redirect_stdout(io.StringIO()) as out:
            report.table('Empty', ['a', 'b'], [])
        self.assertIn('Empty', out.getvalue())


if __name__ == '__main__':
    unittest.main()
