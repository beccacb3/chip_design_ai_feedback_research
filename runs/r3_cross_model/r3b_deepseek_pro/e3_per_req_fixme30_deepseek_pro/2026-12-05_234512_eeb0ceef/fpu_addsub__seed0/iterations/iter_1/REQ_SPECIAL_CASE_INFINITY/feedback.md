### Requirement Group `[REQ_SPECIAL_CASE_INFINITY]`
Requirement: When either input operand has an exponent of all ones (2047), indicating infinity, the module
must detect this condition and propagate it through the pipeline. The final output must be
set to an infinity representation with the appropriate sign.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_SPECIAL_CASE_INFINITY.sv:52: warning: task definition for "wait_ready" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_SPECIAL_CASE_INFINITY.sv:65: warning: task definition for "apply_reset" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_SPECIAL_CASE_INFINITY.sv:147: error: Return from tb_REQ_SPECIAL_CASE_INFINITY.expected_inf_addsub requires a return value expression.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_SPECIAL_CASE_INFINITY.sv:171: error: Return from tb_REQ_SPECIAL_CASE_INFINITY.expected_inf_addsub requires a return value expression.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_SPECIAL_CASE_INFINITY.sv:177: error: Return from tb_REQ_SPECIAL_CASE_INFINITY.expected_inf_addsub requires a return value expression.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_SPECIAL_CASE_INFINITY.sv:187: error: Return from tb_REQ_SPECIAL_CASE_INFINITY.expected_inf_addsub requires a return value expression.
4 error(s) during elaboration.
