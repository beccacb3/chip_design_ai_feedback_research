"""Put designs into the standard layout, check them, and load Design contracts.

Every design lives in its own folder:

    designs/<group>/<name>/
        design.yaml         name, top_module, original_name
        spec.md             the natural-language specification (given to agent)
        requirements.yaml   LLM-decomposed requirement groups (generated_by: llm)
        golden/             reference answer key (held back for evaluation)
            rtl/            reference Verilog files (known-good DUT)
            tb/             (optional) reference testbench
            mutants/        (optional) buggy RTL files for mutation testing

Usage:
    python3 designs/standardize.py check
    python3 designs/standardize.py decompose [<design_folder> ...]
    python3 designs/standardize.py import-verilogeval <source_folder> <group> [--apply]
"""
import hashlib
import re
import shutil
import sys
from pathlib import Path

import yaml

REPO_ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(REPO_ROOT))
from framework.models import Design, ModelConfig, RequirementGroup  # noqa: E402

DESIGNS = REPO_ROOT / "designs"

VERILOGEVAL_FILE = re.compile(r"^Prob\d+_(.+)_(prompt|ref|test)\.(txt|sv|v)$")


def clean_name(name):
    """Make a consistent folder name: 'Vector2-Rev' -> 'vector2_rev'."""
    return re.sub(r"[^a-z0-9]+", "_", name.lower()).strip("_")


def module_names(verilog_file):
    """Return the names of the modules defined in a Verilog file."""
    return re.findall(r"^\s*module\s+(\w+)", verilog_file.read_text(), re.MULTILINE)


def load_requirements_file(req_file: Path) -> list[RequirementGroup]:
    """Load RequirementGroups from a requirements.yaml file."""
    if not req_file.is_file():
        return []
    data = yaml.safe_load(req_file.read_text()) or {}
    return [RequirementGroup(**r) for r in data.get("requirements", [])]


def load_design(folder: Path) -> Design:
    """Load a design folder into the Design dataclass."""
    folder = folder.resolve()
    info = yaml.safe_load((folder / "design.yaml").read_text())
    rel = lambda p: str(p.relative_to(REPO_ROOT))
    req_file = folder / "requirements.yaml"
    reqs = (
        load_requirements_file(req_file)
        if req_file.is_file()
        else [RequirementGroup(**r) for r in info.get("requirements", [])]
    )
    return Design(
        name=info["name"],
        top_module=info["top_module"],
        original_name=info.get("original_name", info["name"]),
        spec_path=rel(folder / "spec.md"),
        golden_rtl=[rel(p) for p in sorted((folder / "golden" / "rtl").glob("*.*v"))],
        golden_tb=[rel(p) for p in sorted((folder / "golden" / "tb").glob("*.*v"))],
        golden_mutants=[rel(p) for p in sorted((folder / "golden" / "mutants").glob("*.*v"))],
        feedback_mutants=[rel(p) for p in sorted((folder / "feedback_mutants").glob("*.*v"))],
        requirements=reqs,
    )


# --------------------------------------------------------------------- check


def check_design(folder):
    """Return a list of problems with one design folder."""
    problems = []

    if folder.name != clean_name(folder.name):
        problems.append(f"folder name should be '{clean_name(folder.name)}'")

    spec = folder / "spec.md"
    if not spec.exists():
        problems.append("missing spec.md")
    elif not spec.read_text().strip():
        problems.append("spec.md is empty")

    rtl_files = sorted((folder / "golden" / "rtl").glob("*.*v"))
    if not rtl_files:
        problems.append("no .v or .sv files in golden/rtl/")

    info_file = folder / "design.yaml"
    if not info_file.exists():
        problems.append("missing design.yaml")
        return problems

    info = yaml.safe_load(info_file.read_text())
    if info.get("name") != folder.name:
        problems.append(f"design.yaml name '{info.get('name')}' does not match folder name")

    modules = [m for f in rtl_files for m in module_names(f)]
    if rtl_files and info.get("top_module") not in modules:
        problems.append(f"top_module '{info.get('top_module')}' not found in golden/rtl/ (found {modules})")

    golden_mutant_files = sorted((folder / "golden" / "mutants").glob("*.*v"))
    golden_hashes = set()
    for mutant in golden_mutant_files:
        if info.get("top_module") not in module_names(mutant):
            problems.append(f"mutant {mutant.name} does not define top_module '{info.get('top_module')}'")
        golden_hashes.add(hashlib.sha256(mutant.read_bytes()).hexdigest())

    for fb_mutant in sorted((folder / "feedback_mutants").glob("*.*v")):
        if info.get("top_module") not in module_names(fb_mutant):
            problems.append(f"feedback mutant {fb_mutant.name} does not define top_module '{info.get('top_module')}'")
        if hashlib.sha256(fb_mutant.read_bytes()).hexdigest() in golden_hashes:
            problems.append(f"feedback mutant {fb_mutant.name} duplicates a held-out golden/mutants/ file (train/eval leakage)")

    req_file = folder / "requirements.yaml"
    if req_file.is_file():
        req_data = yaml.safe_load(req_file.read_text()) or {}
        gen_by = req_data.get("generated_by") or (
            req_data.get("metadata", {}).get("generated_by")
            if isinstance(req_data.get("metadata"), dict)
            else None
        )
        if gen_by != "llm":
            problems.append("requirements.yaml missing `generated_by: llm` metadata")
        if not req_data.get("requirements"):
            problems.append("requirements.yaml has empty `requirements` list")

    if not problems:
        load_design(folder)

    return problems


def check():
    folders = sorted(p for p in DESIGNS.glob("*/*") if p.is_dir())
    total = 0
    for folder in folders:
        for problem in check_design(folder):
            print(f"{folder.relative_to(REPO_ROOT)}: {problem}")
            total += 1
    print(f"checked {len(folders)} design(s), found {total} problem(s)")
    return 1 if total else 0


# --------------------------------------------------------------------- decompose


def decompose_cmd(targets: list[str]) -> int:
    import argparse

    from framework.config import load_yaml
    from framework.feedback import decompose_design_requirements

    parser = argparse.ArgumentParser(
        prog="standardize.py decompose"
    )
    parser.add_argument("targets", nargs="+")
    parser.add_argument("--model", required=True)
    parser.add_argument("--force", action="store_true")
    parser.add_argument("--dry-run", action="store_true")
    args = parser.parse_args(targets)

    model = ModelConfig(**load_yaml(args.model))
    folders = [Path(t).resolve() for t in args.targets]

    # Validate all selected designs before making API calls.
    designs = [(folder, load_design(folder)) for folder in folders]

    print(f"Model: {model.model_id}")
    print(f"Selected designs: {len(designs)}")

    for folder, design in designs:
        out_path = folder / "requirements.yaml"

        if out_path.exists() and not args.force:
            print(f"[SKIP] {design.name}: requirements already exist")
            continue

        if args.dry_run:
            print(f"[DRY RUN] Would decompose {design.name}")
            continue

        print(f"Decomposing {design.name} with {model.model_id}...")
        decompose_design_requirements(
            design, model, out_path=out_path
        )
        print(f"[DONE] {out_path.relative_to(REPO_ROOT)}")

    return 0


# --------------------------------------------------------------------- import


def import_verilogeval(source, group, apply):
    designs = {}
    for path in sorted(Path(source).iterdir()):
        match = VERILOGEVAL_FILE.match(path.name)
        if match:
            name, role = clean_name(match.group(1)), match.group(2)
            designs.setdefault(name, {})[role] = path

    for name, files in designs.items():
        target = DESIGNS / group / name

        if "prompt" not in files or "ref" not in files:
            print(f"skip   {name}: needs both a _prompt and a _ref file")
            continue
        if target.exists():
            print(f"skip   {name}: {target.relative_to(REPO_ROOT)} already exists")
            continue

        print(f"import {files['prompt'].name} -> {target.relative_to(REPO_ROOT)}/")
        if not apply:
            continue

        (target / "golden" / "rtl").mkdir(parents=True)
        shutil.copy(files["prompt"], target / "spec.md")
        shutil.copy(files["ref"], target / "golden" / "rtl" / f"{name}.sv")
        if "test" in files:
            (target / "golden" / "tb").mkdir(parents=True)
            shutil.copy(files["test"], target / "golden" / "tb" / f"{name}_tb.sv")

        info = {
            "name": name,
            "top_module": module_names(files["ref"])[0],
            "original_name": files["prompt"].name.removesuffix("_prompt.txt"),
        }
        (target / "design.yaml").write_text(yaml.safe_dump(info, sort_keys=False))

    if not apply:
        print("\nNothing was written. Add --apply to import.")
    return 0


def main():
    args = sys.argv[1:]

    if args == ["check"]:
        return check()

    if args and args[0] == "decompose":
        return decompose_cmd(args[1:])

    if len(args) >= 3 and args[0] == "import-verilogeval":
        return import_verilogeval(
            args[1],
            args[2],
            apply="--apply" in args,
        )

    if args and args[0] == "import-fixme":
        if len(args) < 4 or "--manifest" not in args:
            print(
                "Usage: import-fixme <source> "
                "--manifest <manifest_path> [--apply]"
            )
            return 2

        manifest_idx = args.index("--manifest")

        if manifest_idx + 1 >= len(args):
            print("Error: Missing manifest path.")
            return 2

        return import_fixme(
            source=args[1],
            manifest=args[manifest_idx + 1],
            apply="--apply" in args,
        )

    print(__doc__)
    return 2


def import_fixme(source, manifest, apply=False):
    """Import selected FIXME TBGen designs into the standard layout."""
    source = Path(source).expanduser().resolve()
    manifest = Path(manifest).resolve()

    if not source.is_dir():
        raise SystemExit(f"FIXME source not found: {source}")

    if not manifest.is_file():
        raise SystemExit(f"Manifest not found: {manifest}")

    selection = yaml.safe_load(manifest.read_text())

    planned = []
    skipped = []
    errors = []
    seen = set()

    for level in ("L1", "L2", "L3"):
        for original_name in selection.get(level, []):
            name = clean_name(original_name)
            src = source / level / "Text" / original_name
            target = DESIGNS / "fixme" / name

            if name in seen:
                errors.append(f"{name}: Duplicate normalized name")
                continue

            seen.add(name)

            if not src.is_dir():
                errors.append(f"{original_name}: Source not found")
                continue

            spec_files = sorted(src.glob("*_spec.txt"))
            rtl_files = sorted(
                p for p in src.iterdir()
                if p.is_file()
                and p.suffix.lower() in {".v", ".sv"}
            )

            if len(spec_files) != 1:
                errors.append(
                    f"{original_name}: Expected exactly one spec"
                )
                continue

            if not rtl_files:
                errors.append(f"{original_name}: Missing RTL")
                continue

            modules = [
                module
                for rtl in rtl_files
                for module in module_names(rtl)
            ]

            if original_name in modules:
                top_module = original_name
            elif len(modules) == 1:
                top_module = modules[0]
            else:
                errors.append(
                    f"{original_name}: Ambiguous top module: {modules}"
                )
                continue

            if target.exists():
                skipped.append(name)
                print(f"[KEEP]   {level} {name}")
                continue

            metadata = {
                "name": name,
                "top_module": top_module,
                "original_name": original_name,
                "source": "FIXME",
                "task": "TBGen",
                "modality": "Text",
                "difficulty": level,
                "source_path": f"data/TBGen/{level}/Text/{original_name}",
            }

            planned.append({
                "name": name,
                "target": target,
                "spec": spec_files[0],
                "rtl": rtl_files,
                "metadata": metadata,
            })

            print(
                f"[IMPORT] {level} {original_name:25} "
                f"-> {name} (top: {top_module})"
            )

    print("\nIMPORT SUMMARY")
    print(f"Selected: {len(seen)}")
    print(f"New designs: {len(planned)}")
    print(f"Existing designs preserved: {len(skipped)}")
    print(f"Errors: {len(errors)}")

    if errors:
        for error in errors:
            print(f"[ERROR] {error}")

        raise SystemExit("Import cancelled due to validation errors.")

    if not apply:
        print("\nDry run only. Use --apply to import.")
        return

    for item in planned:
        target = item["target"]

        rtl_dir = target / "golden" / "rtl"
        tb_dir = target / "golden" / "tb"
        mutants_dir = target / "golden" / "mutants"

        rtl_dir.mkdir(parents=True, exist_ok=False)
        tb_dir.mkdir(parents=True, exist_ok=True)
        mutants_dir.mkdir(parents=True, exist_ok=True)

        shutil.copy2(item["spec"], target / "spec.md")

        for rtl in item["rtl"]:
            shutil.copy2(rtl, rtl_dir / rtl.name)

        (target / "design.yaml").write_text(
            yaml.safe_dump(
                item["metadata"],
                sort_keys=False,
            )
        )

        print(f"[DONE] {item['name']}")

    print(f"\nSuccessfully imported {len(planned)} designs.")



if __name__ == "__main__":
    sys.exit(main())
