### Requirement Group `[REQ_RESET]`
Requirement: The core must initialize all internal state on reset. This includes the watchdog timer, PRNG, interrupt flags, FSM state, instruction fetch pipeline, data bus control, program counter, status flags, working register, bank select register, FSRs, product registers, table pointer, table latch, stack pointer, and stack-related registers. The reset output wb_rst_o is asserted (high) while the internal reset is active.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:85: FAIL: [REQ_RESET] wb_rst_o should be high during reset
       Time: 10000 Scope: tb_REQ_RESET.reset_asserted
