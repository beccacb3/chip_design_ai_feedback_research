### Requirement Group `[REQ_BIT_COUNTING]`
Requirement: The bit counter BitCnt tracks the progress of the SPI transfer. It is reset to 7 when a new transfer starts (Ld) or when the terminal count is reached. It decrements on each CE_BitCnt event. The terminal count TC_BitCnt is asserted when the counter reaches zero.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_BIT_COUNTING.sv:109: FAIL: [REQ_BIT_COUNTING] Bit counter did not decrement correctly.
       Time: 250000 Scope: tb_REQ_BIT_COUNTING.test_bit_counter_decrement
