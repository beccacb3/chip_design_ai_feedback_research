### Requirement Group `[REQ_NORMAL_PASS_THROUGH]`
Requirement: When neither reset, EX_Stall, ID_Stall, nor ID_Flush is asserted, all pipeline
registers must capture the corresponding ID stage inputs on the rising clock edge,
forwarding the instruction and its control/data signals to the EX stage.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/idex_stage__seed0/iterations/iter_1/req_tbs/tb_REQ_NORMAL_PASS_THROUGH.sv:318: FAIL: [REQ_NORMAL_PASS_THROUGH] normal_with_data: EX_ALUSrcImm mismatch. Expected 1, got 0
       Time: 35000 Scope: tb_REQ_NORMAL_PASS_THROUGH.drive_and_check
