### Requirement Group `[REQ_STACK_OPERATIONS]`
Requirement: The core supports stack push and pop operations for subroutine calls and returns. The stack pointer is incremented on push and decremented on pop. The top of stack registers hold the return address. The stack can also be written directly via the STKPTR and TOS registers. Stack overflow and underflow flags are maintained.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_STACK_OPERATIONS.sv:99: FAIL: [REQ_STACK_OPERATIONS] TOS mismatch on push
       Time: 35000 Scope: tb_REQ_STACK_OPERATIONS.test_stack_operations
