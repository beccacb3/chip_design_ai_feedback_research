### Requirement Group `[REQ_INTERRUPT_HANDLING]`
Requirement: The core handles interrupts from two priority levels (high and low). Interrupt requests are synchronized and filtered. When an interrupt is enabled and pending, the core transitions to the interrupt service routine state, saves the current context, and jumps to the appropriate interrupt vector. On return from interrupt, the context is restored.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INTERRUPT_HANDLING.sv:120: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INTERRUPT_HANDLING.sv:120: error: Malformed event control expression.
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INTERRUPT_HANDLING.sv:120: error: Invalid event control.
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INTERRUPT_HANDLING.sv:161: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INTERRUPT_HANDLING.sv:161: error: Malformed event control expression.
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INTERRUPT_HANDLING.sv:161: error: Invalid event control.
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INTERRUPT_HANDLING.sv:163: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INTERRUPT_HANDLING.sv:163: error: Malformed event control expression.
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INTERRUPT_HANDLING.sv:163: error: Invalid event control.
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INTERRUPT_HANDLING.sv:157: warning: task definition for "apply_reset" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INTERRUPT_HANDLING.sv:185: warning: task definition for "wait_iwb_stb" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INTERRUPT_HANDLING.sv:190: warning: task definition for "wait_dwb_stb" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INTERRUPT_HANDLING.sv:268: warning: task definition for "setup_basic_program" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INTERRUPT_HANDLING.sv:285: warning: task definition for "setup_high_isr" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INTERRUPT_HANDLING.sv:300: warning: task definition for "setup_low_isr" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INTERRUPT_HANDLING.sv:310: warning: task definition for "test_high_interrupt_pending" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INTERRUPT_HANDLING.sv:363: warning: task definition for "test_low_interrupt_pending" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INTERRUPT_HANDLING.sv:410: warning: task definition for "test_high_interrupt_active" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INTERRUPT_HANDLING.sv:467: warning: task definition for "test_low_interrupt_active" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INTERRUPT_HANDLING.sv:545: warning: task definition for "test_interrupt_return" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INTERRUPT_HANDLING.sv:650: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INTERRUPT_HANDLING.sv:650: error: malformed statement
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INTERRUPT_HANDLING.sv:614: warning: task definition for "test_interrupt_call_save" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INTERRUPT_HANDLING.sv:669: warning: task definition for "test_simultaneous_interrupts" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INTERRUPT_HANDLING.sv:732: warning: task definition for "test_interrupt_disabled" has an empty port declaration list!
