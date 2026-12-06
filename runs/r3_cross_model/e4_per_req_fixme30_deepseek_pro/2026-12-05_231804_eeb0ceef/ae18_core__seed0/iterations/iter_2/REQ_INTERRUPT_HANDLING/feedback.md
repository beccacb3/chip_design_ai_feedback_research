### Requirement Group `[REQ_INTERRUPT_HANDLING]`
Requirement: The core handles interrupts from two priority levels (high and low). Interrupt requests are synchronized and filtered. When an interrupt is enabled and pending, the core transitions to the interrupt service routine state, saves the current context, and jumps to the appropriate interrupt vector. On return from interrupt, the context is restored.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_INTERRUPT_HANDLING.sv:407: error: Cannot "return" from tasks.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_INTERRUPT_HANDLING.sv:378: error: Cannot "return" from tasks.
2 error(s) during elaboration.
