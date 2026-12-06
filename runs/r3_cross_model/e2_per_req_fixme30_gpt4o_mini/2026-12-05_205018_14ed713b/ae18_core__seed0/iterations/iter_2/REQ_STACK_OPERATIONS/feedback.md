### Requirement Group `[REQ_STACK_OPERATIONS]`
Requirement: The core supports stack push and pop operations for subroutine calls and returns. The stack pointer is incremented on push and decremented on pop. The top of stack registers hold the return address. The stack can also be written directly via the STKPTR and TOS registers. Stack overflow and underflow flags are maintained.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_STACK_OPERATIONS.sv:77: warning: task definition for "test_stack_operations" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_STACK_OPERATIONS.sv:100: error: dut.dwb_we_o is not a valid l-value in tb_REQ_STACK_OPERATIONS.test_stack_operations.
/work/designs/fixme/ae18_core/golden/rtl/ae18_core.v:20:      : dut.dwb_we_o is declared here as wire.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_STACK_OPERATIONS.sv:101: error: dut.dwb_stb_o is not a valid l-value in tb_REQ_STACK_OPERATIONS.test_stack_operations.
/work/designs/fixme/ae18_core/golden/rtl/ae18_core.v:20:      : dut.dwb_stb_o is declared here as wire.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_STACK_OPERATIONS.sv:102: error: dut.dwb_adr_o is not a valid l-value in tb_REQ_STACK_OPERATIONS.test_stack_operations.
/work/designs/fixme/ae18_core/golden/rtl/ae18_core.v:18:      : dut.dwb_adr_o is declared here as wire.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_STACK_OPERATIONS.sv:103: error: dut.dwb_dat_o is not a valid l-value in tb_REQ_STACK_OPERATIONS.test_stack_operations.
/work/designs/fixme/ae18_core/golden/rtl/ae18_core.v:19:      : dut.dwb_dat_o is declared here as wire.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_STACK_OPERATIONS.sv:105: error: dut.dwb_adr_o is not a valid l-value in tb_REQ_STACK_OPERATIONS.test_stack_operations.
/work/designs/fixme/ae18_core/golden/rtl/ae18_core.v:18:      : dut.dwb_adr_o is declared here as wire.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_STACK_OPERATIONS.sv:106: error: dut.dwb_dat_o is not a valid l-value in tb_REQ_STACK_OPERATIONS.test_stack_operations.
/work/designs/fixme/ae18_core/golden/rtl/ae18_core.v:19:      : dut.dwb_dat_o is declared here as wire.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_STACK_OPERATIONS.sv:110: error: dut.dwb_we_o is not a valid l-value in tb_REQ_STACK_OPERATIONS.test_stack_operations.
/work/designs/fixme/ae18_core/golden/rtl/ae18_core.v:20:      : dut.dwb_we_o is declared here as wire.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_STACK_OPERATIONS.sv:111: error: dut.dwb_stb_o is not a valid l-value in tb_REQ_STACK_OPERATIONS.test_stack_operations.
/work/designs/fixme/ae18_core/golden/rtl/ae18_core.v:20:      : dut.dwb_stb_o is declared here as wire.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_STACK_OPERATIONS.sv:133: error: dut.dwb_we_o is not a valid l-value in tb_REQ_STACK_OPERATIONS.test_stack_operations.
/work/designs/fixme/ae18_core/golden/rtl/ae18_core.v:20:      : dut.dwb_we_o is declared here as wire.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_STACK_OPERATIONS.sv:134: error: dut.dwb_stb_o is not a valid l-value in tb_REQ_STACK_OPERATIONS.test_stack_operations.
/work/designs/fixme/ae18_core/golden/rtl/ae18_core.v:20:      : dut.dwb_stb_o is declared here as wire.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_STACK_OPERATIONS.sv:135: error: dut.dwb_adr_o is not a valid l-value in tb_REQ_STACK_OPERATIONS.test_stack_operations.
/work/designs/fixme/ae18_core/golden/rtl/ae18_core.v:18:      : dut.dwb_adr_o is declared here as wire.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_STACK_OPERATIONS.sv:136: error: dut.dwb_dat_o is not a valid l-value in tb_REQ_STACK_OPERATIONS.test_stack_operations.
/work/designs/fixme/ae18_core/golden/rtl/ae18_core.v:19:      : dut.dwb_dat_o is declared here as wire.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_STACK_OPERATIONS.sv:138: error: dut.dwb_adr_o is not a valid l-value in tb_REQ_STACK_OPERATIONS.test_stack_operations.
/work/designs/fixme/ae18_core/golden/rtl/ae18_core.v:18:      : dut.dwb_adr_o is declared here as wire.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_STACK_OPERATIONS.sv:139: error: dut.dwb_dat_o is not a valid l-value in tb_REQ_STACK_OPERATIONS.test_stack_operations.
/work/designs/fixme/ae18_core/golden/rtl/ae18_core.v:19:      : dut.dwb_dat_o is declared here as wire.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_STACK_OPERATIONS.sv:143: error: dut.dwb_we_o is not a valid l-value in tb_REQ_STACK_OPERATIONS.test_stack_operations.
/work/designs/fixme/ae18_core/golden/rtl/ae18_core.v:20:      : dut.dwb_we_o is declared here as wire.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_STACK_OPERATIONS.sv:144: error: dut.dwb_stb_o is not a valid l-value in tb_REQ_STACK_OPERATIONS.test_stack_operations.
/work/designs/fixme/ae18_core/golden/rtl/ae18_core.v:20:      : dut.dwb_stb_o is declared here as wire.
16 error(s) during elaboration.
