### Requirement Group `[REQ_DENORMAL_DETECTION]`
Requirement: When enabled, the module detects whether the operands with smaller and
larger exponents are denormalized (i.e., have a zero exponent field).
It also sets a flag indicating the specific case where the larger exponent
operand is normalized and the smaller exponent operand is denormalized.
Additionally, it determines whether the smaller operand is nonzero by
checking if its exponent is greater than zero or its mantissa is nonzero.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/fpu_sub__seed0/iterations/iter_0/req_tbs/tb_REQ_DENORMAL_DETECTION.sv:133: FAIL: [REQ_DENORMAL_DETECTION] small_operand_denormal: exponent mismatch (expected 1023, got 0)
       Time: 50000 Scope: tb_REQ_DENORMAL_DETECTION.check_denormal_detection
