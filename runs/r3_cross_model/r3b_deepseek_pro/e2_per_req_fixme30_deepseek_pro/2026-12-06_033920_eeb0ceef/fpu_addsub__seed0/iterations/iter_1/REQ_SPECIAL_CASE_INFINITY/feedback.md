### Requirement Group `[REQ_SPECIAL_CASE_INFINITY]`
Requirement: When either input operand has an exponent of all ones (2047), indicating infinity, the module
must detect this condition and propagate it through the pipeline. The final output must be
set to an infinity representation with the appropriate sign.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_SPECIAL_CASE_INFINITY.sv:101: FAIL: [REQ_SPECIAL_CASE_INFINITY] opa_pos_inf_add_normal: Timeout waiting for ready
       Time: 1045000 Scope: tb_REQ_SPECIAL_CASE_INFINITY.run_test
