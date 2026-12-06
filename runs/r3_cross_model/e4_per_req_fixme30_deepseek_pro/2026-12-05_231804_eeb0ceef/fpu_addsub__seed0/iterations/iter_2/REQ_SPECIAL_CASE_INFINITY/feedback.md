### Requirement Group `[REQ_SPECIAL_CASE_INFINITY]`
Requirement: When either input operand has an exponent of all ones (2047), indicating infinity, the module
must detect this condition and propagate it through the pipeline. The final output must be
set to an infinity representation with the appropriate sign.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
============================================================
TEST: [REQ_SPECIAL_CASE_INFINITY] Starting tests...
============================================================
  Test: opa_infinity (pos inf + pos one, addition)
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/fpu_addsub__seed0/iterations/iter_1/req_tbs/tb_REQ_SPECIAL_CASE_INFINITY.sv:66: FAIL: [REQ_SPECIAL_CASE_INFINITY] Timeout waiting for ready signal
       Time: 1085000 Scope: tb_REQ_SPECIAL_CASE_INFINITY.wait_ready
