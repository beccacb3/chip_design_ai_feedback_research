# Implementation Correctness Assessment

Status: preliminary, pending team dataset freeze.

## Original experiments

- 120 original LLM trials preserved.
- Four experimental configurations, E1-E4.
- 118 compiled testbenches.
- 23 golden RTL accepted testbenches.
- 95 compiled testbenches rejected by golden RTL evaluation.

## False-positive evaluation

The original classifier recognized explicit FAIL markers.
Subsequent offline review identified additional requirement-tagged
functional mismatch messages.

Six previously unavailable classifications were adjudicated
as explicit functional rejections after reviewing their final
simulation messages and conditional assertion source contexts.

The previous 84/107 estimate becomes 90/113.

Five timeout-related failures and two missing simulation logs
remain unavailable for this specific metric.

The adjudication is an operational classification of explicit
golden RTL rejection. It does not prove the root cause of every
testbench failure or independently establish specification fidelity.

Automated classifier predictions are retained separately.
The six adjudications are not presented as automated classifier
outputs.

## Regression test discrepancy

The original final evaluation unit test expected a positive
false-positive classification without providing explicit failure
evidence. The improved test supplies explicit mismatch output.

The original test expectation is inconsistent with the
evidence-sensitive classification policy.

## Functional coverage

A controlled dffr_async comparison produced:

- Original framework, original reference: 60%.
- Original framework, improved reference: 100%.
- Improved framework, original reference: 60%.
- Improved framework, improved reference: 100%.

This supports a reference scenario limitation for this design,
rather than a framework-dependent coverage discrepancy.

It does not establish semantic correctness of every coverage probe.

## Coverage cache

The original framework did not use the improved disk-cache mechanism.
The improved framework's exact cache invalidation regression passed.

## Simulation isolation

Historical source screening found limited waveform file-writing
activity and no identified file-reading statements.

This reduces the observed risk of shared-file interference but
does not constitute proof of complete simulation isolation.

## Feedback effectiveness

No localized feedback repairs were observed in the original E2-E4
experiments. Validity failures prevented progression to those stages.

The experiments therefore characterize the behavior of the
implemented end-to-end workflows, not the isolated causal effect
of localized coverage feedback.

## Mutation evaluation

Primary reference-detected mutants:
48/48 conclusive kills, 48/50 conservative detection yield.

All evaluated mutants:
48/51 conclusive kills, 48/53 conservative detection yield.

These are conditional on golden RTL acceptance.

## Remaining limitations

- Dataset freeze requires team confirmation.
- One model and one seed per design/configuration.
- Mutation pools differ across accepted designs.
- Coverage metrics are conditional and do not establish semantic fidelity.
- Eleven API ledger calls remain unattributed to saved trial records.
- Automated classifier limitations remain documented.
- The original experiments do not isolate the effect of localized feedback.
- Improved framework experiments require a separate controlled protocol.

## Rerun decision

No full rerun of the original 120 LLM experiments is currently
justified by the investigated issues.

This is a provisional research decision, not proof that every
framework component is defect-free.
