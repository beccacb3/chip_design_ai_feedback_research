### Requirement Group `[REQ_ALU_OUTPUT_SELECTION]`
Requirement: The ALU output DO is updated on the rising clock edge. On reset, DO is cleared. Otherwise, DO selects from
X (addition result), V (logical result), S (shift/rotate result), or U (bit manipulation result) based on
D_Sel (ALU_Op[7:6]).


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/p16c5x_alu__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_OUTPUT_SELECTION.sv:91: FAIL: [REQ_ALU_OUTPUT_SELECTION] Expected DO = 08, got 05
       Time: 30000 Scope: tb_REQ_ALU_OUTPUT_SELECTION.check_output
