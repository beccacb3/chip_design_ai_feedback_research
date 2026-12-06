# Final consolidated experimental results

This directory consolidates 735 saved experimental trials across
four LLMs and 28 configurations.

## Analysis populations

- Full available benchmark: 30 designs for Flash, Pro and GPT-4o-mini;
  15 designs for Claude.
- Matched subset: the same 15 designs across all four models.

Use the matched subset for direct cross-model comparisons.

## Mutation evaluation

The benchmark contains 86 held-out mutants, of which 75 were
detected by the reference testbenches. The remaining 11 are
reported separately and are not assumed to be equivalent.

Conditional mutation score:
    killed / (killed + survived)

Conservative detection yield:
    killed / all evaluated primary mutants

End-to-end detection yield:
    killed / all eligible primary benchmark mutants

Invalid, inconclusive and unevaluated outcomes remain distinct.

The strict sensitivity analysis excludes adjudicated bounded
timeout kills whose exact timing bounds are not independently
established by the specification.

## Golden RTL evaluation

Explicit golden RTL rejection is not independent proof of
specification violation. Unavailable classifications are not
treated as successful tests or explicit behavioral rejections.

## Limitations

Generation budgets differ between single-file and modular
configurations. Comparisons therefore evaluate complete
workflows, not the isolated causal effect of decomposition.

Experiments use one seed per design and configuration.
Coverage does not establish behavioral correctness.

Recorded generation costs are not reconciled billing totals.

For 136 Flash mutation records, source hashes were calculated
during consolidation because the saved adjudicated records did
not contain a previously recorded source hash.

No new simulations or LLM calls were performed.
Original experimental artifacts were not modified.


## Relationship to the original experiment runs

The original generation runs and their evaluation outputs
remain unchanged in the R1, R2 and R3 directories.

This directory reports a separate standardized final
evaluation of the same 735 generated testbenches across
28 configurations and four models.

Repository snapshot used for this analysis submission:
`66482c51a135fd9efdb0cebb3157a38f45c023ff`.

The independent reevaluation used evaluator commit
`4da102ccfca36d9f43083c9cd6a93a353efac519`,
Icarus Verilog, SystemVerilog mode (`-g2012`),
a 10-second simulation timeout, and isolated simulation
working directories.

Differences from the original evaluation include
compilation outcomes, golden RTL acceptance, and
classification of ambiguous simulation and mutation
outcomes.

The original results remain documented in
[experiment_results.md](../../docs/experiment_results.md).

## Files

| File | Purpose |
| --- | --- |
| full_benchmark_results.csv | All 28 configuration summaries |
| matched_15_design_results.csv | Common-design cross-model comparison |
| modular_comparisons.csv | Paired workflow and cost comparisons |
| high_coverage_weak_detection.csv | High coverage with weak fault detection |
| consolidated_trials.csv | Individual standardized trial outcomes |
| consolidated_mutations.csv | Individual adjudicated mutation outcomes |
| reference_eligibility.csv | Reference-based mutant eligibility |
| classification_decisions.json | Cross-model classification decisions |
| matched_designs.json | Common 15-design subset |
| final_summary.json | Overall analysis statistics |

The full benchmark contains 86 held-out mutants, of which
75 were detected by the reference testbenches. The matched
15-design subset contains 43 held-out mutants, of which
37 were reference-detected.

The primary mutation results use the reference-detected
subset. The remaining mutants are reported separately.

Recorded generation cost is approximately $79.43.
This is not equivalent to total API expenditure and has
not been reconciled against the separately documented
$90.78 project spend.

Paths beginning with `local-audit/` or `local-home/`
are sanitized provenance references to the independent
evaluation workspace, not files included in this repository.

This directory is a compact results export, not a
self-contained reproduction package. Original experiment
artifacts are retained in their existing run directories.
Intermediate reevaluation workspaces are not duplicated here.
