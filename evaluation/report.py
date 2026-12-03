"""Comparison report: aggregates summary.json across runs/ into a Markdown table
covering Section 4.1.1 - 4.1.7 of the Research Ideation Report.

Entry point for `make report`:
    python3 -m evaluation.report [runs/]
"""

import json
from pathlib import Path
import sys


def _fmt(value, spec):
    return "N/A" if value is None else format(value, spec)


def build_report(runs_root: Path, exclude_substrings: list[str] | None = None) -> str:
    """Read summary.json from every run folder under runs_root and return a Markdown table.

    Optional `exclude_substrings` omits experiments whose name contains any listed substring
    (e.g. `["e5"]` to produce a baseline E1-E4 report without optional E5 experiments).
    """
    excludes = [s.lower() for s in (exclude_substrings or []) if s]
    summaries = []
    for p in sorted(Path(runs_root).glob("*/*/summary.json")):
        data = json.loads(p.read_text())
        if isinstance(data, dict) and "experiment" in data:
            exp_name = str(data["experiment"]).lower()
            if any(ex in exp_name for ex in excludes):
                continue
            summaries.append(data)
    if not summaries:
        return "No runs found in runs/."

    header = (
        "| Experiment | Model | Trials | Golden Accept (4.1.3) | False Positive (n) | Mutation Kill (4.1.2; n) | "
        "Code Cov (4.1.5) | Req Group Cov (4.1.6) | Func Cov (4.1.7) | Missed vs Golden (4.1.1; n) | "
        "Avg Turns | LLM Calls | Tokens | Cost ($) | Sim Time (s) |\n"
        "| :--- | :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |"
    )
    rows = []
    for s in summaries:
        rows.append(
            f"| {s['experiment']} | {s['model']} | {s['num_trials']} | "
            f"{s['golden_rtl_acceptance_rate']:.0%} | {_fmt(s.get('false_positive_rate'), '.0%')} (n={s.get('false_positive_trials', '?')}) | {_fmt(s.get('avg_mutation_score'), '.0%')} (n={s.get('mutation_trials', '?')}) | "
            f"{_fmt(s.get('avg_code_coverage'), '.0%')} (n={s.get('code_coverage_trials', '?')}) | {_fmt(s.get('avg_req_group_coverage'), '.0%')} (n={s.get('req_group_coverage_trials', '?')}) | "
            f"{_fmt(s.get('avg_functional_coverage'), '.0%')} (n={s.get('functional_coverage_trials', '?')}) | {_fmt(s.get('avg_missed_scenarios_vs_golden'), '.2f')} (n={s.get('reference_comparison_trials', '?')}) | "
            f"{s['avg_turns']:.2f} | {s['total_llm_calls']} | {s['total_tokens']} | "
            f"${s['total_cost_usd']:.4f} | {s['total_sim_wall_time_s']:.2f} |"
        )
    return "\n".join([header, *rows])


def main():
    args = sys.argv[1:]
    runs_dir = Path("runs")
    excludes: list[str] = []
    i = 0
    while i < len(args):
        if args[i] == "--exclude" and i + 1 < len(args):
            excludes.append(args[i + 1])
            i += 2
        elif not args[i].startswith("--"):
            runs_dir = Path(args[i])
            i += 1
        else:
            raise SystemExit(f"Unknown option: {args[i]}")
    print(build_report(runs_dir, exclude_substrings=excludes))
    return 0


if __name__ == "__main__":
    sys.exit(main())