### Requirement Group `[REQ_INTERRUPT_GENERATION]`
Requirement: Generates an interrupt when the running timer reaches its terminal count with clock enable asserted. Reset and disabled clock enable clear the interrupt. The RTL does not directly clear the interrupt on every Wishbone write.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_INTERRUPT_GENERATION tests...
  Testing interrupt_asserted scenario...
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ziptimer__seed0/iterations/iter_1/req_tbs/tb_REQ_INTERRUPT_GENERATION.sv:111: FAIL: [REQ_INTERRUPT_GENERATION] After 1 cycle - Expected value=2, got=1
       Time: 120000 Scope: tb_REQ_INTERRUPT_GENERATION.check_value
