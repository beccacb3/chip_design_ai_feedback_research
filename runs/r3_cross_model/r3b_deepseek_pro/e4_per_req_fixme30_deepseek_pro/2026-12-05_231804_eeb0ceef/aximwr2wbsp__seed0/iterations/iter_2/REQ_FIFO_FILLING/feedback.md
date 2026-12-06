### Requirement Group `[REQ_FIFO_FILLING]`
Requirement: When the filling flag is set, the module continues to capture address
and data beats for the current burst. The length counter decrements on
each accepted beat, and the address FIFO pointer advances. The filling
flag is cleared when the last beat of the burst is accepted. The
address is incremented by the burst increment flag on each beat.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test 1: filling_active
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_1/req_tbs/tb_REQ_FIFO_FILLING.sv:294: FAIL: [REQ_FIFO_FILLING] Address mismatch at beat 0. Expected 0x1000, got 0x0
       Time: 85000 Scope: tb_REQ_FIFO_FILLING.drain_and_check_incr
