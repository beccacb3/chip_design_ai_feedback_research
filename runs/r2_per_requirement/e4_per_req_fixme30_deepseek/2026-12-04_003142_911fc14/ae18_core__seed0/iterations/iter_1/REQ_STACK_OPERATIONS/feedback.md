### Requirement Group `[REQ_STACK_OPERATIONS]`
Requirement: The core supports stack push and pop operations for subroutine calls and returns. The stack pointer is incremented on push and decremented on pop. The top of stack registers hold the return address. The stack can also be written directly via the STKPTR and TOS registers. Stack overflow and underflow flags are maintained.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing stack_push...
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_STACK_OPERATIONS.sv:138: FAIL: [REQ_STACK_OPERATIONS] stack_push: STKPTR mismatch. Expected 01, got 00
       Time: 155000 Scope: tb_REQ_STACK_OPERATIONS.check_stkptr
