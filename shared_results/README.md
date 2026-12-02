# Preliminary E1-E4 Experimental Evidence

## Purpose

This branch shares the original experimental logs and
selected analysis artifacts for collaborative investigation.

It does not merge or modify the improved framework.

Original generation framework commit:

    6f57b7f945a9692b7da71a9fe8a33009765d30c5

## Experiments

- E1: Monolithic generation and repair
- E2: Requirement-group feedback
- E3: Requirement-group and code-coverage feedback
- E4: Requirement-group, code-coverage, and functional
  coverage feedback

30 designs per configuration, one seed per design.
120 original trials in total.

## Inspecting feedback behavior

Within each experiment directory, inspect:

    <design>__seed0/iterations/
    <design>__seed0/final/
    <design>__seed0/run.json

The saved iteration files include:

- checks.json
- llm_calls.json
- testbench.sv
- feedback.md
- compile.log
- sim.log
- validity_fix_* subdirectories

File availability varies with the execution stage.

## Main preliminary observations

- Compilation: 118/120 (98.33%)
- Golden RTL acceptance: 23/120 (19.17%)
- Adjudicated false-positive rate: 90/113 (79.65%)
- Seven trials unavailable for false-positive classification
- Primary conclusive mutation score: 48/48 (100%)
- Primary conservative detection yield: 48/50 (96%)
- End-to-end primary detection yield: 48/300 (16%)

Mutation scores are conditional on golden acceptance.

No localized requirement repairs were observed in the
saved original E2-E4 repair artifacts.

Validity repair and the shared repair budget are important
candidate explanations for limited localized feedback exposure.

## Analysis files

Repair and feedback analysis:

    runs/repair_audit/
    runs/coverage_reliability_audit/

Latest adjudicated results:

    shared_results/results/
    shared_results/tables/

Use table 25 for current false-positive results.

## Important limitations

The original generation runs used the historical framework.

The latest preliminary mutation results were evaluated
offline using the subsequently imported reference testbenches
and evaluation mutants.

The reference dataset has not been finalized.

The latest evaluator corrections and imported dataset are
not included as implementation changes on this branch.

This branch is intended for log inspection, not standalone
reproduction of the corrected evaluation.

Simulation binaries and temporary probe directories are
intentionally excluded.

Original local artifacts remain preserved.

No new experiments were run to prepare this branch.
