### Requirement Group `[REQ_FIFO_FILLING]`
Requirement: When the filling flag is set, the module continues to capture address
and data beats for the current burst. The length counter decrements on
each accepted beat, and the address FIFO pointer advances. The filling
flag is cleared when the last beat of the burst is accepted. The
address is incremented by the burst increment flag on each beat.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing filling_active...
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_FIFO_FILLING.sv:387: FAIL: [REQ_FIFO_FILLING] Testbench timeout
       Time: 100000000 Scope: tb_REQ_FIFO_FILLING
