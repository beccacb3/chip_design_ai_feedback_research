### Requirement Group `[REQ_EX_STALL]`
Requirement: When EX_Stall is asserted (and reset is not asserted), all pipeline registers must
hold their current values, preserving the state of the instruction in the EX stage.
This prevents the pipeline from advancing when the EX stage is stalled.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/idex_stage__seed0/iterations/iter_0/req_tbs/tb_REQ_EX_STALL.sv:283: FAIL: [REQ_EX_STALL] ex_stall_active_initial EX_Rd mismatch: expected 1f got 15
       Time: 30000 Scope: tb_REQ_EX_STALL.check_outputs
