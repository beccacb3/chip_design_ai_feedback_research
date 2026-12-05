### Requirement Group `[REQ_SIGN_DETERMINATION]`
Requirement: When enabled, the module determines the sign of the subtraction result.
If operand a is greater than or equal to operand b, the sign is taken
directly from the sign bit of opa. Otherwise, the sign is computed as the
XOR of the inverted sign bit of opb and the condition that fpu_op equals
3'b000, which represents the subtraction operation.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/fpu_sub__seed0/iterations/iter_1/req_tbs/tb_REQ_SIGN_DETERMINATION.sv:53: FAIL: [REQ_SIGN_DETERMINATION] a_greater_than_b_negative_opa - Expected sign=0, got 1
       Time: 70000 Scope: tb_REQ_SIGN_DETERMINATION.check_sign
