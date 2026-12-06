### Requirement Group `[REQ_NORMALIZATION_SHIFT_DETECTION]`
Requirement: The module uses a combinational casex block to determine the number of
leading zeros in the subtraction result diff, which indicates the amount
by which the result must be shifted left for normalization. The shift
amount is stored in diff_shift. This detection is performed continuously
whenever diff changes.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/fpu_sub__seed0/iterations/iter_0/req_tbs/tb_REQ_NORMALIZATION_SHIFT_DETECTION.sv:69: FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] diff_msb_set failed
       Time: 40000 Scope: tb_REQ_NORMALIZATION_SHIFT_DETECTION.test_diff_msb_set
