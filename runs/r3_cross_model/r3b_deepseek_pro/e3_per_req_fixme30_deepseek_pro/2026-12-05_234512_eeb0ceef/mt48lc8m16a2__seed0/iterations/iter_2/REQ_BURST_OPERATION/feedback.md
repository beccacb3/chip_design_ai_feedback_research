### Requirement Group `[REQ_BURST_OPERATION]`
Requirement: Burst operations sequence through consecutive column addresses after an initial read or
write command. The burst length is determined by the mode register, and the column
address advances sequentially or interleaved based on the burst type. The burst
terminates when the burst counter reaches the programmed burst length, disabling data
input and output. This requirement verifies that burst addressing and termination
operate correctly for all supported burst lengths.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
at time       145 ns ERROR: All banks must be Precharge before Auto Refresh
at time       225 ns ERROR: All banks must be Precharge before Auto Refresh
at time       305 ns ERROR: all banks must be Precharge before Load Mode Register
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_BURST_OPERATION.sv:344: FAIL: [REQ_BURST_OPERATION] read_burst_length_1: expected 16'hA5A5, got 16'hzzzz
       Time: 395000 Scope: tb_REQ_BURST_OPERATION.test_read_burst_length_1
