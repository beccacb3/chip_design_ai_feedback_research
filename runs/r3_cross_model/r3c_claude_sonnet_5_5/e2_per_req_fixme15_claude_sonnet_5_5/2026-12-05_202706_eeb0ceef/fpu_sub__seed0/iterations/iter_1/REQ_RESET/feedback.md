### Requirement Group `[REQ_RESET]`
Requirement: When the reset signal is asserted, all internal registers and output registers
of the fpu_sub module are cleared to zero, initializing the module to a known
state. This includes operand decomposition registers, comparison flags,
alignment registers, subtraction registers, normalization shift registers,
and final output registers.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
note: outputs zero before reset, scenario 0
note: outputs zero before reset, scenario 2
note: outputs zero before reset, scenario 3
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme15_claude_sonnet_5_5/2026-12-05_202706_eeb0ceef/fpu_sub__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:96: FAIL: [REQ_RESET] no activity after reset release
       Time: 1086000 Scope: tb_REQ_RESET
