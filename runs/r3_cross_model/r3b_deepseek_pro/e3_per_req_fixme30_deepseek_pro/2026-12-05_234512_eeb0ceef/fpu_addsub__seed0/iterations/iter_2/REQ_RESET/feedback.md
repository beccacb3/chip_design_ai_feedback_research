### Requirement Group `[REQ_RESET]`
Requirement: When the reset signal is asserted, the module must initialize all internal pipeline registers,
control signals, and the output to their default zero states. This ensures a clean starting
state for subsequent operations.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Checking reset_asserted...
Checking reset_without_enable...
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fpu_addsub__seed0/iterations/iter_1/req_tbs/tb_REQ_RESET.sv:79: FAIL: [REQ_RESET] Operation did not complete (ready not asserted) within timeout
       Time: 590000 Scope: tb_REQ_RESET.run_operation_and_check
