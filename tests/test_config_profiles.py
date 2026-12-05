"""Tests for multi-parent `extends:` composition and shared experiment profiles."""

from pathlib import Path
import tempfile
import unittest

from framework.config import REPO_ROOT, load_experiment, load_yaml


class TestConfigProfiles(unittest.TestCase):
    def test_multi_extends_merges_left_to_right_and_child_wins(self):
        with tempfile.TemporaryDirectory() as tmp:
            tmp_dir = Path(tmp)
            (tmp_dir / "base.yaml").write_text("a: 1\nb: 2\nc: 3\n")
            (tmp_dir / "profile.yaml").write_text("b: 20\nd: 40\n")
            child = tmp_dir / "child.yaml"
            child.write_text(
                f"extends:\n  - {tmp_dir / 'base.yaml'}\n  - {tmp_dir / 'profile.yaml'}\n"
                "c: 300\n"
            )
            resolved = load_yaml(child)
            self.assertEqual(resolved, {"a": 1, "b": 20, "c": 300, "d": 40})

    def test_invalid_extends_raises(self):
        with tempfile.TemporaryDirectory() as tmp:
            bad = Path(tmp) / "bad.yaml"
            bad.write_text("extends: 123\nname: bad\n")
            with self.assertRaises(ValueError):
                load_yaml(bad)

    def test_circular_extends_raises(self):
        with tempfile.TemporaryDirectory() as tmp:
            tmp_dir = Path(tmp)
            a = tmp_dir / "a.yaml"
            b = tmp_dir / "b.yaml"
            a.write_text(f"extends: {b}\n")
            b.write_text(f"extends: {a}\n")
            with self.assertRaises(ValueError):
                load_yaml(a)

    def test_per_req_fixme30_ladder_shares_profile_and_isolates_testing(self):
        e2 = load_experiment("configs/experiments/per_requirement/e2_per_req_fixme30_deepseek.yaml")
        e3 = load_experiment("configs/experiments/per_requirement/e3_per_req_fixme30_deepseek.yaml")
        e4 = load_experiment("configs/experiments/per_requirement/e4_per_req_fixme30_deepseek.yaml")

        # All shared profile settings are identical across E2, E3, and E4.
        for cfg in (e2, e3, e4):
            self.assertEqual(cfg.model.name, "deepseek_v4_flash")
            self.assertEqual(cfg.designs.name, "fixme30")
            self.assertTrue(cfg.simulation.isolate_cwd)
            self.assertTrue(cfg.feedback.decompose_requirements)
            self.assertTrue(cfg.feedback.per_requirement_files)
            self.assertEqual(cfg.max_iterations, 3)
            self.assertEqual(cfg.seeds, [0])
            self.assertEqual(cfg.final_eval, e2.final_eval)
            self.assertEqual(cfg.model, e2.model)
            self.assertEqual(cfg.designs, e2.designs)
            self.assertEqual(cfg.simulation, e2.simulation)
            self.assertEqual(cfg.feedback, e2.feedback)

        # Only the testing checks differ between levels.
        self.assertEqual(
            [t.name for t in e2.testing],
            ["compile", "simulate", "requirement_groups"],
        )
        self.assertEqual(
            [t.name for t in e3.testing],
            ["compile", "simulate", "requirement_groups", "req_code_coverage"],
        )
        self.assertEqual(
            [t.name for t in e4.testing],
            [
                "compile",
                "simulate",
                "requirement_groups",
                "req_code_coverage",
                "req_functional_coverage",
            ],
        )

    def test_all_experiment_configs_load_cleanly(self):
        exp_root = REPO_ROOT / "configs" / "experiments"
        exp_files = sorted(
            p for p in exp_root.rglob("*.yaml") if "profiles" not in p.relative_to(exp_root).parts
        )
        self.assertGreater(len(exp_files), 0)
        for path in exp_files:
            cfg = load_experiment(str(path.relative_to(REPO_ROOT)))
            self.assertTrue(cfg.name)


if __name__ == "__main__":
    unittest.main()
