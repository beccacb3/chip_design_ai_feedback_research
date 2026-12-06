### Requirement Group `[REQ_SIGN_DETERMINATION]`
Requirement: When enabled, the module determines the sign of the subtraction result.
If operand a is greater than or equal to operand b, the sign is taken
directly from the sign bit of opa. Otherwise, the sign is computed as the
XOR of the inverted sign bit of opb and the condition that fpu_op equals
3'b000, which represents the subtraction operation.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/fpu_sub__seed0/iterations/iter_1/req_tbs/tb_REQ_SIGN_DETERMINATION.sv:59: FAIL: [REQ_SIGN_DETERMINATION] Expected sign: 1, got: 0
       Time: 120000 Scope: tb_REQ_SIGN_DETERMINATION.perform_test
