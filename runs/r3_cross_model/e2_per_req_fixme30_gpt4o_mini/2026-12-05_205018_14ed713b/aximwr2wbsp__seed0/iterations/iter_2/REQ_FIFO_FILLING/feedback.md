### Requirement Group `[REQ_FIFO_FILLING]`
Requirement: When the filling flag is set, the module continues to capture address
and data beats for the current burst. The length counter decrements on
each accepted beat, and the address FIFO pointer advances. The filling
flag is cleared when the last beat of the burst is accepted. The
address is incremented by the burst increment flag on each beat.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/aximwr2wbsp__seed0/iterations/iter_1/req_tbs/tb_REQ_FIFO_FILLING.sv:148: FAIL: [REQ_FIFO_FILLING] o_axi_bvalid not asserted
       Time: 65000 Scope: tb_REQ_FIFO_FILLING.test_filling_active
