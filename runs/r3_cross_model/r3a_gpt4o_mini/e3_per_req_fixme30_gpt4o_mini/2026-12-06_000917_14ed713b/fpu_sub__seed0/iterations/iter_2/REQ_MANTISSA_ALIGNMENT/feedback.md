### Requirement Group `[REQ_MANTISSA_ALIGNMENT]`
Requirement: When enabled, the module constructs the minuend and subtrahend by
prepending an implicit leading bit (1 for normalized, 0 for denormalized)
to the mantissas and appending two zero bits. The subtrahend is then
shifted right by the exponent difference to align it with the minuend.
If the shifted subtrahend becomes zero and the smaller operand is nonzero,
a special fraction enable condition substitutes a value of 1 to preserve
the fractional part.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/fpu_sub__seed0/iterations/iter_1/req_tbs/tb_REQ_MANTISSA_ALIGNMENT.sv:112: FAIL: [REQ_MANTISSA_ALIGNMENT] Exponent mismatch
       Time: 20000 Scope: tb_REQ_MANTISSA_ALIGNMENT.check_results
