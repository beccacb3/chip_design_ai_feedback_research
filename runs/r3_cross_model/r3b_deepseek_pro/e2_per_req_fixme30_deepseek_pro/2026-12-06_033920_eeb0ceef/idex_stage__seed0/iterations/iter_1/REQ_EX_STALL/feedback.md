### Requirement Group `[REQ_EX_STALL]`
Requirement: When EX_Stall is asserted (and reset is not asserted), all pipeline registers must
hold their current values, preserving the state of the instruction in the EX stage.
This prevents the pipeline from advancing when the EX stage is stalled.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/idex_stage__seed0/iterations/iter_0/req_tbs/tb_REQ_EX_STALL.sv:459: FAIL: [REQ_EX_STALL] ex_stall_active_release: EX_Rd mismatch. Expected 0f, got 1e
       Time: 36000 Scope: tb_REQ_EX_STALL.check_outputs
