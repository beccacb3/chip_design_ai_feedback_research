### Requirement Group `[REQ_STACK_OPERATIONS]`
Requirement: The core supports stack push and pop operations for subroutine calls and returns. The stack pointer is incremented on push and decremented on pop. The top of stack registers hold the return address. The stack can also be written directly via the STKPTR and TOS registers. Stack overflow and underflow flags are maintained.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_STACK_OPERATIONS.sv:73: warning: task definition for "test_stack_operations" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_STACK_OPERATIONS.sv:95: error: dut.dwb_we_o is not a valid l-value in tb_REQ_STACK_OPERATIONS.test_stack_operations.
/work/designs/fixme/ae18_core/golden/rtl/ae18_core.v:20:      : dut.dwb_we_o is declared here as wire.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_STACK_OPERATIONS.sv:96: error: dut.dwb_stb_o is not a valid l-value in tb_REQ_STACK_OPERATIONS.test_stack_operations.
/work/designs/fixme/ae18_core/golden/rtl/ae18_core.v:20:      : dut.dwb_stb_o is declared here as wire.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_STACK_OPERATIONS.sv:97: error: dut.dwb_adr_o is not a valid l-value in tb_REQ_STACK_OPERATIONS.test_stack_operations.
/work/designs/fixme/ae18_core/golden/rtl/ae18_core.v:18:      : dut.dwb_adr_o is declared here as wire.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_STACK_OPERATIONS.sv:98: error: dut.dwb_dat_o is not a valid l-value in tb_REQ_STACK_OPERATIONS.test_stack_operations.
/work/designs/fixme/ae18_core/golden/rtl/ae18_core.v:19:      : dut.dwb_dat_o is declared here as wire.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_STACK_OPERATIONS.sv:100: error: dut.dwb_adr_o is not a valid l-value in tb_REQ_STACK_OPERATIONS.test_stack_operations.
/work/designs/fixme/ae18_core/golden/rtl/ae18_core.v:18:      : dut.dwb_adr_o is declared here as wire.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_STACK_OPERATIONS.sv:101: error: dut.dwb_dat_o is not a valid l-value in tb_REQ_STACK_OPERATIONS.test_stack_operations.
/work/designs/fixme/ae18_core/golden/rtl/ae18_core.v:19:      : dut.dwb_dat_o is declared here as wire.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_STACK_OPERATIONS.sv:103: error: dut.dwb_we_o is not a valid l-value in tb_REQ_STACK_OPERATIONS.test_stack_operations.
/work/designs/fixme/ae18_core/golden/rtl/ae18_core.v:20:      : dut.dwb_we_o is declared here as wire.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_STACK_OPERATIONS.sv:104: error: dut.dwb_stb_o is not a valid l-value in tb_REQ_STACK_OPERATIONS.test_stack_operations.
/work/designs/fixme/ae18_core/golden/rtl/ae18_core.v:20:      : dut.dwb_stb_o is declared here as wire.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_STACK_OPERATIONS.sv:125: error: dut.dwb_we_o is not a valid l-value in tb_REQ_STACK_OPERATIONS.test_stack_operations.
/work/designs/fixme/ae18_core/golden/rtl/ae18_core.v:20:      : dut.dwb_we_o is declared here as wire.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_STACK_OPERATIONS.sv:126: error: dut.dwb_stb_o is not a valid l-value in tb_REQ_STACK_OPERATIONS.test_stack_operations.
/work/designs/fixme/ae18_core/golden/rtl/ae18_core.v:20:      : dut.dwb_stb_o is declared here as wire.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_STACK_OPERATIONS.sv:127: error: dut.dwb_adr_o is not a valid l-value in tb_REQ_STACK_OPERATIONS.test_stack_operations.
/work/designs/fixme/ae18_core/golden/rtl/ae18_core.v:18:      : dut.dwb_adr_o is declared here as wire.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_STACK_OPERATIONS.sv:128: error: dut.dwb_dat_o is not a valid l-value in tb_REQ_STACK_OPERATIONS.test_stack_operations.
/work/designs/fixme/ae18_core/golden/rtl/ae18_core.v:19:      : dut.dwb_dat_o is declared here as wire.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_STACK_OPERATIONS.sv:130: error: dut.dwb_adr_o is not a valid l-value in tb_REQ_STACK_OPERATIONS.test_stack_operations.
/work/designs/fixme/ae18_core/golden/rtl/ae18_core.v:18:      : dut.dwb_adr_o is declared here as wire.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_STACK_OPERATIONS.sv:131: error: dut.dwb_dat_o is not a valid l-value in tb_REQ_STACK_OPERATIONS.test_stack_operations.
/work/designs/fixme/ae18_core/golden/rtl/ae18_core.v:19:      : dut.dwb_dat_o is declared here as wire.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_STACK_OPERATIONS.sv:133: error: dut.dwb_we_o is not a valid l-value in tb_REQ_STACK_OPERATIONS.test_stack_operations.
/work/designs/fixme/ae18_core/golden/rtl/ae18_core.v:20:      : dut.dwb_we_o is declared here as wire.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_STACK_OPERATIONS.sv:134: error: dut.dwb_stb_o is not a valid l-value in tb_REQ_STACK_OPERATIONS.test_stack_operations.
/work/designs/fixme/ae18_core/golden/rtl/ae18_core.v:20:      : dut.dwb_stb_o is declared here as wire.
16 error(s) during elaboration.
