"""Validate reference testbenches using production simulation helpers."""

import sys
import tempfile
from pathlib import Path

from evaluation.simulation import compile_verilog, run_simulation


passed = []
failed = []

for name in sys.argv[1:]:
    print(f"\n========== {name} ==========")

    folder = Path("designs/fixme") / name

    rtl = sorted((folder / "golden/rtl").glob("*.*v"))
    tb = folder / "golden/tb" / f"{name}_tb.sv"

    if not rtl or not tb.is_file():
        print("[FAIL] Missing RTL or reference testbench")
        failed.append(name)
        continue

    with tempfile.TemporaryDirectory() as temp:
        binary = Path(temp) / "reference.out"

        compiled, diagnostics = compile_verilog(
            [*rtl, tb],
            binary,
            args=["-s", f"{name}_tb"],
        )

        if not compiled:
            print("[FAIL] Compilation")
            print(diagnostics)
            failed.append(name)
            continue

        print("[PASS] Compilation")

        ok, stdout, stderr = run_simulation(
            binary,
            timeout_s=10,
        )

        print(stdout)
        print(stderr)

        success_markers = [
            f"PASS: {name} reference testbench",
        ]

        if name in {"dffr_async", "alu_select"}:
            success_markers.append(
                f"ALL {name.upper()} TESTS PASSED"
            )

        if ok and any(marker in stdout for marker in success_markers):
            passed.append(name)
        else:
            failed.append(name)

print("\n========== SUMMARY ==========")
print(f"Passed: {len(passed)}/{len(passed) + len(failed)}")
print("Passed designs:", passed)
print("Failed designs:", failed)

raise SystemExit(1 if failed else 0)
