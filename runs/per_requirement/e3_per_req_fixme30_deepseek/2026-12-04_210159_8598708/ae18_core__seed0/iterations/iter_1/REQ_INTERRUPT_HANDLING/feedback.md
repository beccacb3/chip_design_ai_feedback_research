### Requirement Group `[REQ_INTERRUPT_HANDLING]`
Requirement: The core handles interrupts from two priority levels (high and low). Interrupt requests are synchronized and filtered. When an interrupt is enabled and pending, the core transitions to the interrupt service routine state, saves the current context, and jumps to the appropriate interrupt vector. On return from interrupt, the context is restored.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_INTERRUPT_HANDLING tests...
Checking high interrupt pending...
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INTERRUPT_HANDLING.sv:121: FAIL: [REQ_INTERRUPT_HANDLING] High interrupt not triggering instruction fetch
       Time: 120000 Scope: tb_REQ_INTERRUPT_HANDLING.check_high_interrupt_pending
