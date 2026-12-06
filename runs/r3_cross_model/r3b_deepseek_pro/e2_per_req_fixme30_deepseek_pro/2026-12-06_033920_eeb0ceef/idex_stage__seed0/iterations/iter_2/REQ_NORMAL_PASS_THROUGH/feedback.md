### Requirement Group `[REQ_NORMAL_PASS_THROUGH]`
Requirement: When neither reset, EX_Stall, ID_Stall, nor ID_Flush is asserted, all pipeline
registers must capture the corresponding ID stage inputs on the rising clock edge,
forwarding the instruction and its control/data signals to the EX stage.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
PASS: Normal test 'all_zeros' passed.
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/idex_stage__seed0/iterations/iter_1/req_tbs/tb_REQ_NORMAL_PASS_THROUGH.sv:347: FAIL: [REQ_NORMAL_PASS_THROUGH] EX_Link mismatch: got 0, expected 1
       Time: 45000 Scope: tb_REQ_NORMAL_PASS_THROUGH.check_ex_outputs
