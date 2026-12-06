### Requirement Group `[REQ_EX_STALL]`
Requirement: When EX_Stall is asserted (and reset is not asserted), all pipeline registers must
hold their current values, preserving the state of the instruction in the EX stage.
This prevents the pipeline from advancing when the EX stage is stalled.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/idex_stage__seed0/iterations/iter_0/req_tbs/tb_REQ_EX_STALL.sv:352: FAIL: [REQ_EX_STALL] Rd mismatch: expected 31, got 0
       Time: 50000 Scope: tb_REQ_EX_STALL.check_outputs
