### Requirement Group `[REQ_INTERRUPT_HANDLING]`
Requirement: The core handles interrupts from two priority levels (high and low). Interrupt requests are synchronized and filtered. When an interrupt is enabled and pending, the core transitions to the interrupt service routine state, saves the current context, and jumps to the appropriate interrupt vector. On return from interrupt, the context is restored.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_INTERRUPT_HANDLING.sv:73: warning: task definition for "test_interrupt_handling" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_INTERRUPT_HANDLING.sv:111: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_INTERRUPT_HANDLING.sv:111: error: Malformed conditional expression.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_INTERRUPT_HANDLING.sv:120: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_INTERRUPT_HANDLING.sv:120: error: Malformed conditional expression.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_INTERRUPT_HANDLING.sv:117: warning: task definition for "check_interrupt_return" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_INTERRUPT_HANDLING.sv:129: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_INTERRUPT_HANDLING.sv:129: error: Malformed conditional expression.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_INTERRUPT_HANDLING.sv:126: warning: task definition for "check_interrupt_call_save" has an empty port declaration list!
