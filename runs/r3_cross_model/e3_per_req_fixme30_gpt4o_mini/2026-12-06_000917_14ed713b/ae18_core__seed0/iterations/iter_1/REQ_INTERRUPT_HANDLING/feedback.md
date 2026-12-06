### Requirement Group `[REQ_INTERRUPT_HANDLING]`
Requirement: The core handles interrupts from two priority levels (high and low). Interrupt requests are synchronized and filtered. When an interrupt is enabled and pending, the core transitions to the interrupt service routine state, saves the current context, and jumps to the appropriate interrupt vector. On return from interrupt, the context is restored.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INTERRUPT_HANDLING.sv:75: warning: task definition for "test_interrupt_handling" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INTERRUPT_HANDLING.sv:80: error: Unable to bind wire/reg/memory `FSM_ISRH' in `tb_REQ_INTERRUPT_HANDLING.test_interrupt_handling'
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INTERRUPT_HANDLING.sv:85: error: Unable to bind wire/reg/memory `FSM_ISRL' in `tb_REQ_INTERRUPT_HANDLING.test_interrupt_handling'
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INTERRUPT_HANDLING.sv:90: error: Unable to bind wire/reg/memory `FSM_ISRH' in `tb_REQ_INTERRUPT_HANDLING.test_interrupt_handling'
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INTERRUPT_HANDLING.sv:95: error: Unable to bind wire/reg/memory `FSM_ISRL' in `tb_REQ_INTERRUPT_HANDLING.test_interrupt_handling'
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INTERRUPT_HANDLING.sv:100: error: Unable to bind wire/reg/memory `FSM_RUN' in `tb_REQ_INTERRUPT_HANDLING.test_interrupt_handling'
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INTERRUPT_HANDLING.sv:106: error: Unable to bind wire/reg/memory `FSM_ISRH' in `tb_REQ_INTERRUPT_HANDLING.test_interrupt_handling'
6 error(s) during elaboration.
