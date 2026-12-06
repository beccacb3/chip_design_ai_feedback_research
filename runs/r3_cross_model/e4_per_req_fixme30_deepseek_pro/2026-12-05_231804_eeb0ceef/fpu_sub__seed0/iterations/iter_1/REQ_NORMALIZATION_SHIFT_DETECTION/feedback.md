### Requirement Group `[REQ_NORMALIZATION_SHIFT_DETECTION]`
Requirement: The module uses a combinational casex block to determine the number of
leading zeros in the subtraction result diff, which indicates the amount
by which the result must be shifted left for normalization. The shift
amount is stored in diff_shift. This detection is performed continuously
whenever diff changes.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/fpu_sub__seed0/iterations/iter_0/req_tbs/tb_REQ_NORMALIZATION_SHIFT_DETECTION.sv:88: FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION]                     diff_msb_set: diff_shift mismatch. Expected 0, got x
       Time: 55000 Scope: tb_REQ_NORMALIZATION_SHIFT_DETECTION.check_diff_shift
