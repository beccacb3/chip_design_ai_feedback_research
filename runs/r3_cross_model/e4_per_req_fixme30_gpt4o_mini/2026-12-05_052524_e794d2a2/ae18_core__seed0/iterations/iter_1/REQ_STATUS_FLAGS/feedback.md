### Requirement Group `[REQ_STATUS_FLAGS]`
Requirement: The core updates the status flags (N, OV, Z, DC, C) based on the result of executed operations. The flags are updated according to the instruction's status mask. The flags can also be written directly via the STATUS special function register or restored from the saved context on return from interrupt.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_STATUS_FLAGS.sv:86: warning: task definition for "test_status_flags" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_STATUS_FLAGS.sv:118: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_STATUS_FLAGS.sv:120: error: malformed statement
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_STATUS_FLAGS.sv:108: warning: task definition for "status_all" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_STATUS_FLAGS.sv:132: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_STATUS_FLAGS.sv:134: error: malformed statement
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_STATUS_FLAGS.sv:127: warning: task definition for "status_zn" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_STATUS_FLAGS.sv:146: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_STATUS_FLAGS.sv:148: error: malformed statement
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_STATUS_FLAGS.sv:141: warning: task definition for "status_c" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_STATUS_FLAGS.sv:160: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_STATUS_FLAGS.sv:162: error: malformed statement
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_STATUS_FLAGS.sv:155: warning: task definition for "status_restore" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_STATUS_FLAGS.sv:174: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_STATUS_FLAGS.sv:176: error: malformed statement
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_STATUS_FLAGS.sv:169: warning: task definition for "all_flags_wn_1" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_STATUS_FLAGS.sv:188: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_STATUS_FLAGS.sv:190: error: malformed statement
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_STATUS_FLAGS.sv:183: warning: task definition for "all_flags_wov_1" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_STATUS_FLAGS.sv:202: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_STATUS_FLAGS.sv:204: error: malformed statement
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_STATUS_FLAGS.sv:197: warning: task definition for "all_flags_wz_1" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_STATUS_FLAGS.sv:216: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_STATUS_FLAGS.sv:218: error: malformed statement
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_STATUS_FLAGS.sv:211: warning: task definition for "all_flags_wdc_1" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_STATUS_FLAGS.sv:230: syntax error
I give up.
