### Requirement Group `[REQ_ID_STALL_OR_FLUSH]`
Requirement: When ID_Stall or ID_Flush is asserted (and reset and EX_Stall are not asserted),
the pipeline registers for ALUOp, memory access, register write, trap, error,
and register-usage signals must be cleared to zero, while other signals still
capture the ID stage inputs. This handles pipeline hazards and control flow changes.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Running: id_stall_active
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/idex_stage__seed0/iterations/iter_1/req_tbs/tb_REQ_ID_STALL_OR_FLUSH.sv:252: FAIL: [REQ_ID_STALL_OR_FLUSH] EX_MemByte not zero, got 1
       Time: 26000 Scope: tb_REQ_ID_STALL_OR_FLUSH.check_cleared_signals_zero
