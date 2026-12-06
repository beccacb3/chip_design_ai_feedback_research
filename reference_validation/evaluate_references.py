from pathlib import Path
from dataclasses import asdict
from datetime import datetime, timezone
import json
import traceback

from designs.standardize import load_design
from framework.config import load_experiment
from framework.models import TestingConfig

from evaluation.testbench import (
    check_compile,
    check_simulate,
    check_requirement_groups,
    check_req_code_coverage,
    check_req_functional_coverage,
)

DESIGNS = [
    # Level 1
    "dffr_async",
    "raminfr",
    "dp_mux2es",
    "crc_7",
    "mix_columns",
    "alu_adder",
    "fifo4",
    "ziptimer",
    "a25_wishbone_buf",
    "alu_select",
    # Level 2
    "rtcdate",
    "idex_stage",
    "p16c5x_alu",
    "vga_controller",
    "wishbonearb",
    "uart_rxsm",
    "generic_fifo_ctrl",
    "spixif",
    "fpu_sub",
    "i2c_slave_model",
    # Level 3
    "ima_adpcm_dec",
    "omsp_register_file",
    "spi_master",
    "bresenham_line",
    "async_fifo",
    "aximwr2wbsp",
    "fpu_addsub",
    "mdio_slave",
    "mt48lc8m16a2",
    "ae18_core",
]

sim = load_experiment(
    "configs/experiments/r1_single_file/e1_monolithic_deepseek.yaml"
).simulation

timestamp = datetime.now(timezone.utc).strftime(
    "%Y%m%d_%H%M%S_%f"
)

root = Path("runs/reference_validation") / timestamp
root.mkdir(parents=True, exist_ok=False)

results = []

def score(result, key):
    if result.details.get("available") is False:
        return None

    value = result.details.get(key)

    return float(value) if value is not None else None

def pct(value):
    return "N/A" if value is None else f"{value:.1%}"

for name in DESIGNS:
    print(f"\n========== {name} ==========", flush=True)

    work = root / name
    work.mkdir(parents=True)

    row = {
        "design": name,
        "compiles": False,
        "golden_accept": False,
        "code_coverage": None,
        "requirement_coverage": None,
        "functional_coverage": None,
        "checks": {},
    }

    try:
        design = load_design(Path(f"designs/fixme/{name}"))

        assert len(design.golden_tb) == 1

        tb = Path(design.golden_tb[0]).resolve()

        checks = row["checks"]

        comp = check_compile(
            design, tb, work, sim,
            TestingConfig(name="compile"),
        )

        checks["compile"] = asdict(comp)
        row["compiles"] = comp.passed

        print(f"Compilation: {comp.passed}")

        if comp.passed:
            simulation = check_simulate(
                design, tb, work, sim,
                TestingConfig(name="simulate"),
            )

            checks["simulate"] = asdict(simulation)
            row["golden_accept"] = simulation.passed

            print(f"Golden acceptance: {simulation.passed}")

            if not simulation.passed:
                print(simulation.summary)

        if row["golden_accept"]:
            coverage_checks = [
                (
                    "requirement_groups",
                    check_requirement_groups,
                    "requirement_coverage",
                    "req_group_coverage_score",
                ),
                (
                    "req_code_coverage",
                    check_req_code_coverage,
                    "code_coverage",
                    "coverage_score",
                ),
                (
                    "req_functional_coverage",
                    check_req_functional_coverage,
                    "functional_coverage",
                    "functional_coverage_score",
                ),
            ]

            for check_name, fn, field, key in coverage_checks:
                try:
                    check_dir = work / check_name
                    check_dir.mkdir(exist_ok=True)

                    result = fn(
                        design, tb, check_dir, sim,
                        TestingConfig(name=check_name),
                    )

                    checks[check_name] = asdict(result)
                    row[field] = score(result, key)

                    print(f"{field}: {pct(row[field])}")

                    if row[field] is None:
                        print(result.summary)

                except Exception:
                    checks[check_name] = {
                        "error": traceback.format_exc()
                    }
                    print(checks[check_name]["error"])

    except Exception:
        row["error"] = traceback.format_exc()
        print(row["error"])

    results.append(row)

    (work / "result.json").write_text(
        json.dumps(row, indent=2, default=str)
    )

    (root / "summary.json").write_text(
        json.dumps(results, indent=2, default=str)
    )

print("\n========== REFERENCE SUMMARY ==========")

print(
    f"{'Design':<22}"
    f"{'Compile':<10}"
    f"{'Golden':<10}"
    f"{'Code':<10}"
    f"{'Req':<10}"
    f"{'Func':<10}"
)

for row in results:
    print(
        f"{row['design']:<22}"
        f"{str(row['compiles']):<10}"
        f"{str(row['golden_accept']):<10}"
        f"{pct(row['code_coverage']):<10}"
        f"{pct(row['requirement_coverage']):<10}"
        f"{pct(row['functional_coverage']):<10}"
    )

accepted = sum(r["golden_accept"] for r in results)

print(f"\nGolden acceptance: {accepted}/{len(DESIGNS)}")

for field in [
    "code_coverage",
    "requirement_coverage",
    "functional_coverage",
]:
    available = [
        r[field] for r in results
        if r[field] is not None
    ]

    mean = sum(available) / len(available) if available else None

    print(
        f"{field}: {pct(mean)} "
        f"(available={len(available)}/{len(DESIGNS)})"
    )

print(f"\nResults saved to: {root}")
