from pathlib import Path
import subprocess
import tempfile
import sys

passed = []
failed = []

with tempfile.TemporaryDirectory() as tmp:
    for name in sys.argv[1:]:
        print(f"\n========== {name} ==========", flush=True)

        root = Path(f"designs/fixme/{name}/golden")
        rtl = sorted((root / "rtl").glob("*.*v"))
        tb = root / "tb" / f"{name}_tb.sv"
        binary = Path(tmp) / f"{name}.out"

        try:
            result = subprocess.run(
                [
                    "iverilog", "-g2012",
                    "-s", f"{name}_tb",
                    "-o", str(binary),
                    str(tb),
                    *map(str, rtl),
                ],
                capture_output=True,
                text=True,
                timeout=60,
            )

            if result.returncode:
                print(result.stderr)
                failed.append(name)
                continue

            print("[PASS] Compilation")

            result = subprocess.run(
                ["vvp", "-N", str(binary)],
                capture_output=True,
                text=True,
                timeout=10,
            )

            print(result.stdout)
            print(result.stderr)

            if (
                result.returncode == 0
                and f"PASS: {name} reference testbench"
                in result.stdout
            ):
                passed.append(name)
            else:
                failed.append(name)

        except subprocess.TimeoutExpired:
            print("[FAIL] Timeout")
            failed.append(name)

print("\n========== SUMMARY ==========")
print(f"Passed: {len(passed)}/{len(passed) + len(failed)}")
print("Passed designs:", passed)
print("Failed designs:", failed)

raise SystemExit(1 if failed else 0)
