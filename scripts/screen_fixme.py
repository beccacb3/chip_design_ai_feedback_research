
import csv
import os
import re
import shutil
import subprocess
import tempfile
from pathlib import Path

FIXME_ROOT = Path(os.environ.get("FIXME_ROOT", Path.home() / "Desktop" / "FIXME" / "data" / "TBGen"))
OUTPUT = Path("benchmark_screening.csv")

LEVELS = ["L1", "L2", "L3"]


def strip_comments(text):
    text = re.sub(
        r"/\*.*?\*/",
        lambda m: "\n" * m.group().count("\n"),
        text,
        flags=re.DOTALL,
    )
    return re.sub(r"//[^\n]*", "", text)


def compile_rtl(rtl_files, folder, top_module):
    with tempfile.TemporaryDirectory() as tmp:
        output = Path(tmp) / "sim.out"

        command = [
            "iverilog",
            "-g2012",
            "-I", str(folder),
            "-s", top_module,
            "-o", str(output),
            *[str(f) for f in rtl_files],
        ]

        try:
            result = subprocess.run(
                command,
                capture_output=True,
                text=True,
                timeout=60,
                cwd=folder,
            )

            diagnostics = (
                result.stdout + result.stderr
            ).strip()

            return (
                "PASS" if result.returncode == 0 else "FAIL",
                diagnostics,
            )

        except subprocess.TimeoutExpired:
            return "TIMEOUT", "Compilation exceeded 60 seconds."


def screen_design(folder, level):
    rtl_files = sorted(
        p for p in folder.iterdir()
        if p.suffix.lower() in {".v", ".sv"}
    )

    spec_files = sorted(folder.glob("*_spec.txt"))

    row = {
        "design": folder.name,
        "level": level,
        "rtl_files": len(rtl_files),
        "rtl_lines": 0,
        "rtl_code_lines": 0,
        "spec_words": 0,
        "spec_lines": 0,
        "modules": 0,
        "module_names": "",
        "top_module": "",
        "always_blocks": 0,
        "assign_statements": 0,
        "if_statements": 0,
        "case_statements": 0,
        "edge_events": 0,
        "include_directives": "",
        "compile_status": "SKIPPED",
        "diagnostics": "",
        "source_path": str(folder),
    }

    if not rtl_files or not spec_files:
        row["diagnostics"] = "Missing RTL or specification."
        return row

    rtl = "\n".join(
        p.read_text(errors="replace") for p in rtl_files
    )

    spec = "\n".join(
        p.read_text(errors="replace") for p in spec_files
    )

    code = strip_comments(rtl)

    modules = re.findall(
        r"\bmodule\s+([A-Za-z_]\w*)",
        code,
    )

    includes = re.findall(
        r'`include\s+"([^"]+)"',
        code,
    )

    row.update({
        "rtl_lines": len(rtl.splitlines()),
        "rtl_code_lines": sum(
            bool(line.strip()) for line in code.splitlines()
        ),
        "spec_words": len(spec.split()),
        "spec_lines": len(spec.splitlines()),
        "modules": len(modules),
        "module_names": ", ".join(modules),
        "always_blocks": len(re.findall(
            r"\balways(?:_ff|_comb|_latch)?\b", code
        )),
        "assign_statements": len(re.findall(
            r"\bassign\b", code
        )),
        "if_statements": len(re.findall(
            r"\bif\s*\(", code
        )),
        "case_statements": len(re.findall(
            r"\bcase[xz]?\s*\(", code
        )),
        "edge_events": len(re.findall(
            r"\b(?:posedge|negedge)\b", code
        )),
        "include_directives": ", ".join(includes),
    })

    if folder.name in modules:
        top_module = folder.name
    elif len(modules) == 1:
        top_module = modules[0]
    else:
        row["diagnostics"] = (
            "Top module requires manual identification."
        )
        return row

    row["top_module"] = top_module

    status, diagnostics = compile_rtl(
        rtl_files, folder, top_module
    )

    row["compile_status"] = status
    row["diagnostics"] = diagnostics

    return row


def main():
    if not FIXME_ROOT.is_dir():
        raise SystemExit(
            f"FIXME dataset not found: {FIXME_ROOT}"
        )

    if not shutil.which("iverilog"):
        raise SystemExit("Icarus Verilog is not installed.")

    results = []

    for level in LEVELS:
        level_path = FIXME_ROOT / level / "Text"

        print(f"\n{'=' * 60}")
        print(f"Screening {level}")
        print("=" * 60)

        for folder in sorted(level_path.iterdir()):
            if not folder.is_dir():
                continue

            row = screen_design(folder, level)
            results.append(row)

            print(
                f"[{row['compile_status']:7}] "
                f"{folder.name:30} "
                f"RTL: {row['rtl_lines']:5} lines | "
                f"Spec: {row['spec_words']:5} words | "
                f"Modules: {row['modules']}"
            )

    if not results:
        raise SystemExit("No designs found.")

    with OUTPUT.open("w", newline="") as f:
        writer = csv.DictWriter(
            f, fieldnames=list(results[0].keys())
        )
        writer.writeheader()
        writer.writerows(results)

    print(f"\n{'=' * 60}")
    print("SCREENING SUMMARY")
    print("=" * 60)

    for level in LEVELS:
        rows = [
            r for r in results if r["level"] == level
        ]

        print(f"\n{level}: {len(rows)} designs")

        for status in ["PASS", "FAIL", "TIMEOUT", "SKIPPED"]:
            count = sum(
                r["compile_status"] == status for r in rows
            )
            print(f"  {status}: {count}")

    print(f"\nTotal designs screened: {len(results)}")
    print(f"Results saved to: {OUTPUT.resolve()}")


if __name__ == "__main__":
    main()
