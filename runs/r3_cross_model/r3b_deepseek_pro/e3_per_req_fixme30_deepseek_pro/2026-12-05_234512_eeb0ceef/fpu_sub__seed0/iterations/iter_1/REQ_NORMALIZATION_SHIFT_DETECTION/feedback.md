### Requirement Group `[REQ_NORMALIZATION_SHIFT_DETECTION]`
Requirement: The module uses a combinational casex block to determine the number of
leading zeros in the subtraction result diff, which indicates the amount
by which the result must be shifted left for normalization. The shift
amount is stored in diff_shift. This detection is performed continuously
whenever diff changes.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test: diff_msb_set
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fpu_sub__seed0/iterations/iter_0/req_tbs/tb_REQ_NORMALIZATION_SHIFT_DETECTION.sv:114: FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] diff_2 mismatch. Expected 80000000000000, got 00000000000000
       Time: 95000 Scope: tb_REQ_NORMALIZATION_SHIFT_DETECTION.check_normalization
