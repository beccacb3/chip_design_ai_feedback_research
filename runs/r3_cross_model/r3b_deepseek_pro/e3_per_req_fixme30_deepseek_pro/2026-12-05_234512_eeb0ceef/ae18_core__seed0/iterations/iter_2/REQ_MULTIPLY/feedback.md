### Requirement Group `[REQ_MULTIPLY]`
Requirement: The core supports 8x8 unsigned multiplication. The product is stored in the PRODH and PRODL registers. The product registers can also be written directly through their SFR addresses.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
========================================
Starting REQ_MULTIPLY tests
========================================
TEST: multiply_zero_operand
TEST: multiply_nonzero_operands
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_MULTIPLY.sv:259: FAIL: [REQ_MULTIPLY] PRODL mismatch: expected 0x0f, got 0x00
       Time: 3795000 Scope: tb_REQ_MULTIPLY.check_prod_regs
