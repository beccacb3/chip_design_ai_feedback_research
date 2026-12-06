### Requirement Group `[REQ_INTERRUPT_HANDLING]`
Requirement: The core handles interrupts from two priority levels (high and low). Interrupt requests are synchronized and filtered. When an interrupt is enabled and pending, the core transitions to the interrupt service routine state, saves the current context, and jumps to the appropriate interrupt vector. On return from interrupt, the context is restored.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
========================================
REQ_INTERRUPT_HANDLING Testbench
========================================
Test 1: High priority interrupt pending and servicing
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INTERRUPT_HANDLING.sv:217: FAIL: [REQ_INTERRUPT_HANDLING] Timeout waiting for vector access: High priority interrupt vector not accessed
       Time: 455000 Scope: tb_REQ_INTERRUPT_HANDLING.check_vector_access
