### Requirement Group `[REQ_SPECIAL_CASE_INFINITY]`
Requirement: When either input operand has an exponent of all ones (2047), indicating infinity, the module
must detect this condition and propagate it through the pipeline. The final output must be
set to an infinity representation with the appropriate sign.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test 1: opa_infinity - opa is +infinity
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_SPECIAL_CASE_INFINITY.sv:250: FAIL: [REQ_SPECIAL_CASE_INFINITY] Testbench timeout
       Time: 100000000 Scope: tb_REQ_SPECIAL_CASE_INFINITY
