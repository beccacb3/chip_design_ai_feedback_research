### Requirement Group `[REQ_BIT_COUNTING]`
Requirement: The bit counter BitCnt tracks the progress of the SPI transfer. It is reset to 7 when a new transfer starts (Ld) or when the terminal count is reached. It decrements on each CE_BitCnt event. The terminal count TC_BitCnt is asserted when the counter reaches zero.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_BIT_COUNTING tests
Test 1: bit_counter_reset
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_BIT_COUNTING.sv:97: FAIL: [REQ_BIT_COUNTING] FWE not asserted after transfer
       Time: 226000 Scope: tb_REQ_BIT_COUNTING.test_bit_counter_reset
