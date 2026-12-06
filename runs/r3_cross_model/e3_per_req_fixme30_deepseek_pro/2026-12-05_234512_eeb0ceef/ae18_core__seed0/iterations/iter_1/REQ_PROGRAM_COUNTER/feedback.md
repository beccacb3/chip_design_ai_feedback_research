### Requirement Group `[REQ_PROGRAM_COUNTER]`
Requirement: The core updates the program counter based on the instruction type. The next PC can be incremented, set to a branch target, call target, return address, interrupt vector, or reset vector. The PC is also writable via the PCL special function register.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_PROGRAM_COUNTER.sv:111: warning: Numeric constant truncated to 3 bits.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_PROGRAM_COUNTER.sv:116: warning: Numeric constant truncated to 6 bits.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_PROGRAM_COUNTER.sv:126: warning: Numeric constant truncated to 6 bits.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_PROGRAM_COUNTER.sv:131: warning: Numeric constant truncated to 6 bits.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_PROGRAM_COUNTER.sv:151: warning: Numeric constant truncated to 6 bits.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_PROGRAM_COUNTER.sv:174: warning: task definition for "reset_dut" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_PROGRAM_COUNTER.sv:204: warning: task definition for "iwb_respond" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_PROGRAM_COUNTER.sv:216: warning: task definition for "dwb_respond" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_PROGRAM_COUNTER.sv:273: warning: task definition for "test_pc_reset" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_PROGRAM_COUNTER.sv:285: warning: task definition for "test_pc_increment" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_PROGRAM_COUNTER.sv:308: warning: task definition for "test_pc_near_branch" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_PROGRAM_COUNTER.sv:347: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_PROGRAM_COUNTER.sv:347: error: malformed statement
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_PROGRAM_COUNTER.sv:343: warning: task definition for "test_pc_far_branch" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_PROGRAM_COUNTER.sv:366: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_PROGRAM_COUNTER.sv:366: error: malformed statement
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_PROGRAM_COUNTER.sv:362: warning: task definition for "test_pc_return" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_PROGRAM_COUNTER.sv:384: warning: task definition for "test_pc_isrl" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_PROGRAM_COUNTER.sv:426: warning: task definition for "test_pc_isrh" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_PROGRAM_COUNTER.sv:460: warning: task definition for "test_pc_bcc" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_PROGRAM_COUNTER.sv:538: warning: extra digits given for sized hex constant.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_PROGRAM_COUNTER.sv:542: warning: extra digits given for sized hex constant.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_PROGRAM_COUNTER.sv:525: warning: task definition for "test_pc_write_pcl" has an empty port declaration list!
