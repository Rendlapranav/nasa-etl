import contextlib
import io
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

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

    def test_phase_two_hooks_fail_clearly(self):
        for name in ('pig', 'mapreduce'):
            with self.assertRaisesRegex(SystemExit, 'Phase 2'):
                get_pipeline(name, {})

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
