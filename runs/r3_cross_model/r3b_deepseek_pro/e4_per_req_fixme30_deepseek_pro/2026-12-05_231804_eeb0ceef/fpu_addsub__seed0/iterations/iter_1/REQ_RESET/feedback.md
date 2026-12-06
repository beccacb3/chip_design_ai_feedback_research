### Requirement Group `[REQ_RESET]`
Requirement: When the reset signal is asserted, the module must initialize all internal pipeline registers,
control signals, and the output to their default zero states. This ensures a clean starting
state for subsequent operations.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:70: FAIL: [REQ_RESET] Timeout waiting for ready after operation
       Time: 1225000 Scope: tb_REQ_RESET.run_operation
