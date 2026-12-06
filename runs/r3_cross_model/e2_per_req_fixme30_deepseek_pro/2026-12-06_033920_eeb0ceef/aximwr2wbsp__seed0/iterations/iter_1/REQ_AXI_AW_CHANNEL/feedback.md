### Requirement Group `[REQ_AXI_AW_CHANNEL]`
Requirement: The module must accept AXI write address and control information when
awready and awvalid are both asserted. The address, ID, and burst
increment flag are captured into the address FIFO. The burst length is
loaded into the length counter, and the filling flag is set if the
burst length is non-zero. The address FIFO write pointer advances on
each accepted address. The address FIFO must not overflow.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test 1: aw_handshake
Test 2: aw_burst_len_zero
Test 3: aw_burst_len_nonzero
Test 4: aw_fifo_not_full
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_AXI_AW_CHANNEL.sv:331: FAIL: [REQ_AXI_AW_CHANNEL] Simulation timeout
       Time: 100000000 Scope: tb_REQ_AXI_AW_CHANNEL
