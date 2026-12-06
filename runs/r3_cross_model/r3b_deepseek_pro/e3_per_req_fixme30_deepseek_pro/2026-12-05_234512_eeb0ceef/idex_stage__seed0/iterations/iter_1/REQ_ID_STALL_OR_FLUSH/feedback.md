### Requirement Group `[REQ_ID_STALL_OR_FLUSH]`
Requirement: When ID_Stall or ID_Flush is asserted (and reset and EX_Stall are not asserted),
the pipeline registers for ALUOp, memory access, register write, trap, error,
and register-usage signals must be cleared to zero, while other signals still
capture the ID stage inputs. This handles pipeline hazards and control flow changes.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/idex_stage__seed0/iterations/iter_0/req_tbs/tb_REQ_ID_STALL_OR_FLUSH.sv:163: warning: task definition for "init_id_inputs" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/idex_stage__seed0/iterations/iter_0/req_tbs/tb_REQ_ID_STALL_OR_FLUSH.sv:200: warning: task definition for "apply_reset" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/idex_stage__seed0/iterations/iter_0/req_tbs/tb_REQ_ID_STALL_OR_FLUSH.sv:277: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/idex_stage__seed0/iterations/iter_0/req_tbs/tb_REQ_ID_STALL_OR_FLUSH.sv:277: error: malformed statement
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/idex_stage__seed0/iterations/iter_0/req_tbs/tb_REQ_ID_STALL_OR_FLUSH.sv:289: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/idex_stage__seed0/iterations/iter_0/req_tbs/tb_REQ_ID_STALL_OR_FLUSH.sv:289: error: malformed statement
