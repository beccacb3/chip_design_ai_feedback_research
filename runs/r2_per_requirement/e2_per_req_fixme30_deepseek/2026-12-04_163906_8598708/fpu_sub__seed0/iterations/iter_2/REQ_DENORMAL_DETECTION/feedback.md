### Requirement Group `[REQ_DENORMAL_DETECTION]`
Requirement: When enabled, the module detects whether the operands with smaller and
larger exponents are denormalized (i.e., have a zero exponent field).
It also sets a flag indicating the specific case where the larger exponent
operand is normalized and the smaller exponent operand is denormalized.
Additionally, it determines whether the smaller operand is nonzero by
checking if its exponent is greater than zero or its mantissa is nonzero.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/fpu_sub__seed0/iterations/iter_1/req_tbs/tb_REQ_DENORMAL_DETECTION.sv:152: FAIL: [REQ_DENORMAL_DETECTION] small_operand_denormal: norm - denorm should have exponent near 0x3ff, got 0x000
       Time: 40000 Scope: tb_REQ_DENORMAL_DETECTION.check_denormal_subtraction
