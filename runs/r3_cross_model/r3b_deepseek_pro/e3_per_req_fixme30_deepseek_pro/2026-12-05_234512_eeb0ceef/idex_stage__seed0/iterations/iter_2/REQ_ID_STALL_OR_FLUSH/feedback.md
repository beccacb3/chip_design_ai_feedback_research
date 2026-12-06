### Requirement Group `[REQ_ID_STALL_OR_FLUSH]`
Requirement: When ID_Stall or ID_Flush is asserted (and reset and EX_Stall are not asserted),
the pipeline registers for ALUOp, memory access, register write, trap, error,
and register-usage signals must be cleared to zero, while other signals still
capture the ID stage inputs. This handles pipeline hazards and control flow changes.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Running: id_stall_active
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/idex_stage__seed0/iterations/iter_1/req_tbs/tb_REQ_ID_STALL_OR_FLUSH.sv:211: FAIL: [REQ_ID_STALL_OR_FLUSH] id_stall_active: EX_ALUOp should be 0, got 1f
       Time: 25000 Scope: tb_REQ_ID_STALL_OR_FLUSH.check_cleared_group_zero
