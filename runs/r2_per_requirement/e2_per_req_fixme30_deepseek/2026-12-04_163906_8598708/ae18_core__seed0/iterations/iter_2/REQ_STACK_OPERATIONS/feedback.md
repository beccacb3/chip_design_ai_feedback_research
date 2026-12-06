### Requirement Group `[REQ_STACK_OPERATIONS]`
Requirement: The core supports stack push and pop operations for subroutine calls and returns. The stack pointer is incremented on push and decremented on pop. The top of stack registers hold the return address. The stack can also be written directly via the STKPTR and TOS registers. Stack overflow and underflow flags are maintained.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing stack_push...
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_STACK_OPERATIONS.sv:169: FAIL: [REQ_STACK_OPERATIONS] CALL should increment STKPTR to 1: expected=01 actual=00
       Time: 145000 Scope: tb_REQ_STACK_OPERATIONS.check_stkptr
