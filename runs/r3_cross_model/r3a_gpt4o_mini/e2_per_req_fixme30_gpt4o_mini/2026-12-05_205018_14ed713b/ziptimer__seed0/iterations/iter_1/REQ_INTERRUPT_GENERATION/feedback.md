### Requirement Group `[REQ_INTERRUPT_GENERATION]`
Requirement: Generates an interrupt when the running timer reaches its terminal count with clock enable asserted. Reset and disabled clock enable clear the interrupt. The RTL does not directly clear the interrupt on every Wishbone write.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ziptimer__seed0/iterations/iter_0/req_tbs/tb_REQ_INTERRUPT_GENERATION.sv:105: FAIL: [REQ_INTERRUPT_GENERATION] Write operation not acknowledged.
       Time: 40000 Scope: tb_REQ_INTERRUPT_GENERATION.write_timer
