### Requirement Group `[REQ_ALU_EXECUTION]`
Requirement: The core executes arithmetic and logical operations on the fetched operands. Supported operations include add, add with carry, subtract, subtract with borrow, negate, rotate left/right with/without carry, swap, AND, OR, XOR, and multiply. The result is stored in rRESULT and the carry flag is computed for operations that affect it.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
==============================================
Starting REQ_ALU_EXECUTION Testbench
==============================================
Test: ALU ADD
Warning: Timeout after 200 cycles (wreg=0 status=0 prod=0)
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_ALU_EXECUTION.sv:212: FAIL: [REQ_ALU_EXECUTION] ADD 0x00+0x00: WREG mismatch. Expected 0x00, got 0xxx
       Time: 2295000 Scope: tb_REQ_ALU_EXECUTION.check_wreg
