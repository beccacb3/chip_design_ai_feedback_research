### Requirement Group `[REQ_INTERRUPT_GENERATION]`
Requirement: Generates an interrupt when the running timer reaches its terminal count with clock enable asserted. Reset and disabled clock enable clear the interrupt. The RTL does not directly clear the interrupt on every Wishbone write.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_INTERRUPT_GENERATION tests
  Test: interrupt_asserted
  Test: interrupt_cleared_reset
  Test: interrupt_cleared_no_ce
  Test: interrupt_not_cleared_by_write
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ziptimer__seed0/iterations/iter_1/req_tbs/tb_REQ_INTERRUPT_GENERATION.sv:94: FAIL: [REQ_INTERRUPT_GENERATION] interrupt_not_cleared_by_write - Interrupt not asserted when expected
       Time: 460000 Scope: tb_REQ_INTERRUPT_GENERATION.check_interrupt_asserted
