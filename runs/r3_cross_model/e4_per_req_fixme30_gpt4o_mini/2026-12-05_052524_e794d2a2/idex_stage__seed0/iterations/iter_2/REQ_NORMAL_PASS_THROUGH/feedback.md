### Requirement Group `[REQ_NORMAL_PASS_THROUGH]`
Requirement: When neither reset, EX_Stall, ID_Stall, nor ID_Flush is asserted, all pipeline
registers must capture the corresponding ID stage inputs on the rising clock edge,
forwarding the instruction and its control/data signals to the EX stage.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/idex_stage__seed0/iterations/iter_1/req_tbs/tb_REQ_NORMAL_PASS_THROUGH.sv:235: error: Missing argument 33 of call to task.
1 error(s) during elaboration.
