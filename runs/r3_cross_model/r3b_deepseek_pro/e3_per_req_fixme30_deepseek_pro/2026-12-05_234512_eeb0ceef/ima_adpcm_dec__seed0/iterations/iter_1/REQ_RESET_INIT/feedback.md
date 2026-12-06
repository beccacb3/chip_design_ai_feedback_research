### Requirement Group `[REQ_RESET_INIT]`
Requirement: When reset is asserted, the decoder must initialize its internal state.
The predictor sample is cleared to zero, the predictor valid flag is
deasserted, the output sample is cleared to zero, the output valid flag
is deasserted, and the step index is cleared to zero.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ima_adpcm_dec__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET_INIT.sv:35: warning: task definition for "check_reset_initialization" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ima_adpcm_dec__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET_INIT.sv:75: warning: task definition for "check_reset_during_operation" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ima_adpcm_dec__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET_INIT.sv:141: warning: task definition for "check_reset_overrides_state_load" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ima_adpcm_dec__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET_INIT.sv:212: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ima_adpcm_dec__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET_INIT.sv:212: error: malformed statement
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ima_adpcm_dec__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET_INIT.sv:172: warning: task definition for "check_reset_clears_step_index" has an empty port declaration list!
