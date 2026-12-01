"""Rule-based mutation generator for Verilog hardware designs.

Generates syntactically valid, compile-checked faulty RTL variants under golden/mutants/
without requiring any external API costs.

Mutation operators:
  - AOR: Arithmetic Operator Replacement (+ <-> -, * <-> +)
  - ROR: Relational Operator Replacement (== <-> !=, <= <-> <, >= <-> >)
  - COR: Condition / Logical Operator Replacement (&& <-> ||)
  - BOR: Bitwise Operator Replacement (& <-> |, ^ <-> &)
  - CRR: Constant / Reset Replacement (1'b0 <-> 1'b1, 0 <-> 1)
  - ICR: Inverted Condition Replacement (if (sig) <-> if (!sig))
"""

from dataclasses import dataclass
from pathlib import Path
import re
import sys
import tempfile
import yaml

REPO_ROOT = Path(__file__).resolve().parent.parent
if str(REPO_ROOT) not in sys.path:
    sys.path.insert(0, str(REPO_ROOT))

from designs.standardize import load_design
from evaluation.simulation import compile_verilog


@dataclass
class MutationRule:
    category: str
    pattern: str
    replacement: str
    description: str


RULES = [
    # Relational operators
    MutationRule("ROR", r"(===|!==)", lambda m: "!===" if m.group(1) == "===" else "===", "invert_case_equality"),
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
    if stripped.startswith(("parameter", "localparam", "`timescale", "`include", "`define", "`default_nettype")):
        return False
    return True


def generate_candidate_mutants(source_text: str) -> list[tuple[str, str, str]]:
    """Generate (mutated_source, operator_name, rule_desc) tuples."""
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

            if re.search(pattern, code_part):
                # Apply substitution only to code_part
                mutated_code = re.sub(pattern, replacement, code_part, count=1)
                if mutated_code != code_part:
                    new_lines = list(lines)
                    new_lines[idx] = mutated_code + comment_part
                    candidate_text = "\n".join(new_lines) + "\n"
                    tag = f"{rule.category.lower()}_{rule.description}"
                    candidates.append((candidate_text, rule.category, tag))

    return candidates


def generate_mutants_for_design(design_folder: Path, max_mutants: int = 3, force: bool = False) -> list[Path]:
    """Generate up to max_mutants compiling mutants under golden/mutants/ for a design."""
    design_folder = Path(design_folder)
    mutants_dir = design_folder / "golden" / "mutants"
    mutants_dir.mkdir(parents=True, exist_ok=True)

    existing = sorted(mutants_dir.glob("mutant_*.v*"))
    if existing and not force:
        print(f"[{design_folder.name}] Already has {len(existing)} mutant(s); skipping (use --force to overwrite)")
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
    candidates = generate_candidate_mutants(source_text)

    # Filter candidates by compile validation
    valid_mutants = []
    seen_hashes = set()
    used_categories = set()

    with tempfile.TemporaryDirectory() as tmp:
        for idx, (mut_text, category, tag) in enumerate(candidates):
            h = hash(mut_text)
            if h in seen_hashes:
                continue
            seen_hashes.add(h)

            tmp_mutant = Path(tmp) / f"candidate_{idx}{primary_rtl.suffix}"
            tmp_mutant.write_text(mut_text)
            tmp_out = Path(tmp) / f"bin_{idx}.out"

            other_rtls = [f for f in rtl_files if f != primary_rtl]
            sources = [*other_rtls, tmp_mutant]

            ok, _ = compile_verilog(sources, tmp_out, args=["-s", top_module])
            if ok:
                valid_mutants.append((mut_text, category, tag))
                used_categories.add(category)
                if len(valid_mutants) >= max_mutants * 3:
                    break

    if not valid_mutants:
        print(f"[{design_folder.name}] Warning: No valid compiling mutants could be generated.")
        return []

    # Select up to max_mutants ensuring diversity of categories
    selected = []
    # 1. Round-robin by category
    by_cat = {}
    for m in valid_mutants:
        by_cat.setdefault(m[1], []).append(m)

    while len(selected) < max_mutants and any(by_cat.values()):
        for cat in list(by_cat.keys()):
            if by_cat[cat]:
                selected.append(by_cat[cat].pop(0))
                if len(selected) >= max_mutants:
                    break

    # Clean existing if force
    if force:
        for f in existing:
            f.unlink()

    generated_paths = []
    ext = primary_rtl.suffix
    for i, (mut_text, _, tag) in enumerate(selected, start=1):
        filename = f"mutant_{i:02d}_{tag}{ext}"
        out_path = mutants_dir / filename
        out_path.write_text(mut_text)
        generated_paths.append(out_path)
        print(f"  + Generated {design_folder.name}/golden/mutants/{filename}")

    return generated_paths


def main():
    args = sys.argv[1:]
    force = "--force" in args
    design_names = [a for a in args if not a.startswith("--")]

    if not design_names:
        # Run on all 30 FIXME designs + examples
        benchmark_yaml = REPO_ROOT / "configs" / "designs" / "fixme30.yaml"
        if benchmark_yaml.is_file():
            paths = yaml.safe_load(benchmark_yaml.read_text()).get("paths", [])
            design_dirs = [REPO_ROOT / p for p in paths]
        else:
            design_dirs = sorted((REPO_ROOT / "designs" / "fixme").iterdir())
    else:
        design_dirs = [REPO_ROOT / "designs" / "fixme" / name for name in design_names]

    total_generated = 0
    for d in design_dirs:
        if d.is_dir() and (d / "design.yaml").is_file():
            mutants = generate_mutants_for_design(d, max_mutants=3, force=force)
            total_generated += len(mutants)

    print(f"\nDone! Generated/verified {total_generated} mutants across {len(design_dirs)} designs.")


if __name__ == "__main__":
    main()
