### Requirement Group `[REQ_INTERRUPT_GENERATION]`
Requirement: Generates an interrupt when the running timer reaches its terminal count with clock enable asserted. Reset and disabled clock enable clear the interrupt. The RTL does not directly clear the interrupt on every Wishbone write.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ziptimer__seed0/iterations/iter_0/req_tbs/tb_REQ_INTERRUPT_GENERATION.sv:77: FAIL: [REQ_INTERRUPT_GENERATION] Interrupt interrupt asserted with CE high, no write: expected 1, got 0
       Time: 250000 Scope: tb_REQ_INTERRUPT_GENERATION.check_int
