### Requirement Group `[REQ_RESET]`
Requirement: When the reset signal is asserted, the module must initialize all internal pipeline registers,
control signals, and the output to their default zero states. This ensures a clean starting
state for subsequent operations.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:68: FAIL: [REQ_RESET] Outputs should not be zero after reset is released.
       Time: 40000 Scope: tb_REQ_RESET
