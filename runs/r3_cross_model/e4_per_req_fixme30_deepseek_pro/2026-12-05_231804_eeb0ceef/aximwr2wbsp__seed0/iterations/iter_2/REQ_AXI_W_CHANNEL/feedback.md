### Requirement Group `[REQ_AXI_W_CHANNEL]`
Requirement: The module must accept AXI write data when wready and wvalid are both
asserted. The write data and strobes are captured into the data FIFO,
and the data FIFO write pointer advances on each accepted beat. The
data FIFO must not overflow.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Running test_w_handshake...
PASS: test_w_handshake
Running test_w_data_nonzero...
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_1/req_tbs/tb_REQ_AXI_W_CHANNEL.sv:201: FAIL: [REQ_AXI_W_CHANNEL] Timeout waiting for Wishbone transaction (cyc=0 stb=0 stall=0)
       Time: 100195000 Scope: tb_REQ_AXI_W_CHANNEL.verify_wb_output
