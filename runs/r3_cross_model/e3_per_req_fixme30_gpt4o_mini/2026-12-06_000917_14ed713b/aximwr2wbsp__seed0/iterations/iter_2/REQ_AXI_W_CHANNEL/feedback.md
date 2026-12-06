### Requirement Group `[REQ_AXI_W_CHANNEL]`
Requirement: The module must accept AXI write data when wready and wvalid are both
asserted. The write data and strobes are captured into the data FIFO,
and the data FIFO write pointer advances on each accepted beat. The
data FIFO must not overflow.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/aximwr2wbsp__seed0/iterations/iter_1/req_tbs/tb_REQ_AXI_W_CHANNEL.sv:153: FAIL: [REQ_AXI_W_CHANNEL] FIFO should not be full.
       Time: 35000 Scope: tb_REQ_AXI_W_CHANNEL
