### Requirement Group `[REQ_STEP_INDEX_UPDATE]`
Requirement: When inValid is asserted (and reset and inStateLoad are not asserted),
the step index is updated based on the pre-step index. The new index is
clamped to the range 0 to 88.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ima_adpcm_dec__seed0/iterations/iter_1/req_tbs/tb_REQ_STEP_INDEX_UPDATE.sv:233: warning: task definition for "apply_reset" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ima_adpcm_dec__seed0/iterations/iter_1/req_tbs/tb_REQ_STEP_INDEX_UPDATE.sv:285: sorry: break statements not supported.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ima_adpcm_dec__seed0/iterations/iter_1/req_tbs/tb_REQ_STEP_INDEX_UPDATE.sv:338: warning: task definition for "test_step_index_normal" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ima_adpcm_dec__seed0/iterations/iter_1/req_tbs/tb_REQ_STEP_INDEX_UPDATE.sv:375: warning: task definition for "test_step_index_underflow" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ima_adpcm_dec__seed0/iterations/iter_1/req_tbs/tb_REQ_STEP_INDEX_UPDATE.sv:415: warning: task definition for "test_step_index_overflow" has an empty port declaration list!
