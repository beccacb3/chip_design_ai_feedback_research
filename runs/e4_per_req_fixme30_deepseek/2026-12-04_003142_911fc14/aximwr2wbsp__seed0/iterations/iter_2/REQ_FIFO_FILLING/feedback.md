### Requirement Group `[REQ_FIFO_FILLING]`
Requirement: When the filling flag is set, the module continues to capture address
and data beats for the current burst. The length counter decrements on
each accepted beat, and the address FIFO pointer advances. The filling
flag is cleared when the last beat of the burst is accepted. The
address is incremented by the burst increment flag on each beat.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test 1: filling_active
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/aximwr2wbsp__seed0/iterations/iter_1/req_tbs/tb_REQ_FIFO_FILLING.sv:184: FAIL: [REQ_FIFO_FILLING] Wishbone address mismatch. Expected 0000100, got 0000040
       Time: 95000 Scope: tb_REQ_FIFO_FILLING.check_wb
