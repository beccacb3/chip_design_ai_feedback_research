### Requirement Group `[REQ_RESET]`
Requirement: When the reset signal is asserted, all internal registers and output registers
of the fpu_sub module are cleared to zero, initializing the module to a known
state. This includes operand decomposition registers, comparison flags,
alignment registers, subtraction registers, normalization shift registers,
and final output registers.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Running scenario: reset_asserted
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/fpu_sub__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:34: FAIL: [REQ_RESET] sign is not 0 after reset, got x
       Time: 75000 Scope: tb_REQ_RESET.check_reset_outputs
