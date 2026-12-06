### Requirement Group `[REQ_BURST_OPERATION]`
Requirement: Burst operations sequence through consecutive column addresses after an initial read or
write command. The burst length is determined by the mode register, and the column
address advances sequentially or interleaved based on the burst type. The burst
terminates when the burst counter reaches the programmed burst length, disabling data
input and output. This requirement verifies that burst addressing and termination
operate correctly for all supported burst lengths.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_BURST_OPERATION.sv:84: FAIL: [REQ_BURST_OPERATION] Read data mismatch at address 0: expected 4, got z
       Time: 100000 Scope: tb_REQ_BURST_OPERATION.burst_read
