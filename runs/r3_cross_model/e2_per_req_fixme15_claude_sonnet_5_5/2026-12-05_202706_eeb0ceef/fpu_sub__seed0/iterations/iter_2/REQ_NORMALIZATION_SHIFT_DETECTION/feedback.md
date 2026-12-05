### Requirement Group `[REQ_NORMALIZATION_SHIFT_DETECTION]`
Requirement: The module uses a combinational casex block to determine the number of
leading zeros in the subtraction result diff, which indicates the amount
by which the result must be shifted left for normalization. The shift
amount is stored in diff_shift. This detection is performed continuously
whenever diff changes.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme15_claude_sonnet_5_5/2026-12-05_202706_eeb0ceef/fpu_sub__seed0/iterations/iter_1/req_tbs/tb_REQ_NORMALIZATION_SHIFT_DETECTION.sv:43: FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] result not normalized (2.0-1.0) 40000000000000
       Time: 360000 Scope: tb_REQ_NORMALIZATION_SHIFT_DETECTION
