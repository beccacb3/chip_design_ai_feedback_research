### Requirement Group `[REQ_PROGRAM_COUNTER]`
Requirement: The core updates the program counter based on the instruction type. The next PC can be incremented, set to a branch target, call target, return address, interrupt vector, or reset vector. The PC is also writable via the PCL special function register.


### compile feedback
Compilation failed:
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_PROGRAM_COUNTER.sv:66: warning: task definition for "reset_dut" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_PROGRAM_COUNTER.sv:82: warning: task definition for "fetch_instruction" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_PROGRAM_COUNTER.sv:95: warning: task definition for "execute_instruction" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_PROGRAM_COUNTER.sv:135: warning: task definition for "test_pc_increment" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_PROGRAM_COUNTER.sv:162: syntax error
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_PROGRAM_COUNTER.sv:162: Syntax in assignment statement l-value.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_PROGRAM_COUNTER.sv:158: warning: task definition for "test_pc_return" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_PROGRAM_COUNTER.sv:181: warning: task definition for "test_pc_near_branch" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_PROGRAM_COUNTER.sv:200: warning: task definition for "test_pc_far_branch" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_PROGRAM_COUNTER.sv:217: warning: task definition for "test_pc_reset" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_PROGRAM_COUNTER.sv:247: warning: task definition for "test_pc_isrh" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_PROGRAM_COUNTER.sv:272: warning: task definition for "test_pc_isrl" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_PROGRAM_COUNTER.sv:297: warning: task definition for "test_pc_bcc" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_PROGRAM_COUNTER.sv:327: warning: task definition for "test_pc_write_pcl" has an empty port declaration list!
