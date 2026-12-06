### Requirement Group `[REQ_EX_STALL]`
Requirement: When EX_Stall is asserted (and reset is not asserted), all pipeline registers must
hold their current values, preserving the state of the instruction in the EX stage.
This prevents the pipeline from advancing when the EX stage is stalled.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/idex_stage__seed0/iterations/iter_0/req_tbs/tb_REQ_EX_STALL.sv:163: warning: task definition for "init_inputs" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/idex_stage__seed0/iterations/iter_0/req_tbs/tb_REQ_EX_STALL.sv:460: warning: task definition for "do_reset" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/idex_stage__seed0/iterations/iter_0/req_tbs/tb_REQ_EX_STALL.sv:569: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/idex_stage__seed0/iterations/iter_0/req_tbs/tb_REQ_EX_STALL.sv:569: error: Malformed event control expression.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/idex_stage__seed0/iterations/iter_0/req_tbs/tb_REQ_EX_STALL.sv:569: error: Invalid event control.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/idex_stage__seed0/iterations/iter_0/req_tbs/tb_REQ_EX_STALL.sv:587: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/idex_stage__seed0/iterations/iter_0/req_tbs/tb_REQ_EX_STALL.sv:587: error: Malformed event control expression.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/idex_stage__seed0/iterations/iter_0/req_tbs/tb_REQ_EX_STALL.sv:587: error: Invalid event control.
