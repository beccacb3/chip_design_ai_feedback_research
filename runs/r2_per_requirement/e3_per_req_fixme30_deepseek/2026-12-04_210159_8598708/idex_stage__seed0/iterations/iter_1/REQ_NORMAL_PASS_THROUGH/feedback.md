### Requirement Group `[REQ_NORMAL_PASS_THROUGH]`
Requirement: When neither reset, EX_Stall, ID_Stall, nor ID_Flush is asserted, all pipeline
registers must capture the corresponding ID stage inputs on the rising clock edge,
forwarding the instruction and its control/data signals to the EX stage.


### compile feedback
Compilation failed:
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/idex_stage__seed0/iterations/iter_0/req_tbs/tb_REQ_NORMAL_PASS_THROUGH.sv:378: error: Missing argument 34 of call to task.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/idex_stage__seed0/iterations/iter_0/req_tbs/tb_REQ_NORMAL_PASS_THROUGH.sv:381: error: Missing argument 34 of call to task.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/idex_stage__seed0/iterations/iter_0/req_tbs/tb_REQ_NORMAL_PASS_THROUGH.sv:384: error: Missing argument 34 of call to task.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/idex_stage__seed0/iterations/iter_0/req_tbs/tb_REQ_NORMAL_PASS_THROUGH.sv:387: error: Missing argument 34 of call to task.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/idex_stage__seed0/iterations/iter_0/req_tbs/tb_REQ_NORMAL_PASS_THROUGH.sv:390: error: Missing argument 34 of call to task.
5 error(s) during elaboration.
