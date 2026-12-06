### Requirement Group `[REQ_SPECIAL_CASE_INFINITY]`
Requirement: When either input operand has an exponent of all ones (2047), indicating infinity, the module
must detect this condition and propagate it through the pipeline. The final output must be
set to an infinity representation with the appropriate sign.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/fpu_addsub__seed0/iterations/iter_1/req_tbs/tb_REQ_SPECIAL_CASE_INFINITY.sv:77: FAIL: [REQ_SPECIAL_CASE_INFINITY] opa_infinity negative: Expected fff0000000000000, got 7ff0000000000000
       Time: 320000 Scope: tb_REQ_SPECIAL_CASE_INFINITY.check_result
