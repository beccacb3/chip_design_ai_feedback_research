# Production Runtime Validation

Date: November 30, 2026

## Results

- Production mutation evaluation: 4/4 existing mutants killed.
- No invalid or inconclusive mutants.
- MixColumns functional coverage controls:
  - No DUT instantiated: 0/29.
  - Restricted stimulus: 7/29.
  - Expanded stimulus: 29/29.
- Explicit-top MixColumns controls: 3/3 passed.
- Generated testbench structural audit: 57/57 files passed.
- Automatic versus explicit elaboration comparison:
  - 13/13 exact observation matches.
  - 5 successful simulations under both policies.
  - 8 unsuccessful simulations under both policies.
- Signed-comparison instrumentation: 3/3 controls passed.

## Identified limitation

Automatic Icarus Verilog top-level elaboration produced two
unexpected RTL statement hits in the no-DUT MixColumns control.
Explicit testbench top selection eliminated these hits without
changing the restricted or expanded control results.

The original coverage_controls.json intentionally preserves
the failed negative control.

## Experimental decision

Retain the frozen experimental framework across all four
conditions. No observed differences were found in the 13
completed final testbenches examined.

Audit remaining experimental testbenches and coverage feedback
after generation completes. Reassess affected trials if
material differences are discovered.

## Validation scope

These are targeted runtime controls, not exhaustive validation
of instrumentation correctness or coverpoint reachability.

Structural inspection does not establish semantic correctness.
Matching simulation failure statuses does not establish
identical failure causes.

No production framework changes or additional LLM API calls
were made during these runtime checks.
