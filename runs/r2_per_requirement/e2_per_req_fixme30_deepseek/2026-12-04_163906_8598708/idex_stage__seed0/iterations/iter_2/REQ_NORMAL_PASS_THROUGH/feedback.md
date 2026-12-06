### Requirement Group `[REQ_NORMAL_PASS_THROUGH]`
Requirement: When neither reset, EX_Stall, ID_Stall, nor ID_Flush is asserted, all pipeline
registers must capture the corresponding ID stage inputs on the rising clock edge,
forwarding the instruction and its control/data signals to the EX stage.


### compile feedback
Compilation failed:
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/idex_stage__seed0/iterations/iter_1/req_tbs/tb_REQ_NORMAL_PASS_THROUGH.sv:341: error: Missing argument 34 of call to task.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/idex_stage__seed0/iterations/iter_1/req_tbs/tb_REQ_NORMAL_PASS_THROUGH.sv:344: error: Missing argument 34 of call to task.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/idex_stage__seed0/iterations/iter_1/req_tbs/tb_REQ_NORMAL_PASS_THROUGH.sv:347: error: Missing argument 34 of call to task.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/idex_stage__seed0/iterations/iter_1/req_tbs/tb_REQ_NORMAL_PASS_THROUGH.sv:350: error: Missing argument 34 of call to task.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/idex_stage__seed0/iterations/iter_1/req_tbs/tb_REQ_NORMAL_PASS_THROUGH.sv:353: error: Missing argument 34 of call to task.
5 error(s) during elaboration.
