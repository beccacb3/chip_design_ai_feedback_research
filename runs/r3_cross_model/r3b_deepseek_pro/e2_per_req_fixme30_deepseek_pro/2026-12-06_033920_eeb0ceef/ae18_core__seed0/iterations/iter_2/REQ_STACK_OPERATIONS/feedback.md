### Requirement Group `[REQ_STACK_OPERATIONS]`
Requirement: The core supports stack push and pop operations for subroutine calls and returns. The stack pointer is incremented on push and decremented on pop. The top of stack registers hold the return address. The stack can also be written directly via the STKPTR and TOS registers. Stack overflow and underflow flags are maintained.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
TEST 1: Stack Push via CALL
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_STACK_OPERATIONS.sv:330: FAIL: [REQ_STACK_OPERATIONS] TEST1: Expected STKPTR=1 after CALL, got 00
       Time: 1045000 Scope: tb_REQ_STACK_OPERATIONS
