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
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_AXI_AW_CHANNEL.sv:203: FAIL: [REQ_AXI_AW_CHANNEL] awready still asserted after handshake
       Time: 36000 Scope: tb_REQ_AXI_AW_CHANNEL.test_aw_handshake
