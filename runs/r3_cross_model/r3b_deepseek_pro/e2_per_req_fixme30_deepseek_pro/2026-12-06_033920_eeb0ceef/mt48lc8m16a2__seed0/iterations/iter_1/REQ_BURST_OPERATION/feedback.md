### Requirement Group `[REQ_BURST_OPERATION]`
Requirement: Burst operations sequence through consecutive column addresses after an initial read or
write command. The burst length is determined by the mode register, and the column
address advances sequentially or interleaved based on the burst type. The burst
terminates when the burst counter reaches the programmed burst length, disabling data
input and output. This requirement verifies that burst addressing and termination
operate correctly for all supported burst lengths.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
at time    200015 ns ERROR: tRP violation during Auto Refresh
at time    200015 ns ERROR: All banks must be Precharge before Auto Refresh
at time    200105 ns ERROR: All banks must be Precharge before Auto Refresh
at time    200195 ns ERROR: all banks must be Precharge before Load Mode Register
Test: read_burst_length_1
at time    200255 ns ERROR: all banks must be Precharge before Load Mode Register
at time    200355 ns ERROR: tWR violation during Precharge bank 0
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_BURST_OPERATION.sv:361: FAIL: [REQ_BURST_OPERATION] Read burst data mismatch at beat 0. Expected 0x1000, got 0xzzzz at time 200435 ns
       Time: 200435000 Scope: tb_REQ_BURST_OPERATION.test_read_burst
