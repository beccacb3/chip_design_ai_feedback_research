### Requirement Group `[REQ_AXI_W_CHANNEL]`
Requirement: The module must accept AXI write data when wready and wvalid are both
asserted. The write data and strobes are captured into the data FIFO,
and the data FIFO write pointer advances on each accepted beat. The
data FIFO must not overflow.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test: w_handshake
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/aximwr2wbsp__seed0/iterations/iter_1/req_tbs/tb_REQ_AXI_W_CHANNEL.sv:209: FAIL: [REQ_AXI_W_CHANNEL] Unexpected response ID: 0
       Time: 75000 Scope: tb_REQ_AXI_W_CHANNEL.test_w_handshake
