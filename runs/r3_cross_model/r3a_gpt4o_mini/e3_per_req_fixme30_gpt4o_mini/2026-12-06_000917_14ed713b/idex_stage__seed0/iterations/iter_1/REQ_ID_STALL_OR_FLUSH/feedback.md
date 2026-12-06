### Requirement Group `[REQ_ID_STALL_OR_FLUSH]`
Requirement: When ID_Stall or ID_Flush is asserted (and reset and EX_Stall are not asserted),
the pipeline registers for ALUOp, memory access, register write, trap, error,
and register-usage signals must be cleared to zero, while other signals still
capture the ID stage inputs. This handles pipeline hazards and control flow changes.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/idex_stage__seed0/iterations/iter_0/req_tbs/tb_REQ_ID_STALL_OR_FLUSH.sv:222: FAIL: [REQ_ID_STALL_OR_FLUSH] EX_ReadData1 should be cleared on ID_Stall
       Time: 20000 Scope: tb_REQ_ID_STALL_OR_FLUSH
