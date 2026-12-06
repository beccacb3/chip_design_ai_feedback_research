### Requirement Group `[REQ_INTERRUPT_HANDLING]`
Requirement: The core handles interrupts from two priority levels (high and low). Interrupt requests are synchronized and filtered. When an interrupt is enabled and pending, the core transitions to the interrupt service routine state, saves the current context, and jumps to the appropriate interrupt vector. On return from interrupt, the context is restored.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INTERRUPT_HANDLING.sv:95: warning: task definition for "apply_reset" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INTERRUPT_HANDLING.sv:121: warning: task definition for "handle_iwb" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INTERRUPT_HANDLING.sv:146: warning: task definition for "handle_dwb" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INTERRUPT_HANDLING.sv:177: warning: task definition for "check_fsm_run" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INTERRUPT_HANDLING.sv:188: warning: task definition for "load_nop_program" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INTERRUPT_HANDLING.sv:282: warning: task definition for "test_high_interrupt_pending" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INTERRUPT_HANDLING.sv:307: warning: task definition for "test_low_interrupt_pending" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INTERRUPT_HANDLING.sv:332: warning: task definition for "test_high_interrupt_active" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INTERRUPT_HANDLING.sv:364: warning: task definition for "test_low_interrupt_active" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INTERRUPT_HANDLING.sv:401: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INTERRUPT_HANDLING.sv:401: error: malformed statement
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INTERRUPT_HANDLING.sv:390: warning: task definition for "test_interrupt_return" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INTERRUPT_HANDLING.sv:415: warning: task definition for "test_interrupt_call_save" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INTERRUPT_HANDLING.sv:449: warning: task definition for "test_interrupt_priority" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INTERRUPT_HANDLING.sv:489: warning: task definition for "test_interrupt_disabled" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INTERRUPT_HANDLING.sv:515: warning: task definition for "test_interrupt_synchronization" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INTERRUPT_HANDLING.sv:542: warning: task definition for "test_multiple_interrupts" has an empty port declaration list!
