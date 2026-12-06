"""Offline validation and bounded, logged requirement preprocessing."""
import argparse
import json
import re
from dataclasses import asdict, replace
from datetime import datetime, timezone
from pathlib import Path
from tempfile import TemporaryDirectory
from uuid import uuid4
import yaml
from designs.standardize import load_design
from framework.config import load_yaml, load_experiment
from framework.feedback import validate_requirements, _numbered_rtl, YAML_BLOCK_RE
from framework.llm import call_llm
from framework.models import ModelConfig, RequirementGroup
from evaluation.testbench import _prepare_probes
from evaluation.simulation import compile_verilog

ROOT = Path(__file__).resolve().parent.parent

def parse(text):
    blocks = YAML_BLOCK_RE.findall(text)
    data = yaml.safe_load(blocks[-1] if blocks else text)
    rows = data.get('requirements') if isinstance(data, dict) else None
    if not isinstance(rows, list) or not rows:
        raise ValueError('Expected nonempty requirements list')
    for r in rows:
        if not isinstance(r, dict) or not isinstance(r.get('id'), str) or not isinstance(r.get('description'), str) or not isinstance(r.get('rtl_lines'), list) or not all(type(n) is int for n in r['rtl_lines']) or not isinstance(r.get('coverpoints'), dict) or not all(isinstance(k,str) and isinstance(v,str) for k,v in r['coverpoints'].items()):
            raise ValueError('Invalid requirement fields; quote all coverpoint expressions')
    for r in rows:
        normalized = {}
        for name, expr in r['coverpoints'].items():
            key = name.lower()
            if key in normalized:
                raise ValueError(
                    f"Coverpoint name collision in {r['id']}: {name}"
                )
            normalized[key] = expr
        r['coverpoints'] = normalized
    return [RequirementGroup(**r) for r in rows]

def lint(reqs):
    errors = []
    for r in reqs:
        seen = set()
        for name, expr in r.coverpoints.items():
            e = re.sub(r'\s+', '', expr)
            while e.startswith('(') and e.endswith(')') and '(' not in e[1:-1] and ')' not in e[1:-1]:
                e = e[1:-1]
            reason = None
            if "''" in e:
                reason = 'invalid empty Verilog literal; compare against a meaningful numeric value'
            elif re.fullmatch(r'[A-Za-z_]\w*', e):
                reason = 'bare signal; use explicit comparison (including for single-bit signals)'
            elif re.fullmatch(r"(?:\d+|(?:\d+)?'[sS]?[bBoOdDhH][0-9a-fA-F_xXzZ?]+|'[01xXzZ])", e):
                reason = 'constant expression'
            elif re.search(r"(?:&&|\|\|)(?:1'b[01]|[01])(?:$|\))|^(?:1'b[01]|[01])(?:&&|\|\|)", e):
                reason = 'redundant or constant logical operand'
            elif re.fullmatch(r'([A-Za-z_]\w*)(?:===|==|!==|!=)\1', e):
                reason = 'self comparison'
            elif e in seen:
                reason = 'duplicate expression within requirement'
            elif re.search(r'[$;`\n\r]|//|/\*|\*/|"', re.sub(r'(?<![\w$])\$signed(?=\s*\()', 'signed', expr)):
                reason = 'unsupported or unsafe expression syntax'
            if reason:
                errors.append(f'{r.id}/{name}: {reason}: {expr}')
            seen.add(e)
    return errors

def supported_rtl_statements(design, sim):
    """Discover supported mappings using the actual instrumentation."""
    with TemporaryDirectory() as tmp:
        work = Path(tmp)
        sources, probes = _prepare_probes(
            replace(design, requirements=[]), work
        )
        ok, diag = compile_verilog(
            sources, work / "probe.out",
            args=[*sim.args, "-s", design.top_module]
        )
        if not ok:
            raise ValueError(
                "Instrumented RTL compilation failed:\n" + diag
            )
        if not probes:
            raise ValueError("No supported RTL statements found")
        return list(probes.values())


def validate(design, reqs, sim):
    validate_requirements(design, reqs)
    errors = lint(reqs)
    with TemporaryDirectory() as tmp:
        work = Path(tmp)
        sources, probes = _prepare_probes(replace(design, requirements=reqs), work)
        expected = {n for r in reqs for n in r.rtl_lines}
        mapped = {int(tag.rsplit(':',1)[1]) for tag in probes}
        if expected - mapped:
            errors.append(f'Unsupported RTL lines: {sorted(expected-mapped)}')
        if not errors:
            ok, diag = compile_verilog(sources, work/'probe.out', args=[*sim.args, '-s', design.top_module])
            if not ok:
                errors.append(diag)
                errors.append("Generated functional coverpoint expressions:")
                for req in reqs:
                    for name, expr in req.coverpoints.items():
                        errors.append(f"{req.id}/{name}: {expr}")
                for source in sources:
                    numbered = "\n".join(
                        f"{n}: {line}"
                        for n, line in enumerate(
                            source.read_text().splitlines(), 1
                        )
                    )
                    errors.append(
                        f"Instrumented RTL {source.name}:\n{numbered}"
                    )
    if errors:
        raise ValueError('\n'.join(errors))

def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('targets', nargs='+')
    p.add_argument('--model')
    p.add_argument('--check-only', action='store_true')
    p.add_argument('--force', action='store_true')
    p.add_argument('--repair-existing', action='store_true')
    a = p.parse_args()
    if not a.check_only and not a.model:
        p.error('--model is required for generation')
    if a.repair_existing and not a.force:
        p.error('--repair-existing requires --force')
    sim = load_experiment('configs/experiments/r1_single_file/e1_monolithic.yaml').simulation
    model = None if a.check_only else ModelConfig(**load_yaml(a.model))
    failures = 0
    for target in a.targets:
        folder = Path(target).resolve()
        design = load_design(folder)
        dest = folder/'requirements.yaml'
        if a.check_only:
            try:
                validate(design, design.requirements, sim)
                print(f'[PASS] {design.name}')
            except ValueError as exc:
                print(f'[FAIL] {design.name}: {exc}'); failures += 1
            continue
        if dest.exists() and not a.force:
            print(f'[SKIP] {design.name}: existing file'); continue
        log = ROOT/'runs'/'decomposition_attempts'/design.name/uuid4().hex
        log.mkdir(parents=True)
        base = (ROOT/'prompts/decompose_spec.md').read_text().format(top_module=design.top_module, spec=(ROOT/design.spec_path).read_text(), numbered_rtl=_numbered_rtl(design))
        base += '\nUse explicit comparisons even for single-bit signals. Do not use bare signals or redundant constant operands. Scenario names must not claim temporal events that the expression cannot detect.\n'
        try:
            supported = supported_rtl_statements(design, sim)
        except ValueError as exc:
            print(f"[FAIL] {design.name}: {exc}")
            failures += 1
            continue

        base += (
            "\n## Authoritative supported RTL mappings\n"
            "Use ONLY the line numbers listed below for rtl_lines. "
            "Map each requirement to relevant supported statements. "
            "Do not omit a specified behavior merely because its "
            "direct implementation line is unsupported. "
            "Do not invent unrelated mappings.\n"
            + "\n".join(supported)
            + "\n"
        )

        previous = None
        if a.repair_existing:
            previous = dest.read_text()
            (log/'original.yaml').write_text(previous)
            try:
                validate(design, design.requirements, sim)
            except ValueError as exc:
                error = str(exc)
            else:
                print(f'[PASS] {design.name}: existing requirements already pass automated checks'); continue
        for i in range(1, 3 if a.repair_existing else 4):
            prompt = base if previous is None else base+'\nRepair the following candidate using these validation errors. Return the entire corrected YAML.\nErrors:\n'+error+'\nCandidate:\n'+previous
            (log/f'{i}_prompt.txt').write_text(prompt)
            call = call_llm(model, prompt, seed=0)
            (log/f'{i}_call.json').write_text(json.dumps(asdict(call), indent=2))
            previous = call.response
            try:
                reqs = parse(previous)
                validate(design, reqs, sim)
            except (ValueError, TypeError, yaml.YAMLError) as exc:
                error = str(exc)
                (log/f'{i}_errors.txt').write_text(error)
                print(f'[REJECT] {design.name} attempt {i}: {error}')
                continue
            payload = dict(generated_by='llm', model=model.model_id, timestamp=datetime.now(timezone.utc).isoformat(), requirements=[asdict(r) for r in reqs])
            tmp = dest.with_suffix('.yaml.tmp')
            tmp.write_text(yaml.safe_dump(payload, sort_keys=False)); tmp.replace(dest)
            print(f'[PASS] {design.name}: saved; manual review required. Logs: {log}')
            break
        else:
            failures += 1
            print(f'[FAIL] {design.name}: retry limit reached; existing file unchanged. Logs: {log}')
    return int(bool(failures))

if __name__ == '__main__':
    raise SystemExit(main())
