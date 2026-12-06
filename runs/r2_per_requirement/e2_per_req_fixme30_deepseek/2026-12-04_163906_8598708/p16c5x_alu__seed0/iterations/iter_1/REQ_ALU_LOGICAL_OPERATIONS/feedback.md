### Requirement Group `[REQ_ALU_LOGICAL_OPERATIONS]`
Requirement: The ALU performs bitwise logical operations based on LU_Op (ALU_Op[1:0]): NOT A (00), A OR B (01),
A AND B (10), and A XOR B (11). The result is stored in V.


### compile feedback
Compilation failed:
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_LOGICAL_OPERATIONS.sv:41: warning: task definition for "apply_reset" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_LOGICAL_OPERATIONS.sv:28: error: reg W; cannot be driven by primitives or continuous assignment.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_LOGICAL_OPERATIONS.sv:28: error: Output port expression must support continuous assignment.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_LOGICAL_OPERATIONS.sv:28:      : Port 11 (W) of P16C5x_ALU is connected to W
2 error(s) during elaboration.
