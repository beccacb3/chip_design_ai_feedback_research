### Requirement Group `[REQ_INTERRUPT_GENERATION]`
Requirement: Generates an interrupt when the running timer reaches its terminal count with clock enable asserted. Reset and disabled clock enable clear the interrupt. The RTL does not directly clear the interrupt on every Wishbone write.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test: interrupt_asserted
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ziptimer__seed0/iterations/iter_1/req_tbs/tb_REQ_INTERRUPT_GENERATION.sv:84: FAIL: [REQ_INTERRUPT_GENERATION] Interrupt check failed: Interrupt should be asserted when timer reaches zero. Expected 1, got 0
       Time: 170000 Scope: tb_REQ_INTERRUPT_GENERATION.check_int
