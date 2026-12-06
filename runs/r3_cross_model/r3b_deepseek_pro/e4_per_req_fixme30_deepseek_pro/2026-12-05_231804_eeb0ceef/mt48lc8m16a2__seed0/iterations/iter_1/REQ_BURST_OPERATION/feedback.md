### Requirement Group `[REQ_BURST_OPERATION]`
Requirement: Burst operations sequence through consecutive column addresses after an initial read or
write command. The burst length is determined by the mode register, and the column
address advances sequentially or interleaved based on the burst type. The burst
terminates when the burst counter reaches the programmed burst length, disabling data
input and output. This requirement verifies that burst addressing and termination
operate correctly for all supported burst lengths.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
at time       215 ns ERROR: tRP violation during Auto Refresh
at time       215 ns ERROR: All banks must be Precharge before Auto Refresh
at time       225 ns ERROR: tRC violation during Auto Refresh
at time       225 ns ERROR: All banks must be Precharge before Auto Refresh
at time       235 ns ERROR: all banks must be Precharge before Load Mode Register
at time       235 ns ERROR: tRC violation during Load Mode Register
Starting REQ_BURST_OPERATION tests...
Test: Burst Length 1, Sequential, Write then Read
at time       255 ns ERROR: all banks must be Precharge before Load Mode Register
at time       255 ns ERROR: tRC violation during Load Mode Register
at time       275 ns ERROR: tRC violation during Activate bank = 0
at time       345 ns ERROR: tWR violation during Precharge bank 0
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_BURST_OPERATION.sv:308: FAIL: [REQ_BURST_OPERATION] Write/Read burst verify failed. Burst len=1, type= sequential, index=0. Expected a000, got zzzz
       Time: 415000 Scope: tb_REQ_BURST_OPERATION.test_burst_config
