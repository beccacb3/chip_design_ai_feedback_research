### Requirement Group `[REQ_STACK_OPERATIONS]`
Requirement: The core supports stack push and pop operations for subroutine calls and returns. The stack pointer is incremented on push and decremented on pop. The top of stack registers hold the return address. The stack can also be written directly via the STKPTR and TOS registers. Stack overflow and underflow flags are maintained.


### compile feedback
Compilation failed:
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_STACK_OPERATIONS.sv:154: warning: task definition for "reset_dut" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_STACK_OPERATIONS.sv:225: warning: task definition for "wait_fetch" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_STACK_OPERATIONS.sv:282: warning: task definition for "test_stack_push" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_STACK_OPERATIONS.sv:310: warning: task definition for "test_stack_pop" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_STACK_OPERATIONS.sv:336: warning: task definition for "test_stack_write_stkptr" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_STACK_OPERATIONS.sv:351: warning: task definition for "test_stack_write_tos" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_STACK_OPERATIONS.sv:386: syntax error
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_STACK_OPERATIONS.sv:386: error: malformed statement
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_STACK_OPERATIONS.sv:369: warning: task definition for "test_stack_overflow" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_STACK_OPERATIONS.sv:405: syntax error
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_STACK_OPERATIONS.sv:405: error: malformed statement
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_STACK_OPERATIONS.sv:395: warning: task definition for "test_stack_underflow" has an empty port declaration list!
