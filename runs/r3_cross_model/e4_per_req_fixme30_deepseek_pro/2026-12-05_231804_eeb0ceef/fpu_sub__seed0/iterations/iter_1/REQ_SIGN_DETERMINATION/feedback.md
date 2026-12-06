### Requirement Group `[REQ_SIGN_DETERMINATION]`
Requirement: When enabled, the module determines the sign of the subtraction result.
If operand a is greater than or equal to operand b, the sign is taken
directly from the sign bit of opa. Otherwise, the sign is computed as the
XOR of the inverted sign bit of opb and the condition that fpu_op equals
3'b000, which represents the subtraction operation.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/fpu_sub__seed0/iterations/iter_0/req_tbs/tb_REQ_SIGN_DETERMINATION.sv:69: FAIL: [REQ_SIGN_DETERMINATION] opa=4000000000000000 opb=4010000000000000 fpu_op=001 expected_sign=1 got=0
       Time: 116000 Scope: tb_REQ_SIGN_DETERMINATION.check_sign
