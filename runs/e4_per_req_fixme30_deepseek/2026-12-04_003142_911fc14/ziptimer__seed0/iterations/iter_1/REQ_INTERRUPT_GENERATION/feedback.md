### Requirement Group `[REQ_INTERRUPT_GENERATION]`
Requirement: Generates an interrupt when the running timer reaches its terminal count with clock enable asserted. Reset and disabled clock enable clear the interrupt. The RTL does not directly clear the interrupt on every Wishbone write.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_INTERRUPT_GENERATION tests
  Test: interrupt_asserted
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ziptimer__seed0/iterations/iter_0/req_tbs/tb_REQ_INTERRUPT_GENERATION.sv:154: FAIL: [REQ_INTERRUPT_GENERATION] interrupt_asserted - Timer value not 0 after reaching terminal count
       Time: 120000 Scope: tb_REQ_INTERRUPT_GENERATION.test_interrupt_asserted
