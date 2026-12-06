### Requirement Group `[REQ_SPECIAL_CASE_INFINITY]`
Requirement: When either input operand has an exponent of all ones (2047), indicating infinity, the module
must detect this condition and propagate it through the pipeline. The final output must be
set to an infinity representation with the appropriate sign.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_SPECIAL_CASE_INFINITY.sv:54: warning: task definition for "test_infinity_cases" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_SPECIAL_CASE_INFINITY.sv:114: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_SPECIAL_CASE_INFINITY.sv:114: error: Syntax error in task/function port declaration.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_SPECIAL_CASE_INFINITY.sv:127: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_SPECIAL_CASE_INFINITY.sv:127: error: Port ``result'' has already been declared a port.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_SPECIAL_CASE_INFINITY.sv:132: error: Syntax error in task/function port declaration.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_SPECIAL_CASE_INFINITY.sv:133: syntax error
I give up.
