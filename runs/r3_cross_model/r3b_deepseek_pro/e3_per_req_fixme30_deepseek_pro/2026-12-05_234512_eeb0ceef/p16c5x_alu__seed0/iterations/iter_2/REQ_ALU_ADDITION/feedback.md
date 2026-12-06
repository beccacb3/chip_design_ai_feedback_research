### Requirement Group `[REQ_ALU_ADDITION]`
Requirement: The ALU performs addition of A, Y (B or inverted B), and carry-in C_In. The addition is split into lower nibble
(bits 3:0) and upper nibble (bits 7:4). The lower nibble produces digit carry C3, and the upper nibble produces
carry C7. The full 8-bit sum is available in X.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_ALU_ADDITION tests...
Test: lower_nibble_add
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/p16c5x_alu__seed0/iterations/iter_1/req_tbs/tb_REQ_ALU_ADDITION.sv:156: FAIL: [REQ_ALU_ADDITION] DO mismatch: expected 08, got 00 (A=03, Y=00, C_In=0, W=00)
       Time: 120000 Scope: tb_REQ_ALU_ADDITION.check_addition
