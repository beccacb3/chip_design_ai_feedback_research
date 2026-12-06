### Requirement Group `[REQ_BIT_COUNTING]`
Requirement: The bit counter BitCnt tracks the progress of the SPI transfer. It is reset to 7 when a new transfer starts (Ld) or when the terminal count is reached. It decrements on each CE_BitCnt event. The terminal count TC_BitCnt is asserted when the counter reaches zero.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_BIT_COUNTING.sv:74: FAIL: [REQ_BIT_COUNTING] bit_counter_decrement failed at count 6
       Time: 70000 Scope: tb_REQ_BIT_COUNTING.$ivl_for_loop0
