### Requirement Group `[REQ_DENORMAL_DETECTION]`
Requirement: When enabled, the module detects whether the operands with smaller and
larger exponents are denormalized (i.e., have a zero exponent field).
It also sets a flag indicating the specific case where the larger exponent
operand is normalized and the smaller exponent operand is denormalized.
Additionally, it determines whether the smaller operand is nonzero by
checking if its exponent is greater than zero or its mantissa is nonzero.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme15_claude_sonnet_5_5/2026-12-05_212710_eeb0ceef/fpu_sub__seed0/iterations/iter_0/req_tbs/tb_REQ_DENORMAL_DETECTION.sv:23: FAIL: [REQ_DENORMAL_DETECTION] small_zero exponent got 000 exp 3ff
       Time: 56000 Scope: tb_REQ_DENORMAL_DETECTION.run
