### Requirement Group `[REQ_AXI_W_CHANNEL]`
Requirement: The module must accept AXI write data when wready and wvalid are both
asserted. The write data and strobes are captured into the data FIFO,
and the data FIFO write pointer advances on each accepted beat. The
data FIFO must not overflow.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/aximwr2wbsp__seed0/iterations/iter_1/req_tbs/tb_REQ_AXI_W_CHANNEL.sv:149: FAIL: [REQ_AXI_W_CHANNEL] AXI B response not valid.
       Time: 55000 Scope: tb_REQ_AXI_W_CHANNEL
