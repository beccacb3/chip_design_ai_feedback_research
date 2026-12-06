### Requirement Group `[REQ_SIGN_DETERMINATION]`
Requirement: When enabled, the module determines the sign of the subtraction result.
If operand a is greater than or equal to operand b, the sign is taken
directly from the sign bit of opa. Otherwise, the sign is computed as the
XOR of the inverted sign bit of opb and the condition that fpu_op equals
3'b000, which represents the subtraction operation.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme15_claude_sonnet_5_5/2026-12-05_223000_eeb0ceef/fpu_sub__seed0/iterations/iter_0/req_tbs/tb_REQ_SIGN_DETERMINATION.sv:34: FAIL: [REQ_SIGN_DETERMINATION] a=4000000000000000 b=3ff0000000000000 op=1 exp=0 got=1
       Time: 46000 Scope: tb_REQ_SIGN_DETERMINATION.check
