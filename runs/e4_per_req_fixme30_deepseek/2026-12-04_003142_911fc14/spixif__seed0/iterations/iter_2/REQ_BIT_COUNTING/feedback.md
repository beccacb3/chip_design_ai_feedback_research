### Requirement Group `[REQ_BIT_COUNTING]`
Requirement: The bit counter BitCnt tracks the progress of the SPI transfer. It is reset to 7 when a new transfer starts (Ld) or when the terminal count is reached. It decrements on each CE_BitCnt event. The terminal count TC_BitCnt is asserted when the counter reaches zero.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_BIT_COUNTING tests...
  [TEST] bit_counter_reset
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_BIT_COUNTING.sv:89: FAIL: [REQ_BIT_COUNTING] FRE not asserted after transfer completion
       Time: 255000 Scope: tb_REQ_BIT_COUNTING.test_bit_counter_reset
