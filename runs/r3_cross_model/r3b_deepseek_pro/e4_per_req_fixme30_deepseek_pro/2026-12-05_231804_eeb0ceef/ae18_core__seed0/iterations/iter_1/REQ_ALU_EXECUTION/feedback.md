### Requirement Group `[REQ_ALU_EXECUTION]`
Requirement: The core executes arithmetic and logical operations on the fetched operands. Supported operations include add, add with carry, subtract, subtract with borrow, negate, rotate left/right with/without carry, swap, AND, OR, XOR, and multiply. The result is stored in rRESULT and the carry flag is computed for operations that affect it.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
==============================================
Starting REQ_ALU_EXECUTION Testbench
==============================================
Test: ALU ADD
Warning: Timeout after 50 cycles
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_EXECUTION.sv:198: FAIL: [REQ_ALU_EXECUTION] ADD flags 0x00+0x00: STATUS mismatch. Expected 0x04, got 0x00
       Time: 795000 Scope: tb_REQ_ALU_EXECUTION.check_status
