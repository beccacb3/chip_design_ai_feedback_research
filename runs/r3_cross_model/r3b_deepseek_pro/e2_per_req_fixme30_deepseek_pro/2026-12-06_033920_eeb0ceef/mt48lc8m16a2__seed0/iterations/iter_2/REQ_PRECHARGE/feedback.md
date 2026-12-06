### Requirement Group `[REQ_PRECHARGE]`
Requirement: A precharge command deactivates the selected bank or all banks. When A10 is high, all
banks are precharged; when A10 is low, only the bank selected by the bank address is
precharged. The bank state registers are updated to precharged, and timing checkpoints
for RP are recorded. This requirement verifies that precharge correctly updates bank
states for both single-bank and all-bank precharge operations.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
at time      2045 ns ERROR: tRP violation during Auto Refresh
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
at time      2185 ns ERROR: tRC violation during Auto Refresh
at time      2185 ns ERROR: All banks must be Precharge before Auto Refresh
at time      2195 ns ERROR: tRC violation during Auto Refresh
at time      2195 ns ERROR: All banks must be Precharge before Auto Refresh
at time      2205 ns ERROR: tRC violation during Auto Refresh
at time      2205 ns ERROR: All banks must be Precharge before Auto Refresh
at time      2215 ns ERROR: tRC violation during Auto Refresh
at time      2215 ns ERROR: All banks must be Precharge before Auto Refresh
at time      2225 ns ERROR: all banks must be Precharge before Load Mode Register
at time      2225 ns ERROR: tRC violation during Load Mode Register
Test: precharge_all_banks
at time      2235 ns ERROR: all banks must be Precharge before Load Mode Register
at time      2235 ns ERROR: tRC violation during Load Mode Register
at time      2235 ns ERROR: tMRD violation during Load Mode Register
at time      2245 ns ERROR: all banks must be Precharge before Load Mode Register
at time      2245 ns ERROR: tRC violation during Load Mode Register
at time      2245 ns ERROR: tMRD violation during Load Mode Register
at time      2285 ns ERROR: tRP violation during Activate bank 0
at time      2295 ns ERROR: Bank 0 is not Precharged.
at time      2305 ns ERROR: Bank 0 is not Precharged.
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_PRECHARGE.sv:178: FAIL: [REQ_PRECHARGE] precharge_all_banks: Bank 0 data mismatch after precharge all. Expected 0000a000, got zzzz
       Time: 2385000 Scope: tb_REQ_PRECHARGE.$unm_blk_139
