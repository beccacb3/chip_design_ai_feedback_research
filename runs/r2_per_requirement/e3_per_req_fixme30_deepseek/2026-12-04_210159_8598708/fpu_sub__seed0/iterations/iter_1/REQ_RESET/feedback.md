### Requirement Group `[REQ_RESET]`
Requirement: When the reset signal is asserted, all internal registers and output registers
of the fpu_sub module are cleared to zero, initializing the module to a known
state. This includes operand decomposition registers, comparison flags,
alignment registers, subtraction registers, normalization shift registers,
and final output registers.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing reset_asserted scenario (enable=0)
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/fpu_sub__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:118: FAIL: [REQ_RESET] Internal state not properly reset in reset_asserted - expected negative sign, got 0
       Time: 256000 Scope: tb_REQ_RESET.check_internal_state_reset
