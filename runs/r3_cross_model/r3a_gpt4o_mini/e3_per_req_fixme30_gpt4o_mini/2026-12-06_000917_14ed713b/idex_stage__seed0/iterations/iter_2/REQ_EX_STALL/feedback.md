### Requirement Group `[REQ_EX_STALL]`
Requirement: When EX_Stall is asserted (and reset is not asserted), all pipeline registers must
hold their current values, preserving the state of the instruction in the EX stage.
This prevents the pipeline from advancing when the EX stage is stalled.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/idex_stage__seed0/iterations/iter_1/req_tbs/tb_REQ_EX_STALL.sv:250: FAIL: [REQ_EX_STALL] EX_ALUOp changed during EX_Stall
       Time: 20000 Scope: tb_REQ_EX_STALL.check_outputs
