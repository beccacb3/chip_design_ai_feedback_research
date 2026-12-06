"""Compile-only validation of requirement probes for selected designs."""
from pathlib import Path
from tempfile import TemporaryDirectory
import sys

REPO_ROOT = Path(__file__).resolve().parent.parent
if str(REPO_ROOT) not in sys.path:
    sys.path.insert(0, str(REPO_ROOT))

import yaml
from designs.standardize import load_design
from framework.feedback import validate_requirements
from framework.config import load_experiment
from evaluation.testbench import _prepare_probes
from evaluation.simulation import compile_verilog


def main():
    config = load_experiment("configs/experiments/r1_single_file/e1_monolithic.yaml")
    paths = yaml.safe_load(Path("configs/designs/fixme30.yaml").read_text())["paths"]
    selected = set(sys.argv[1:])
    if selected - {Path(p).name for p in paths}:
        raise SystemExit("Unknown design name")
    failures = 0
    for path in paths:
        if selected and Path(path).name not in selected:
            continue
        design = load_design(Path(path))
        if not (Path(path) / "requirements.yaml").is_file() and not design.requirements:
            if selected:
                failures += 1
                print(f"[FAIL] {design.name}: No requirements.yaml present")
            else:
                print(f"[PENDING] {design.name}: No requirements.yaml present (pending decomposition)")
            continue
        try:
            validate_requirements(design, design.requirements)
            with TemporaryDirectory() as tmp:
                work = Path(tmp)
                sources, probes = _prepare_probes(design, work)
                expected = {n for r in design.requirements for n in r.rtl_lines}
                mapped = {int(tag.rsplit(":", 1)[1]) for tag in probes}
                if expected - mapped:
                    raise ValueError(f"Unsupported RTL lines: {sorted(expected - mapped)}")
                ok, diag = compile_verilog(sources, work / "probe.out", args=[*config.simulation.args, "-s", design.top_module])
                if not ok:
                    raise ValueError(diag)
            print(f"[PASS] {design.name}: {len(expected)} mapped lines; probes compile")
        except Exception as exc:
            failures += 1
            print(f"[FAIL] {design.name}: {exc}")
    return int(bool(failures))

if __name__ == "__main__":
    raise SystemExit(main())
