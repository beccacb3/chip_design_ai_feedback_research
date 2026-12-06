### Requirement Group `[REQ_BURST_TERMINATE]`
Requirement: A burst terminate command stops an ongoing burst operation. When issued, the data output
enable is cleared, and the burst terminate command is placed in the pipeline according
to the CAS latency. This requirement verifies that burst termination correctly disables
data output.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
at time      2025 ns ERROR: tRP violation during Auto Refresh
at time      2025 ns ERROR: All banks must be Precharge before Auto Refresh
at time      2035 ns ERROR: tRC violation during Auto Refresh
at time      2035 ns ERROR: All banks must be Precharge before Auto Refresh
at time      2045 ns ERROR: tRC violation during Auto Refresh
at time      2045 ns ERROR: All banks must be Precharge before Auto Refresh
at time      2055 ns ERROR: tRC violation during Auto Refresh
at time      2055 ns ERROR: All banks must be Precharge before Auto Refresh
at time      2065 ns ERROR: tRC violation during Auto Refresh
at time      2065 ns ERROR: All banks must be Precharge before Auto Refresh
at time      2075 ns ERROR: tRC violation during Auto Refresh
at time      2075 ns ERROR: All banks must be Precharge before Auto Refresh
at time      2085 ns ERROR: tRC violation during Auto Refresh
at time      2085 ns ERROR: All banks must be Precharge before Auto Refresh
at time      2095 ns ERROR: tRC violation during Auto Refresh
at time      2095 ns ERROR: All banks must be Precharge before Auto Refresh
at time      2105 ns ERROR: tRC violation during Auto Refresh
at time      2105 ns ERROR: All banks must be Precharge before Auto Refresh
at time      2115 ns ERROR: tRC violation during Auto Refresh
at time      2115 ns ERROR: All banks must be Precharge before Auto Refresh
at time      2125 ns ERROR: tRC violation during Auto Refresh
at time      2125 ns ERROR: All banks must be Precharge before Auto Refresh
at time      2135 ns ERROR: tRC violation during Auto Refresh
at time      2135 ns ERROR: All banks must be Precharge before Auto Refresh
at time      2145 ns ERROR: tRC violation during Auto Refresh
at time      2145 ns ERROR: All banks must be Precharge before Auto Refresh
at time      2155 ns ERROR: tRC violation during Auto Refresh
at time      2155 ns ERROR: All banks must be Precharge before Auto Refresh
at time      2165 ns ERROR: tRC violation during Auto Refresh
at time      2165 ns ERROR: All banks must be Precharge before Auto Refresh
at time      2175 ns ERROR: tRC violation during Auto Refresh
at time      2175 ns ERROR: All banks must be Precharge before Auto Refresh
at time      2185 ns ERROR: all banks must be Precharge before Load Mode Register
at time      2185 ns ERROR: tRC violation during Load Mode Register
at time      2195 ns ERROR: all banks must be Precharge before Load Mode Register
at time      2195 ns ERROR: tRC violation during Load Mode Register
at time      2195 ns ERROR: tMRD violation during Load Mode Register
Test 1: Burst terminate during read burst
at time      2205 ns ERROR: tMRD violation during Activate bank = 0
at time      2205 ns ERROR: tRC violation during Activate bank = 0
at time      2215 ns ERROR: Bank 0 is not Precharged.
at time      2215 ns ERROR: tRC violation during Activate bank = 0
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_BURST_TERMINATE.sv:175: FAIL: [REQ_BURST_TERMINATE] Test1: First read data mismatch. Expected: abcd, Got: zzzz
       Time: 2277000 Scope: tb_REQ_BURST_TERMINATE.$unm_blk_148
