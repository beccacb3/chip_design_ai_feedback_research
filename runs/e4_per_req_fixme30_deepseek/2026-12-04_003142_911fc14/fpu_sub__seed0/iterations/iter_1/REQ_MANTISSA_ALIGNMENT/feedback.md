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
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/fpu_sub__seed0/iterations/iter_0/req_tbs/tb_REQ_MANTISSA_ALIGNMENT.sv:25: FAIL: [REQ_MANTISSA_ALIGNMENT] Mismatch: opa=3ff0000000000000 opb=3fe0000000000000 op=0 got sign=0 diff=00000000000000 exp=000 expected sign=0 diff=08000000000000 exp=3fe
       Time: 36000 Scope: tb_REQ_MANTISSA_ALIGNMENT.check
