### Requirement Group `[REQ_DENORMAL_DETECTION]`
Requirement: When enabled, the module detects whether the operands with smaller and
larger exponents are denormalized (i.e., have a zero exponent field).
It also sets a flag indicating the specific case where the larger exponent
operand is normalized and the smaller exponent operand is denormalized.
Additionally, it determines whether the smaller operand is nonzero by
checking if its exponent is greater than zero or its mantissa is nonzero.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme15_claude_sonnet_5_5/2026-12-05_202706_eeb0ceef/fpu_sub__seed0/iterations/iter_0/req_tbs/tb_REQ_DENORMAL_DETECTION.sv:63: FAIL: [REQ_DENORMAL_DETECTION] lnsd_a exponent got 000 exp 003
       Time: 60000 Scope: tb_REQ_DENORMAL_DETECTION.run
