### Requirement Group `[REQ_ALU_ADDITION]`
Requirement: The ALU performs addition of A, Y (B or inverted B), and carry-in C_In. The addition is split into lower nibble
(bits 3:0) and upper nibble (bits 7:4). The lower nibble produces digit carry C3, and the upper nibble produces
carry C7. The full 8-bit sum is available in X.


### compile feedback
Compilation failed:
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_ADDITION.sv:39: warning: task definition for "apply_reset" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_ADDITION.sv:28: error: reg W; cannot be driven by primitives or continuous assignment.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_ADDITION.sv:28: error: Output port expression must support continuous assignment.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_ADDITION.sv:28:      : Port 11 (W) of P16C5x_ALU is connected to W
2 error(s) during elaboration.
