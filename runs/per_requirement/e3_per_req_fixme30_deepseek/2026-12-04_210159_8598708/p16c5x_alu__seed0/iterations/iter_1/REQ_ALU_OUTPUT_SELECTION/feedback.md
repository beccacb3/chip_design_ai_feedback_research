### Requirement Group `[REQ_ALU_OUTPUT_SELECTION]`
Requirement: The ALU output DO is updated on the rising clock edge. On reset, DO is cleared. Otherwise, DO selects from
X (addition result), V (logical result), S (shift/rotate result), or U (bit manipulation result) based on
D_Sel (ALU_Op[7:6]).


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_ALU_OUTPUT_SELECTION tests...
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_OUTPUT_SELECTION.sv:72: FAIL: [REQ_ALU_OUTPUT_SELECTION] Reset did not clear DO. Expected 0x00, got 0xxx
       Time: 6000 Scope: tb_REQ_ALU_OUTPUT_SELECTION.test_reset_active
