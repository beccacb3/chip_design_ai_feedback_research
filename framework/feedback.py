"""Feedback generation and LLM specification decomposition:
  - `decompose_design_requirements` / `ensure_requirements`: calls the LLM with
    `prompts/decompose_spec.md` to decompose `spec.md` into requirement groups and
    saves them to `designs/<group>/<name>/requirements.yaml` (`generated_by: llm`).
  - `format_feedback`: formats monolithic feedback for E1.
  - `is_requirement_passing` & `format_requirement_feedback`: checks and formats
    localized feedback for a single requirement group `req` in E2-E4.
"""

from dataclasses import asdict
from datetime import datetime, timezone
from pathlib import Path
import re
import shutil
from typing import Callable

import yaml

from framework.llm import call_llm
from framework.models import (
    CheckResult,
    Design,
    FeedbackConfig,
    LLMCall,
    ModelConfig,
    RequirementGroup,
)

REPO_ROOT = Path(__file__).resolve().parent.parent

YAML_BLOCK_RE = re.compile(r"```(?:yaml|yml)?\s*\n(.*?)```", re.DOTALL | re.IGNORECASE)


# --------------------------------------------------------------------- LLM spec decomposition


def _numbered_rtl(design: Design) -> str:
    blocks = []
    for rel_path in design.golden_rtl:
        p = REPO_ROOT / rel_path
        numbered = "\n".join(
            f"{i:4d}: {line}" for i, line in enumerate(p.read_text().splitlines(), start=1)
        )
        blocks.append(f"// File: {p.name}\n{numbered}")
    return "\n\n".join(blocks)

def validate_requirements(
    design: Design,
    reqs: list[RequirementGroup],
) -> None:
    """Validate requirement structure and RTL line references."""

    errors = []
    seen_ids = set()

    if not reqs:
        raise ValueError("No requirement groups generated")

    rtl_files = [
        REPO_ROOT / path for path in design.golden_rtl
    ]

    if len(rtl_files) != 1:
        raise ValueError(
            "RTL line validation currently requires "
            "a single RTL file"
        )

    rtl_lines = rtl_files[0].read_text().splitlines()
    total_lines = len(rtl_lines)

    for req in reqs:
        if not re.fullmatch(r"REQ_[A-Z0-9_]+", req.id):
            errors.append(f"Invalid requirement ID: {req.id}")

        if req.id in seen_ids:
            errors.append(f"Duplicate requirement ID: {req.id}")

        seen_ids.add(req.id)

        if not req.description.strip():
            errors.append(f"{req.id}: Empty description")

        if not req.rtl_lines:
            errors.append(f"{req.id}: No RTL line references")

        for line in req.rtl_lines:
            if not 1 <= line <= total_lines:
                errors.append(
                    f"{req.id}: RTL line {line} out of range "
                    f"(1-{total_lines})"
                )

        if not req.coverpoints:
            errors.append(f"{req.id}: No functional coverpoints")

        for name, expression in req.coverpoints.items():
            if not re.fullmatch(r"[a-z][a-z0-9_]*", name):
                errors.append(
                    f"{req.id}: Invalid coverpoint name {name}"
                )

            if not expression.strip():
                errors.append(
                    f"{req.id}: Empty coverpoint {name}"
                )

    if errors:
        raise ValueError(
            "Requirement validation failed:\n"
            + "\n".join(errors)
        )


def decompose_design_requirements(
    design: Design,
    model: ModelConfig,
    out_path: Path | None = None,
    llm_fn: Callable = call_llm,
    max_retries: int = 2,
) -> tuple[list[RequirementGroup], LLMCall]:
    """Use the LLM to decompose `spec.md` into RequirementGroups and save requirements.yaml."""
    template = (REPO_ROOT / "prompts/decompose_spec.md").read_text()
    spec_text = (REPO_ROOT / design.spec_path).read_text().strip()
    prompt = template.format(
        top_module=design.top_module,
        spec=spec_text,
        numbered_rtl=_numbered_rtl(design),
    )

    messages: list[dict[str, str]] = [{"role": "user", "content": prompt}]
    last_call: LLMCall | None = None
    last_error: str | None = None
    reqs: list[RequirementGroup] = []

    for attempt in range(max_retries + 1):
        if attempt > 0:
            retry_prompt = (
                f"Your previous requirement decomposition had errors:\n{last_error}\n\n"
                "Please fix these errors and output the complete corrected YAML block."
            )
            messages.append({"role": "user", "content": retry_prompt})

        llm_call = llm_fn(model, list(messages), seed=0)
        last_call = llm_call
        messages.append({"role": "assistant", "content": llm_call.response})

        matches = YAML_BLOCK_RE.findall(llm_call.response)
        yaml_text = matches[-1] if matches else llm_call.response
        try:
            parsed = yaml.safe_load(yaml_text)
            if isinstance(parsed, dict):
                raw_reqs = parsed.get("requirements")
            elif isinstance(parsed, list):
                raw_reqs = parsed
            else:
                raise ValueError("Invalid requirement decomposition format; root must be a list or dict with 'requirements'")

            if not isinstance(raw_reqs, list) or not raw_reqs:
                raise ValueError("Requirement decomposition is empty or invalid")

            reqs = [
                RequirementGroup(
                    id=str(r["id"]).strip(),
                    description=str(r["description"]).strip(),
                    rtl_lines=[int(x) for x in r.get("rtl_lines", [])],
                    coverpoints={str(k): str(v) for k, v in (r.get("coverpoints") or {}).items()},
                )
                for r in raw_reqs
            ]
            validate_requirements(design, reqs)
            break
        except Exception as exc:
            last_error = str(exc)
            if attempt == max_retries:
                raise ValueError(
                    f"Requirement decomposition failed after {max_retries + 1} attempts:\n{last_error}"
                ) from exc

    if out_path is None:
        out_path = (REPO_ROOT / design.spec_path).parent / "requirements.yaml"
    payload = {
        "generated_by": "llm",
        "model": model.model_id,
        "timestamp": datetime.now(timezone.utc).isoformat(),
        "requirements": [asdict(r) for r in reqs],
    }
    Path(out_path).write_text(yaml.safe_dump(payload, sort_keys=False))
    design.requirements = reqs
    return reqs, last_call


def ensure_requirements(
    design: Design,
    model: ModelConfig,
    out_path: Path | None = None,
    llm_fn: Callable = call_llm,
) -> LLMCall | None:
    """Ensure `design.requirements` is loaded from `requirements.yaml`, or decompose via LLM if missing."""
    design_req_file = (REPO_ROOT / design.spec_path).parent / "requirements.yaml"
    if design.requirements:
        if out_path and not Path(out_path).is_file() and design_req_file.is_file():
            shutil.copy2(design_req_file, out_path)
        return None
    if design_req_file.is_file():
        data = yaml.safe_load(design_req_file.read_text()) or {}
        design.requirements = [RequirementGroup(**r) for r in data.get("requirements", [])]
        if design.requirements:
            if out_path and not Path(out_path).is_file():
                shutil.copy2(design_req_file, out_path)
            return None

    save_path = Path(out_path) if out_path is not None else design_req_file
    _, call_rec = decompose_design_requirements(design, model, out_path=save_path, llm_fn=llm_fn)
    return call_rec


# --------------------------------------------------------------------- monolithic & per-requirement feedback


def format_feedback(
    results: list[CheckResult],
    cfg: FeedbackConfig,
    iter_dir: Path | None = None,
) -> str:
    """Combine failed CheckResults into `{feedback}` text and optionally save feedback.md."""
    sections = []
    for r in results:
        if not r.passed:
            lines = r.summary.splitlines()[: cfg.max_error_lines]
            sections.append(f"### {r.name} feedback\n" + "\n".join(lines))

    feedback_text = "\n\n".join(sections)
    if iter_dir is not None:
        Path(iter_dir).mkdir(parents=True, exist_ok=True)
        (Path(iter_dir) / "feedback.md").write_text(feedback_text + ("\n" if feedback_text else ""))
    return feedback_text


def is_requirement_passing(results: list[CheckResult], req_id: str) -> bool:
    """Return True if `req_id` passed every check in `results`."""
    by_name = {r.name: r for r in results}
    if "compile" in by_name and not by_name["compile"].passed:
        return False

    if "requirement_groups" in by_name:
        g = by_name["requirement_groups"].details.get("groups", {}).get(req_id, {})
        if not g.get("passed", False):
            return False

    if "req_code_coverage" in by_name:
        g = by_name["req_code_coverage"].details.get("per_requirement_group", {}).get(req_id, {})
        if float(g.get("coverage_score", 0.0)) < 1.0:
            return False

    if "req_functional_coverage" in by_name:
        g = by_name["req_functional_coverage"].details.get("per_requirement_group", {}).get(req_id, {})
        if float(g.get("functional_coverage_score", 0.0)) < 1.0:
            return False

    if "req_mutation_testing" in by_name:
        details = by_name["req_mutation_testing"].details
        if details.get("available"):
            g = details.get("per_requirement_group", {}).get(req_id, {})
            if g.get("mutants_total", 0) > 0 and g.get("mutants_survived", 0) > 0:
                return False

    return True


def format_requirement_feedback(
    results: list[CheckResult],
    req: RequirementGroup,
    cfg: FeedbackConfig,
    req_dir: Path | None = None,
) -> str:
    """Build localized feedback specifically for one requirement group `req` (used in E2-E4)."""
    by_name = {r.name: r for r in results}
    lines = [
        f"### Requirement Group `[{req.id}]`",
        f"Requirement: {req.description}",
    ]

    if "simulate" in by_name and not by_name["simulate"].passed:
        sim_out = by_name["simulate"].details.get("stdout", "")
        sim_lines = sim_out.splitlines()[: cfg.max_error_lines]
        lines.append("Simulation output:\n" + "\n".join(f"  {ln}" for ln in sim_lines))

    if "requirement_groups" in by_name:
        g = by_name["requirement_groups"].details.get("groups", {}).get(req.id, {})
        status = "PASS" if g.get("passed") else ("FAIL" if g.get("assertion_failures") else "NOT EXERCISED")
        lines.append(f"- Group simulation status: {status}")
        if g.get("assertion_failures"):
            lines.append(f"- Assertion failures for [{req.id}]: {g['assertion_failures']}")

    if "req_code_coverage" in by_name:
        g = by_name["req_code_coverage"].details.get("per_requirement_group", {}).get(req.id, {})
        lines.append(
            f"- Requirement RTL code coverage: {g.get('coverage_score', 0.0):.0%} "
            f"(covered lines: {g.get('covered_lines', [])}, uncovered lines: {g.get('uncovered_lines', [])})"
        )

    if "req_functional_coverage" in by_name:
        g = by_name["req_functional_coverage"].details.get("per_requirement_group", {}).get(req.id, {})
        lines.append(
            f"- Requirement functional coverage: {g.get('functional_coverage_score', 0.0):.0%} "
            f"(hit scenarios: {g.get('hit_coverpoints', [])}, missed scenarios: {g.get('missed_coverpoints', [])})"
        )

    if "req_mutation_testing" in by_name:
        details = by_name["req_mutation_testing"].details
        g = details.get("per_requirement_group", {}).get(req.id, {})
        if details.get("available") and g.get("mutants_total", 0) > 0:
            lines.append(
                f"- Requirement mutation testing: {g.get('mutants_killed', 0)}/{g.get('mutants_total', 0)} "
                f"faulty RTL variants caught ({g.get('mutation_score', 0.0):.0%})"
                + (
                    f" -- {g['mutants_survived']} faulty variant(s) affecting [{req.id}] survived; "
                    f"strengthen output/state assertions and edge-case checks for [{req.id}]."
                    if g.get("mutants_survived", 0) > 0
                    else ""
                )
            )

    lines.append(
        f"\nUpdate the testbench to thoroughly test and verify `[{req.id}]` while keeping all other passing requirement groups intact."
    )
    feedback_text = "\n".join(lines)
    if req_dir is not None:
        Path(req_dir).mkdir(parents=True, exist_ok=True)
        (Path(req_dir) / "feedback.md").write_text(feedback_text + "\n")
    return feedback_text


def format_requirement_groups(design: Design) -> str:
    """Format decomposed requirement groups for E2-E4 generation prompts."""
    if not design.requirements:
        return ""
    lines = [
        "\n\n## Decomposed Requirement Groups",
        "Tag each test case and `$fatal` message with its requirement group ID in brackets (e.g. `[REQ_ID]`):",
    ]
    for req in design.requirements:
        cps = ", ".join(req.coverpoints.keys())
        lines.append(f"- **`[{req.id}]`**: {req.description} (scenarios: {cps})")
    return "\n".join(lines)



def _dut_interface_context(design):
    """Extract module interfaces without internal subroutine ports."""
    declarations = []

    for source in design.golden_rtl:
        rtl = (REPO_ROOT / source).read_text()

        rtl = re.sub(r"/\*.*?\*/", "", rtl, flags=re.S)
        rtl = re.sub(r"//[^\n]*", "", rtl)

        for module in re.finditer(
            r"\bmodule\s+[^;]+;", rtl, flags=re.S
        ):
            header = module.group(0)
            end = rtl.find("endmodule", module.end())
            body = rtl[
                module.end():end if end >= 0 else len(rtl)
            ]

            # Exclude internal function and task declarations.
            body = re.sub(
                r"\bfunction\b.*?\bendfunction\b",
                "",
                body,
                flags=re.S,
            )
            body = re.sub(
                r"\btask\b.*?\bendtask\b",
                "",
                body,
                flags=re.S,
            )

            extra = re.findall(
                r"(?m)^[ \t]*(?:input|output|inout|parameter)"
                r"\b[^;]*;",
                body,
            )

            declarations.append(
                "\n".join([header] + extra)
            )

    if not declarations:
        raise ValueError(
            f"No DUT declarations found for {design.name}"
        )

    return (
        "\n\n## Actual DUT interface\n"
        "These declarations are extracted from the original RTL. "
        "Use them only for interface compatibility. "
        "The specification remains the source of expected behavior. "
        "Do not redefine or include the DUT implementation.\n\n"
        + "\n\n".join(declarations)
    )


def build_generate_prompt(design: Design, cfg: FeedbackConfig) -> str:
    """Fill `generate_prompt` with `{top_module}` and `{spec}` (plus requirement groups in E2-E4)."""
    template = (REPO_ROOT / cfg.generate_prompt).read_text()
    spec_text = (REPO_ROOT / design.spec_path).read_text().strip()
    if cfg.decompose_requirements:
        spec_text += format_requirement_groups(design)
    return (template.format(top_module=design.top_module, spec=spec_text)) + _dut_interface_context(design)


def build_requirement_generate_prompt(
    design: Design,
    req: RequirementGroup,
    cfg: FeedbackConfig,
) -> str:
    """Build a focused generation prompt for a single standalone requirement testbench file."""
    template = (REPO_ROOT / cfg.generate_prompt).read_text()
    spec_text = (REPO_ROOT / design.spec_path).read_text().strip()
    mod_name = f"tb_{re.sub(r'[^A-Za-z0-9_]', '_', req.id)}"
    cps = ", ".join(req.coverpoints.keys())
    focus = (
        f"\n\n## Target Requirement Group (Standalone Testbench)\n"
        f"Focus THIS testbench exclusively on verifying **`[{req.id}]`**:\n"
        f"- Description: {req.description}\n"
        f"- Scenarios to cover: {cps}\n"
        f"- Name the testbench module `{mod_name}` (with no module ports).\n"
        f"- Tag every `$fatal` failure message with `FAIL: [{req.id}]` (e.g. `$fatal(1, \"FAIL: [{req.id}] <reason>\");`).\n"
        f"- End with `$display(\"PASS: [{req.id}]\"); $finish;` when all checks for `{req.id}` pass."
    )
    return (template.format(top_module=design.top_module, spec=spec_text + focus)) + _dut_interface_context(design)


def combine_requirement_testbenches(
    design: Design,
    req_tbs: dict[str, str],
) -> str:
    """Deterministically combine per-requirement standalone testbenches into one testbench.sv.

    - If there is only a single testbench, returns it unchanged.
    - If there are multiple per-requirement testbenches, wraps each as an isolated sub-module
      with its own DUT instance and appends a deterministic top-level runner module.
    """
    if not req_tbs:
        return ""
    if len(req_tbs) == 1:
        return next(iter(req_tbs.values()))

    submodules: list[str] = []
    instances: list[tuple[str, str]] = []
    mod_decl_re = re.compile(r"\bmodule\s+[A-Za-z_]\w*(?:\s*\(\s*\))?\s*;")
    timescale_re = re.compile(r"(?m)^\s*`timescale\b[^\n]*\n?")
    finish_re = re.compile(r"\$finish\s*(?:\([^)]*\))?\s*;")
    fatal_re = re.compile(r"(\$fatal(?:\s*\([^;]*\))?\s*;)")

    for req_id, raw_code in req_tbs.items():
        safe_id = re.sub(r"[^A-Za-z0-9_]", "_", req_id)
        mod_name = f"tb_{safe_id}"
        inst_name = f"u_{safe_id}"

        code = timescale_re.sub("", raw_code).strip()
        if mod_decl_re.search(code):
            code = mod_decl_re.sub(
                f"module {mod_name};\n    reg __req_done = 1'b0;",
                code,
                count=1,
            )
        else:
            # Fallback if a fragment lacked a module header
            code = f"module {mod_name};\n    reg __req_done = 1'b0;\n{code}\nendmodule"

        code = finish_re.sub("begin __req_done = 1'b1; wait (!__req_done); end", code)
        code = fatal_re.sub(r"begin if (!__req_done) \1 end", code)

        # Ensure sub-module signals completion even if the LLM omitted $finish
        if "__req_done = 1'b1;" not in code:
            code = re.sub(
                r"\bendmodule\b",
                "    initial begin #1; __req_done = 1'b1; end\nendmodule",
                code,
                count=1,
            )

        if "`default_nettype" in code:
            code += "\n`default_nettype wire"

        submodules.append(f"// ===== Requirement Group: {req_id} =====\n{code}")
        instances.append((mod_name, inst_name))

    top_tb_name = f"{re.sub(r'[^A-Za-z0-9_]', '_', design.name)}_combined_tb"
    inst_lines = "\n".join(f"    {m} {u}();" for m, u in instances)
    wait_cond = " && ".join(f"{u}.__req_done" for _, u in instances)

    runner = (
        f"// ===== Combined Top-Level Runner =====\n"
        f"module {top_tb_name};\n"
        f"{inst_lines}\n\n"
        f"    initial begin\n"
        f"        wait ({wait_cond});\n"
        f"        $display(\"ALL TESTS PASSED\");\n"
        f"        $finish;\n"
        f"    end\n"
        f"endmodule\n"
    )

    return "`timescale 1ns/1ps\n\n" + "\n\n".join(submodules) + "\n\n" + runner


def build_repair_prompts(
    tb_code: str,
    feedback_text: str,
    cfg: FeedbackConfig,
) -> tuple[str | None, str]:
    """Return (root_cause_prompt_or_None, fix_prompt) filled with `{feedback}` and `{testbench}`."""
    root_cause = None
    if cfg.root_cause_prompt:
        rc_template = (REPO_ROOT / cfg.root_cause_prompt).read_text()
        root_cause = rc_template.format(feedback=feedback_text, testbench=tb_code)

    fix_template = (REPO_ROOT / cfg.fix_prompt).read_text()
    if "{feedback}" in fix_template or "{testbench}" in fix_template:
        fix = fix_template.format(feedback=feedback_text, testbench=tb_code)
    else:
        fix = fix_template
    return root_cause, fix
