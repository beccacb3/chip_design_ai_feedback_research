"""Offline tests of trial checkpoint and resume orchestration."""
import json
import unittest
from dataclasses import dataclass, asdict
from pathlib import Path
from tempfile import TemporaryDirectory
from types import SimpleNamespace
from unittest.mock import patch
from contextlib import ExitStack
import yaml
from framework import control_loop as loop

@dataclass
class Designs:
    paths: list
@dataclass
class Model:
    model_id: str = 'mock-model'
@dataclass
class Config:
    name: str
    designs: Designs
    model: Model
    seeds: list
@dataclass
class Provenance:
    git_commit: str = 'offline-test'
    git_dirty: bool = False
@dataclass
class Evaluation:
    design: str
    seed: int
    golden_rtl_passed: bool = True
    mutation_score: float = 1.0
    code_coverage_score: float = 1.0
    req_group_coverage_score: float = 1.0
    functional_coverage_score: float = 1.0
    turns: int = 1
    checks: list = None
    def __post_init__(self):
        if self.checks is None:
            self.checks = []

class TestResume(unittest.TestCase):
    def setUp(self):
        self.stack = ExitStack()
        self.addCleanup(self.stack.close)
        self.root = Path(self.stack.enter_context(TemporaryDirectory())).resolve()
        self.cfg = Config('offline', Designs(['first', 'second']), Model(), [0])
        self.prov = Provenance()
        self.calls = []
        self.interrupt = False
        self.stack.enter_context(patch.object(loop, 'REPO_ROOT', self.root))
        self.stack.enter_context(patch.object(loop, 'load_experiment', return_value=self.cfg))
        self.stack.enter_context(patch.object(loop, 'collect_provenance', return_value=self.prov))
        self.stack.enter_context(patch.object(loop, 'load_design', side_effect=lambda p: SimpleNamespace(name=p.name)))
        self.stack.enter_context(patch.object(loop, 'EvalResult', Evaluation))
        self.stack.enter_context(patch.object(loop, 'run_design', side_effect=self.fake_trial))
        self.stack.enter_context(patch.object(loop, 'write_summary', side_effect=self.fake_summary))
        self.network = self.stack.enter_context(patch('urllib.request.urlopen', side_effect=AssertionError('Network forbidden')))
        self.addCleanup(self.network.assert_not_called)
    def fake_trial(self, config, design, seed, trial_dir, llm_fn):
        self.calls.append(design.name)
        trial_dir.mkdir(parents=True)
        if self.interrupt and design.name == 'second':
            raise RuntimeError('simulated interruption')
        return None, Evaluation(design.name, seed)
    def fake_summary(self, root, name, model, evals):
        (root / 'summary.json').write_text(json.dumps([asdict(e) for e in evals]))
    def run_exp(self, resume=None):
        return loop.run_experiment('unused.yaml', llm_fn=lambda *a, **k: self.fail('LLM forbidden'), resume=resume)
    def interrupted_run(self):
        self.interrupt = True
        with self.assertRaisesRegex(RuntimeError, 'simulated interruption'):
            self.run_exp()
        self.interrupt = False
        return next((self.root / 'runs' / 'offline').iterdir())
    def test_completed_trials_reused(self):
        root = self.run_exp()
        self.assertEqual(self.calls, ['first', 'second'])
        self.run_exp(root)
        self.assertEqual(self.calls, ['first', 'second'])
        self.assertEqual(len(json.loads((root/'summary.json').read_text())), 2)
    def test_interruption_preserves_checkpoint_and_summary(self):
        root = self.interrupted_run()
        self.assertTrue((root/'first__seed0/completed_eval.json').is_file())
        self.assertFalse((root/'second__seed0/completed_eval.json').exists())
        self.assertEqual(len(json.loads((root/'summary.json').read_text())), 1)
    def test_incomplete_trial_requires_archive_then_resumes(self):
        root = self.interrupted_run()
        with self.assertRaisesRegex(RuntimeError, 'Incomplete trial'):
            self.run_exp(root)
        self.assertEqual(self.calls, ['first', 'second'])
        (root/'second__seed0').rename(self.root/'archived_trial')
        self.run_exp(root)
        self.assertEqual(self.calls, ['first', 'second', 'second'])
        self.assertEqual(len(json.loads((root/'summary.json').read_text())), 2)
    def test_changed_config_rejected(self):
        root = self.run_exp()
        self.cfg.seeds = [0, 1]
        with self.assertRaisesRegex(ValueError, 'configuration differs'):
            self.run_exp(root)
        self.assertEqual(len(self.calls), 2)
    def test_changed_commit_rejected(self):
        root = self.run_exp()
        self.prov.git_commit = 'different'
        with self.assertRaisesRegex(ValueError, 'same clean git commit'):
            self.run_exp(root)
    def test_dirty_git_rejected(self):
        root = self.run_exp()
        self.prov.git_dirty = True
        with self.assertRaisesRegex(ValueError, 'same clean git commit'):
            self.run_exp(root)
    def test_missing_directory_rejected(self):
        with self.assertRaisesRegex(ValueError, 'does not exist'):
            self.run_exp(self.root/'missing')

if __name__ == '__main__':
    unittest.main(verbosity=2)
