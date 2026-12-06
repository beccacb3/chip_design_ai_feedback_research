### Requirement Group `[REQ_STEP_SIZE_LOOKUP]`
Requirement: The step size is updated on every clock edge based on the current step
index. The step size is looked up from the IMA ADPCM step size table,
with indices 0 through 88 mapping to the standard table values and any
out-of-range index defaulting to the maximum step size.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ima_adpcm_dec__seed0/iterations/iter_1/req_tbs/tb_REQ_STEP_SIZE_LOOKUP.sv:51: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ima_adpcm_dec__seed0/iterations/iter_1/req_tbs/tb_REQ_STEP_SIZE_LOOKUP.sv:52: Syntax in assignment statement l-value.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ima_adpcm_dec__seed0/iterations/iter_1/req_tbs/tb_REQ_STEP_SIZE_LOOKUP.sv:52: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ima_adpcm_dec__seed0/iterations/iter_1/req_tbs/tb_REQ_STEP_SIZE_LOOKUP.sv:52: error: malformed statement
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ima_adpcm_dec__seed0/iterations/iter_1/req_tbs/tb_REQ_STEP_SIZE_LOOKUP.sv:52: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ima_adpcm_dec__seed0/iterations/iter_1/req_tbs/tb_REQ_STEP_SIZE_LOOKUP.sv:53: Syntax in assignment statement l-value.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ima_adpcm_dec__seed0/iterations/iter_1/req_tbs/tb_REQ_STEP_SIZE_LOOKUP.sv:54: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ima_adpcm_dec__seed0/iterations/iter_1/req_tbs/tb_REQ_STEP_SIZE_LOOKUP.sv:58: Syntax in assignment statement l-value.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ima_adpcm_dec__seed0/iterations/iter_1/req_tbs/tb_REQ_STEP_SIZE_LOOKUP.sv:45: warning: task definition for "test_step_size_lookup" has an empty port declaration list!
