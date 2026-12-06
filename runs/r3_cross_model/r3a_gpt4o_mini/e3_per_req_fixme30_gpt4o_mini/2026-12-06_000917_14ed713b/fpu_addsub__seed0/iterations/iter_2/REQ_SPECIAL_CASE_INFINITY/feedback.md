### Requirement Group `[REQ_SPECIAL_CASE_INFINITY]`
Requirement: When either input operand has an exponent of all ones (2047), indicating infinity, the module
must detect this condition and propagate it through the pipeline. The final output must be
set to an infinity representation with the appropriate sign.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/fpu_addsub__seed0/iterations/iter_1/req_tbs/tb_REQ_SPECIAL_CASE_INFINITY.sv:62: FAIL: [REQ_SPECIAL_CASE_INFINITY] Output mismatch: expected 7ff8000000000000, got 7ff0000000000000
       Time: 315000 Scope: tb_REQ_SPECIAL_CASE_INFINITY.test_infinity_cases
