### Requirement Group `[REQ_NORMAL_PASS_THROUGH]`
Requirement: When neither reset, EX_Stall, ID_Stall, nor ID_Flush is asserted, all pipeline
registers must capture the corresponding ID stage inputs on the rising clock edge,
forwarding the instruction and its control/data signals to the EX stage.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/idex_stage__seed0/iterations/iter_1/req_tbs/tb_REQ_NORMAL_PASS_THROUGH.sv:287: FAIL: [REQ_NORMAL_PASS_THROUGH] normal_operation: EX_Link mismatch. Expected 0, got x
       Time: 25000 Scope: tb_REQ_NORMAL_PASS_THROUGH.check_ex_outputs
