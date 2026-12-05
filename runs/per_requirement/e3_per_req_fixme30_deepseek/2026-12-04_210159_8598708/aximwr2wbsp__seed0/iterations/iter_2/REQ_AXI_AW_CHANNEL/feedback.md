### Requirement Group `[REQ_AXI_AW_CHANNEL]`
Requirement: The module must accept AXI write address and control information when
awready and awvalid are both asserted. The address, ID, and burst
increment flag are captured into the address FIFO. The burst length is
loaded into the length counter, and the filling flag is set if the
burst length is non-zero. The address FIFO write pointer advances on
each accepted address. The address FIFO must not overflow.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing AW handshake...
Testing AW burst length zero...
Testing AW burst length non-zero...
Testing AW FIFO not full...
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/aximwr2wbsp__seed0/iterations/iter_1/req_tbs/tb_REQ_AXI_AW_CHANNEL.sv:167: FAIL: [REQ_AXI_AW_CHANNEL] Wishbone transaction timeout
       Time: 525000 Scope: tb_REQ_AXI_AW_CHANNEL.drain_wb_transaction
