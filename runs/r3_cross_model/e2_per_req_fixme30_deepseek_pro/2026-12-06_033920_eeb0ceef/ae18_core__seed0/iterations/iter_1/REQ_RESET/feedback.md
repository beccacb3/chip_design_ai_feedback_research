### Requirement Group `[REQ_RESET]`
Requirement: The core must initialize all internal state on reset. This includes the watchdog timer, PRNG, interrupt flags, FSM state, instruction fetch pipeline, data bus control, program counter, status flags, working register, bank select register, FSRs, product registers, table pointer, table latch, stack pointer, and stack-related registers. The reset output wb_rst_o is asserted (high) while the internal reset is active.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:334: error: The expression '$sformatf("wb_rst_o during reset iteration %0d", i)' cannot be implicitly cast to the target type.
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:341: error: The expression '$sformatf("wb_rst_o after reset iteration %0d", i)' cannot be implicitly cast to the target type.
2 error(s) during elaboration.
