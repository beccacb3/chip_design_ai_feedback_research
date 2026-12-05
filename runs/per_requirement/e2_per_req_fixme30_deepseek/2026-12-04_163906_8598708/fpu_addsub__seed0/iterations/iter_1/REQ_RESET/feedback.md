### Requirement Group `[REQ_RESET]`
Requirement: When the reset signal is asserted, the module must initialize all internal pipeline registers,
control signals, and the output to their default zero states. This ensures a clean starting
state for subsequent operations.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing reset_asserted scenario...
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:208: FAIL: [REQ_RESET] output not zero during reset
       Time: 15000 Scope: tb_REQ_RESET
