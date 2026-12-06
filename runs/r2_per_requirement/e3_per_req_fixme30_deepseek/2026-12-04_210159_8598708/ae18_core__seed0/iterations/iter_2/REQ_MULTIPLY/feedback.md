### Requirement Group `[REQ_MULTIPLY]`
Requirement: The core supports 8x8 unsigned multiplication. The product is stored in the PRODH and PRODL registers. The product registers can also be written directly through their SFR addresses.


### compile feedback
Compilation failed:
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_MULTIPLY.sv:80: warning: task definition for "reset_dut" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_MULTIPLY.sv:104: warning: task definition for "handle_instruction_fetch" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_MULTIPLY.sv:118: warning: task definition for "handle_data_access" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_MULTIPLY.sv:290: warning: task definition for "verify_product" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_MULTIPLY.sv:293: error: Too many arguments (2, expecting 1) in call to task.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_MULTIPLY.sv:293: error: Could not find variable ``aPRODL['sd7:'sd0]'' in ``tb_REQ_MULTIPLY.verify_product.$unm_blk_99''
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_MULTIPLY.sv:293: error: I give up on task port 1 expression: aPRODL['sd7:'sd0]
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_MULTIPLY.sv:294: error: Too many arguments (2, expecting 1) in call to task.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_MULTIPLY.sv:294: error: Could not find variable ``aPRODH['sd7:'sd0]'' in ``tb_REQ_MULTIPLY.verify_product.$unm_blk_99''
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_MULTIPLY.sv:294: error: I give up on task port 1 expression: aPRODH['sd7:'sd0]
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_MULTIPLY.sv:36: error: reg dwb_dat_o; cannot be driven by primitives or continuous assignment.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_MULTIPLY.sv:36: error: Output port expression must support continuous assignment.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_MULTIPLY.sv:36:      : Port 9 (dwb_dat_o) of ae18_core is connected to dwb_dat_o
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_MULTIPLY.sv:339: error: Too many arguments (2, expecting 1) in call to task.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_MULTIPLY.sv:339: error: Could not find variable ``aPRODH['sd7:'sd0]'' in ``tb_REQ_MULTIPLY.$unm_blk_103''
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_MULTIPLY.sv:339: error: I give up on task port 1 expression: aPRODH['sd7:'sd0]
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_MULTIPLY.sv:351: error: Too many arguments (2, expecting 1) in call to task.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_MULTIPLY.sv:351: error: Could not find variable ``aPRODL['sd7:'sd0]'' in ``tb_REQ_MULTIPLY.$unm_blk_105''
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_MULTIPLY.sv:351: error: I give up on task port 1 expression: aPRODL['sd7:'sd0]
10 error(s) during elaboration.
