### Requirement Group `[REQ_RESET]`
Requirement: When the reset signal is asserted, all internal registers and output registers
of the fpu_sub module are cleared to zero, initializing the module to a known
state. This includes operand decomposition registers, comparison flags,
alignment registers, subtraction registers, normalization shift registers,
and final output registers.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/fpu_sub__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:61: FAIL: [REQ_RESET] sign should be 0 after reset
       Time: 5000 Scope: tb_REQ_RESET.reset_asserted
