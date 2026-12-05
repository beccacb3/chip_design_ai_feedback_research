"""Rule-based mutation generator for Verilog hardware designs.

Generates syntactically valid, compile-checked faulty RTL variants under either:
  - `golden/mutants/`   (default `--pool golden`: held-out §4.1.2 final evaluation pool)
  - `feedback_mutants/` (`--pool feedback`: strictly disjoint training/feedback pool for E5+)

Mutation operators:
  - AOR: Arithmetic Operator Replacement (+ <-> -, * <-> +)
  - ROR: Relational Operator Replacement (== <-> !=, <= <-> <, >= <-> >)
  - COR: Condition / Logical Operator Replacement (&& <-> ||)
  - BOR: Bitwise Operator Replacement (& <-> |, ^ <-> &)
  - CRR: Constant / Reset Replacement (1'b0 <-> 1'b1, 0 <-> 1)
  - ICR: Inverted Condition Replacement (if (sig) <-> if (!sig))
"""

from collections.abc import Callable
from dataclasses import dataclass
import hashlib
from pathlib import Path
import re
import sys
import tempfile
import yaml

REPO_ROOT = Path(__file__).resolve().parent.parent
if str(REPO_ROOT) not in sys.path:
    sys.path.insert(0, str(REPO_ROOT))

from evaluation.failure_detection import is_functional_failure
from evaluation.simulation import compile_verilog, run_simulation


@dataclass
class MutationRule:
    category: str
    pattern: str
    replacement: str | Callable[[re.Match[str]], str]
    description: str


RULES = [
    # Relational operators
    MutationRule("ROR", r"(===|!==)", lambda m: "!==" if m.group(1) == "===" else "===", "invert_case_equality"),
    MutationRule("ROR", r"(!=)", "==", "swap_not_equal_to_equal"),
    MutationRule("ROR", r"(==)", "!=", "swap_equal_to_not_equal"),
    MutationRule("ROR", r"(<=)", "<", "off_by_one_less_equal"),
    MutationRule("ROR", r"(>=)", ">", "off_by_one_greater_equal"),
    MutationRule("ROR", r"(?<!<)<(?!=|<)", ">", "invert_less_to_greater"),
    MutationRule("ROR", r"(?<!>)>(?!=|>)", "<", "invert_greater_to_less"),

    # Logical operators
    MutationRule("COR", r"(&&)", "||", "swap_logical_and_to_or"),
    MutationRule("COR", r"(\|\|)", "&&", "swap_logical_or_to_and"),

    # Arithmetic operators
    MutationRule("AOR", r"(\+\s*1\b|\+\s*1'b1)", "- 1'b1", "off_by_one_sub_instead_of_add"),
    MutationRule("AOR", r"(?<!\+)\+(?!\+|\=)", "-", "swap_add_to_sub"),
    MutationRule("AOR", r"(?<!-)-(?!-|\=)", "+", "swap_sub_to_add"),

    # Bitwise operators (outside bit-ranges)
    MutationRule("BOR", r"(?<!&)&(?!&|=)", "|", "swap_bitwise_and_to_or"),
    MutationRule("BOR", r"(?<!\|)\|(?!\||=)", "&", "swap_bitwise_or_to_and"),
    MutationRule("BOR", r"(\^)", "&", "swap_xor_to_and"),

    # Reset / constant values
    MutationRule("CRR", r"(\b1'b0\b)", "1'b1", "stuck_at_one"),
    MutationRule("CRR", r"(\b1'b1\b)", "1'b0", "stuck_at_zero"),
    MutationRule("CRR", r"(<=\s*)([0-9]+'d0\b|0\b)", r"\g<1>1", "corrupt_reset_zero_to_one"),
    MutationRule("CRR", r"(<=\s*)([0-9]+'d1\b|1\b)", r"\g<1>0", "corrupt_reset_one_to_zero"),

    # Inverted condition
    MutationRule("ICR", r"(if\s*\(\s*)([A-Za-z_]\w*)(\s*\))", r"\g<1>!\g<2>\g<3>", "invert_signal_condition"),
    MutationRule("ICR", r"(if\s*\(\s*)!([A-Za-z_]\w*)(\s*\))", r"\g<1>\g<2>\g<3>", "remove_negation_condition"),

    # Ternary operator branch swap (useful for compact mux/dff expressions)
    MutationRule("TER", r"(\?\s*)([^?:;]+?)(\s*:\s*)([^?:;]+?)(\s*;)", r"\g<1>\g<4>\g<3>\g<2>\g<5>", "swap_ternary_branches"),

    # Assignment RHS inversion (useful for pass-through / memory / mux designs)
    MutationRule("AIR", r"^(\s*assign\s+[A-Za-z_][\w\[\]:\s]*=\s*)([^;]+)(;)", r"\g<1>~(\g<2>)\g<3>", "invert_assign_rhs"),
    MutationRule("AIR", r"^(\s*[A-Za-z_][\w\[\]:\s]*<=\s*)([^;]+)(;)", r"\g<1>~(\g<2>)\g<3>", "invert_nb_assign_rhs"),
    MutationRule("AIR", r"^(\s*[A-Za-z_][\w\[\]:\s]*=\s*)([^=;]+)(;)", r"\g<1>~(\g<2>)\g<3>", "invert_blocking_assign_rhs"),
]


def strip_comments_and_strings(line: str) -> tuple[str, str]:
    """Return (code_part, comment_part)."""
    if "//" in line:
        code, comment = line.split("//", 1)
        return code, "//" + comment
    return line, ""


def is_mutable_line(line: str) -> bool:
    """Return True if line contains mutable procedural or continuous assignment logic."""
    stripped = line.strip()
    if not stripped:
        return False
    if stripped.startswith(("//", "/*", "*", "module", "endmodule", "input", "output", "inout", "wire", "reg")):
        return False
    if stripped.startswith(("parameter", "localparam", "`")):
        return False
    return True


def _inside_brackets(text: str, pos: int) -> bool:
    """Return True if character index `pos` lies inside square brackets `[...]` (bit-slice/index)."""
    depth = 0
    for ch in text[:pos]:
        if ch == "[":
            depth += 1
        elif ch == "]" and depth > 0:
            depth -= 1
    return depth > 0


def _inside_parens(text: str, pos: int) -> bool:
    """Return True if character index `pos` lies inside parentheses `(...)`."""
    depth = 0
    for ch in text[:pos]:
        if ch == "(":
            depth += 1
        elif ch == ")" and depth > 0:
            depth -= 1
    return depth > 0


def generate_candidate_mutants(source_text: str) -> list[tuple[str, str, str, int]]:
    """Generate (mutated_source, operator_name, rule_desc, 1-indexed lineno) tuples."""
    candidates = []
    lines = source_text.splitlines()

    for idx, line in enumerate(lines):
        if not is_mutable_line(line):
            continue
        code_part, comment_part = strip_comments_and_strings(line)
        if not code_part.strip():
            continue

        for rule in RULES:
            pattern = rule.pattern
            replacement = rule.replacement

            for m in re.finditer(pattern, code_part):
                # Avoid mutating arithmetic operators inside bit-slice ranges like [31:24] or [N-1:0].
                if rule.category == "AOR" and _inside_brackets(code_part, m.start()):
                    continue
                # Avoid turning non-blocking assignment `<=` into relational `<` outside conditions.
                if rule.description == "off_by_one_less_equal" and not _inside_parens(code_part, m.start()):
                    continue
                # Avoid applying blocking-assignment AIR to `assign`, `<=`, `==`, `!=`, `>=`, `for`, `case`.
                if rule.description == "invert_blocking_assign_rhs":
                    stripped = code_part.lstrip()
                    if stripped.startswith(("assign ", "for", "if", "else", "case", "while", "always")):
                        continue
                    if any(op in code_part for op in ("<=", "==", "!=", ">=")):
                        continue
                repl_text = replacement(m) if callable(replacement) else m.expand(replacement)
                mutated_code = code_part[: m.start()] + repl_text + code_part[m.end() :]
                if mutated_code != code_part:
                    new_lines = list(lines)
                    new_lines[idx] = mutated_code + comment_part
                    candidate_text = "\n".join(new_lines) + "\n"
                    tag = f"{rule.category.lower()}_{rule.description}"
                    candidates.append((candidate_text, rule.category, tag, idx + 1))
                break

    return candidates


def _diff_lines(golden_text: str, mutant_text: str) -> set[int]:
    g_lines = golden_text.splitlines()
    m_lines = mutant_text.splitlines()
    return {
        i for i, (g, m) in enumerate(zip(g_lines, m_lines), start=1) if g != m
    }


def _find_golden_tb(design_folder: Path, design_name: str) -> Path | None:
    tb_dir = design_folder / "golden" / "tb"
    if not tb_dir.is_dir():
        return None
    exact = tb_dir / f"{design_name}_tb.sv"
    if exact.is_file():
        return exact
    tbs = sorted(tb_dir.glob("*.*v"))
    return tbs[0] if tbs else None


def _killed_by_golden_tb(
    rtl_files: list[Path],
    primary_rtl: Path,
    mutant_path: Path,
    golden_tb: Path,
    out_bin: Path,
    timeout_s: int = 20,
) -> bool:
    """Return True iff `mutant_path` compiles with `golden_tb` and is explicitly killed by it."""
    if len(rtl_files) <= 1:
        sources = [mutant_path, golden_tb]
    else:
        sources = [
            mutant_path if f == primary_rtl else f
            for f in rtl_files
        ] + [golden_tb]
    ok, _ = compile_verilog(sources, out_bin)
    if not ok:
        return False
    passed, stdout, stderr = run_simulation(out_bin, timeout_s=timeout_s, isolate_cwd=True)
    return (not passed) and is_functional_failure(stdout + "\n" + stderr)


def generate_mutants_for_design(
    design_folder: Path,
    max_mutants: int = 3,
    force: bool = False,
    pool: str = "golden",
    require_golden_kill: bool | None = None,
) -> list[Path]:
    """Generate up to max_mutants compiling mutants under `golden/mutants/` or `feedback_mutants/`."""
    design_folder = Path(design_folder)
    if pool == "feedback":
        mutants_dir = design_folder / "feedback_mutants"
        prefix = "fb_mutant"
    elif pool == "golden":
        mutants_dir = design_folder / "golden" / "mutants"
        prefix = "mutant"
    else:
        raise ValueError(f"Unknown mutant pool: {pool!r} (expected 'golden' or 'feedback')")
    mutants_dir.mkdir(parents=True, exist_ok=True)

    existing = sorted(mutants_dir.glob(f"{prefix}_*.v*"))
    if existing and not force:
        print(f"[{design_folder.name}] Already has {len(existing)} {pool} mutant(s); skipping (use --force to overwrite)")
        return existing

    rtl_files = sorted((design_folder / "golden" / "rtl").glob("*.*v"))
    if not rtl_files:
        print(f"[{design_folder.name}] No RTL files found in golden/rtl/")
        return []

    design_yaml = yaml.safe_load((design_folder / "design.yaml").read_text())
    top_module = design_yaml.get("top_module", design_folder.name)

    # Primary target for mutation is the top-level RTL file or the single RTL file
    primary_rtl = rtl_files[0]
    for rf in rtl_files:
        if rf.stem == top_module or rf.name == f"{top_module}.v":
            primary_rtl = rf
            break

    source_text = primary_rtl.read_text()

    # For feedback pool, strictly exclude any mutant identical to held-out golden/mutants/
    # and prefer mutating disjoint RTL lines that map to requirements.yaml.
    excluded_hashes: set[str] = set()
    golden_lines_used: set[int] = set()
    req_lines: set[int] = set()
    if pool == "feedback":
        for gm in sorted((design_folder / "golden" / "mutants").glob("*.*v")):
            gm_bytes = gm.read_bytes()
            excluded_hashes.add(hashlib.sha256(gm_bytes).hexdigest())
            golden_lines_used.update(_diff_lines(source_text, gm_bytes.decode(errors="replace")))
        req_file = design_folder / "requirements.yaml"
        if req_file.is_file():
            req_data = yaml.safe_load(req_file.read_text()) or {}
            for r in req_data.get("requirements", []):
                req_lines.update(int(x) for x in r.get("rtl_lines", []))

    candidates = generate_candidate_mutants(source_text)
    if pool == "feedback":
        # Prioritize candidates on:
        #   (1) lines not mutated in golden/mutants/
        #   (2) lines mapped in requirements.yaml
        #   (3) classic operator mutations before broad AIR RHS inversions
        #   (4) spread across lines
        candidates.sort(
            key=lambda c: (
                1 if c[3] in golden_lines_used else 0,
                0 if (not req_lines or c[3] in req_lines) else 1,
                1 if c[1] == "AIR" else 0,
                c[3],
            )
        )

    # Filter candidates by compile validation (and golden-TB killability for feedback pool)
    if require_golden_kill is None:
        require_golden_kill = pool == "feedback"
    golden_tb = _find_golden_tb(design_folder, design_folder.name) if require_golden_kill else None

    valid_mutants = []
    seen_hashes = set(excluded_hashes)
    valid_lines: set[int] = set()

    with tempfile.TemporaryDirectory() as tmp:
        for idx, (mut_text, category, tag, lineno) in enumerate(candidates):
            h = hashlib.sha256(mut_text.encode("utf-8")).hexdigest()
            if h in seen_hashes:
                continue
            seen_hashes.add(h)

            tmp_mutant = Path(tmp) / f"candidate_{idx}{primary_rtl.suffix}"
            tmp_mutant.write_text(mut_text)
            tmp_out = Path(tmp) / f"bin_{idx}.out"

            other_rtls = [f for f in rtl_files if f != primary_rtl]
            sources = [*other_rtls, tmp_mutant]

            ok, _ = compile_verilog(sources, tmp_out, args=["-s", top_module])
            if not ok:
                continue
            if golden_tb is not None:
                tb_bin = Path(tmp) / f"tb_bin_{idx}.out"
                if not _killed_by_golden_tb(rtl_files, primary_rtl, tmp_mutant, golden_tb, tb_bin):
                    continue
            valid_mutants.append((mut_text, category, tag, lineno))
            valid_lines.add(lineno)
            # Stop early only once we have plenty of line & operator diversity
            if len(valid_mutants) >= max_mutants * 4 and len(valid_lines) >= max_mutants:
                break

    if not valid_mutants:
        print(f"[{design_folder.name}] Warning: No valid compiling {pool} mutants could be generated.")
        return []

    # Select up to max_mutants ensuring diversity of categories and lines
    selected = []
    by_cat: dict[str, list] = {}
    for m in valid_mutants:
        by_cat.setdefault(m[1], []).append(m)

    used_lines: set[int] = set()
    while len(selected) < max_mutants and any(by_cat.values()):
        progressed = False
        for cat in list(by_cat.keys()):
            if not by_cat[cat]:
                continue
            # Prefer a line not yet chosen in this pool
            pick_idx = next((i for i, m in enumerate(by_cat[cat]) if m[3] not in used_lines), 0)
            chosen = by_cat[cat].pop(pick_idx)
            selected.append(chosen)
            used_lines.add(chosen[3])
            progressed = True
            if len(selected) >= max_mutants:
                break
        if not progressed:
            break

    # Clean existing if force
    if force:
        for f in existing:
            f.unlink()

    generated_paths = []
    ext = primary_rtl.suffix
    rel_sub = "feedback_mutants" if pool == "feedback" else "golden/mutants"
    for i, (mut_text, _, tag, _) in enumerate(selected, start=1):
        filename = f"{prefix}_{i:02d}_{tag}{ext}"
        out_path = mutants_dir / filename
        out_path.write_text(mut_text)
        generated_paths.append(out_path)
        print(f"  + Generated {design_folder.name}/{rel_sub}/{filename}")

    return generated_paths


def main():
    args = sys.argv[1:]
    force = "--force" in args
    pool = "golden"
    max_mutants = 3
    design_names: list[str] = []
    i = 0
    while i < len(args):
        a = args[i]
        if a == "--force":
            i += 1
        elif a == "--pool" and i + 1 < len(args):
            pool = args[i + 1]
            i += 2
        elif a == "--max-mutants" and i + 1 < len(args):
            max_mutants = int(args[i + 1])
            i += 2
        elif not a.startswith("--"):
            design_names.append(a)
            i += 1
        else:
            raise SystemExit(f"Unknown option: {a}")

    if not design_names:
        benchmark_yaml = REPO_ROOT / "configs" / "designs" / "fixme30.yaml"
        if benchmark_yaml.is_file():
            paths = yaml.safe_load(benchmark_yaml.read_text()).get("paths", [])
            design_dirs = [REPO_ROOT / p for p in paths]
        else:
            design_dirs = sorted((REPO_ROOT / "designs" / "fixme").iterdir())
        example_counter = REPO_ROOT / "designs" / "examples" / "counter4"
        if example_counter.is_dir():
            design_dirs.append(example_counter)
    else:
        design_dirs = []
        for name in design_names:
            p = Path(name)
            if p.is_dir() and (p / "design.yaml").is_file():
                design_dirs.append(p)
            else:
                design_dirs.append(REPO_ROOT / "designs" / "fixme" / name)

    total_generated = 0
    for d in design_dirs:
        if d.is_dir() and (d / "design.yaml").is_file():
            mutants = generate_mutants_for_design(d, max_mutants=max_mutants, force=force, pool=pool)
            total_generated += len(mutants)

    print(f"\nDone! Generated/verified {total_generated} {pool} mutants across {len(design_dirs)} designs.")


if __name__ == "__main__":
    main()
