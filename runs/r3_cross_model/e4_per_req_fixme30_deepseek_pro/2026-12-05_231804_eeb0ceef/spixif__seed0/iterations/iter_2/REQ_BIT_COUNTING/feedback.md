### Requirement Group `[REQ_BIT_COUNTING]`
Requirement: The bit counter BitCnt tracks the progress of the SPI transfer. It is reset to 7 when a new transfer starts (Ld) or when the terminal count is reached. It decrements on each CE_BitCnt event. The terminal count TC_BitCnt is asserted when the counter reaches zero.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
--- Test: bit_counter_reset ---
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_BIT_COUNTING.sv:124: FAIL: [REQ_BIT_COUNTING] Timeout waiting for SCK rising edge
       Time: 10075000 Scope: tb_REQ_BIT_COUNTING.wait_sck_edge
