### Requirement Group `[REQ_ID_STALL_OR_FLUSH]`
Requirement: When ID_Stall or ID_Flush is asserted (and reset and EX_Stall are not asserted),
the pipeline registers for ALUOp, memory access, register write, trap, error,
and register-usage signals must be cleared to zero, while other signals still
capture the ID stage inputs. This handles pipeline hazards and control flow changes.


### compile feedback
Compilation failed:
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/idex_stage__seed0/iterations/iter_0/req_tbs/tb_REQ_ID_STALL_OR_FLUSH.sv:300: error: Missing argument 34 of call to task.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/idex_stage__seed0/iterations/iter_0/req_tbs/tb_REQ_ID_STALL_OR_FLUSH.sv:300: error: Missing argument 35 of call to task.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/idex_stage__seed0/iterations/iter_0/req_tbs/tb_REQ_ID_STALL_OR_FLUSH.sv:305: error: Missing argument 34 of call to task.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/idex_stage__seed0/iterations/iter_0/req_tbs/tb_REQ_ID_STALL_OR_FLUSH.sv:305: error: Missing argument 35 of call to task.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/idex_stage__seed0/iterations/iter_0/req_tbs/tb_REQ_ID_STALL_OR_FLUSH.sv:310: error: Missing argument 34 of call to task.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/idex_stage__seed0/iterations/iter_0/req_tbs/tb_REQ_ID_STALL_OR_FLUSH.sv:310: error: Missing argument 35 of call to task.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/idex_stage__seed0/iterations/iter_0/req_tbs/tb_REQ_ID_STALL_OR_FLUSH.sv:315: error: Missing argument 34 of call to task.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/idex_stage__seed0/iterations/iter_0/req_tbs/tb_REQ_ID_STALL_OR_FLUSH.sv:315: error: Missing argument 35 of call to task.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/idex_stage__seed0/iterations/iter_0/req_tbs/tb_REQ_ID_STALL_OR_FLUSH.sv:320: error: Missing argument 34 of call to task.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/idex_stage__seed0/iterations/iter_0/req_tbs/tb_REQ_ID_STALL_OR_FLUSH.sv:320: error: Missing argument 35 of call to task.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/idex_stage__seed0/iterations/iter_0/req_tbs/tb_REQ_ID_STALL_OR_FLUSH.sv:325: error: Missing argument 34 of call to task.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/idex_stage__seed0/iterations/iter_0/req_tbs/tb_REQ_ID_STALL_OR_FLUSH.sv:325: error: Missing argument 35 of call to task.
12 error(s) during elaboration.
