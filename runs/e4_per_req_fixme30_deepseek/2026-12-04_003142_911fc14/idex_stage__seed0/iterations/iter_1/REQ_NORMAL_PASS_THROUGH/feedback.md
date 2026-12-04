### Requirement Group `[REQ_NORMAL_PASS_THROUGH]`
Requirement: When neither reset, EX_Stall, ID_Stall, nor ID_Flush is asserted, all pipeline
registers must capture the corresponding ID stage inputs on the rising clock edge,
forwarding the instruction and its control/data signals to the EX stage.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/idex_stage__seed0/iterations/iter_0/req_tbs/tb_REQ_NORMAL_PASS_THROUGH.sv:251: FAIL: [REQ_NORMAL_PASS_THROUGH] Test 1: EX_Rd mismatch. Expected 1f, got 4
       Time: 36000 Scope: tb_REQ_NORMAL_PASS_THROUGH.check_pass_through
