"""Simulation runner: compiles and runs Verilog/SystemVerilog with iverilog and vvp."""

import subprocess
from pathlib import Path


def compile_verilog(
    sources: list[Path],
    out_bin: Path,
    args: list[str] | None = None,
    cwd: Path | None = None,
) -> tuple[bool, str]:
    """Compile Verilog sources with iverilog. Returns (success, diagnostics)."""
    if not sources:
        return False, "No Verilog source files provided."

    out_bin = Path(out_bin).resolve()
    out_bin.parent.mkdir(parents=True, exist_ok=True)
    out_bin.unlink(missing_ok=True)

    comp_cwd = Path(cwd).resolve() if cwd is not None else None

    command = [
        "iverilog",
        "-g2012",
        *(args or []),
        "-o",
        str(out_bin),
        *(str(Path(source).resolve()) for source in sources),
    ]

    try:
        result = subprocess.run(
            command,
            capture_output=True,
            text=True,
            timeout=60,
            cwd=comp_cwd,
            check=False,
        )
    except FileNotFoundError:
        return False, "iverilog is not installed."
    except subprocess.TimeoutExpired:
        return False, "Compilation timed out."

    diagnostics = result.stdout + result.stderr
    return result.returncode == 0, diagnostics


def run_simulation(
    sim_bin: Path,
    timeout_s: int = 10,
    cwd: Path | None = None,
) -> tuple[bool, str, str]:
    """Run a compiled simulation binary with vvp. Returns (passed, stdout, stderr)."""
    sim_bin = Path(sim_bin).resolve()
    sim_cwd = Path(cwd).resolve() if cwd is not None else sim_bin.parent

    try:
        result = subprocess.run(
            ["vvp", str(sim_bin)],
            capture_output=True,
            text=True,
            timeout=timeout_s,
            cwd=sim_cwd,
            check=False,
        )
    except FileNotFoundError:
        return False, "", "vvp is not installed."
    except subprocess.TimeoutExpired:
        return False, "", "Simulation timed out."

    return (
        result.returncode == 0,
        result.stdout,
        result.stderr,
    )
