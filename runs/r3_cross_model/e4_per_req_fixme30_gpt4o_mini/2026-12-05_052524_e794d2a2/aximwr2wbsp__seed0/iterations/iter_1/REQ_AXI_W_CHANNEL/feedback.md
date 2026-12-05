### Requirement Group `[REQ_AXI_W_CHANNEL]`
Requirement: The module must accept AXI write data when wready and wvalid are both
asserted. The write data and strobes are captured into the data FIFO,
and the data FIFO write pointer advances on each accepted beat. The
data FIFO must not overflow.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_AXI_W_CHANNEL.sv:277: FAIL: [REQ_AXI_W_CHANNEL] W should not be ready during backpressure
       Time: 105000 Scope: tb_REQ_AXI_W_CHANNEL.test_w_backpressure
