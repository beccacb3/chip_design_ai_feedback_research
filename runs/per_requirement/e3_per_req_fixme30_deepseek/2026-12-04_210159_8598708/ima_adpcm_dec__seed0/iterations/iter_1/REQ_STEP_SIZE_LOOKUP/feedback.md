### Requirement Group `[REQ_STEP_SIZE_LOOKUP]`
Requirement: The step size is updated on every clock edge based on the current step
index. The step size is looked up from the IMA ADPCM step size table,
with indices 0 through 88 mapping to the standard table values and any
out-of-range index defaulting to the maximum step size.


### compile feedback
Compilation failed:
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ima_adpcm_dec__seed0/iterations/iter_0/req_tbs/tb_REQ_STEP_SIZE_LOOKUP.sv:15: syntax error
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ima_adpcm_dec__seed0/iterations/iter_0/req_tbs/tb_REQ_STEP_SIZE_LOOKUP.sv:25: error: invalid module item.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ima_adpcm_dec__seed0/iterations/iter_0/req_tbs/tb_REQ_STEP_SIZE_LOOKUP.sv:48: warning: task definition for "reset_dut" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ima_adpcm_dec__seed0/iterations/iter_0/req_tbs/tb_REQ_STEP_SIZE_LOOKUP.sv:169: warning: task definition for "test_step_index_zero" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ima_adpcm_dec__seed0/iterations/iter_0/req_tbs/tb_REQ_STEP_SIZE_LOOKUP.sv:183: warning: task definition for "test_step_index_max" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ima_adpcm_dec__seed0/iterations/iter_0/req_tbs/tb_REQ_STEP_SIZE_LOOKUP.sv:197: warning: task definition for "test_step_index_out_of_range" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ima_adpcm_dec__seed0/iterations/iter_0/req_tbs/tb_REQ_STEP_SIZE_LOOKUP.sv:217: warning: task definition for "test_step_index_intermediate" has an empty port declaration list!
