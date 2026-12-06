### Requirement Group `[REQ_AUTO_REFRESH]`
Requirement: The SDRAM must recognize auto-refresh commands and support refresh operation subject to bank state and timing constraints.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Running test_refresh_all_banks_precharged...
at time      2235 ns ERROR: tRP violation during Auto Refresh
at time      2235 ns ERROR: All banks must be Precharge before Auto Refresh
at time      2245 ns ERROR: tRC violation during Auto Refresh
at time      2245 ns ERROR: All banks must be Precharge before Auto Refresh
at time      2255 ns ERROR: tRC violation during Auto Refresh
at time      2255 ns ERROR: All banks must be Precharge before Auto Refresh
at time      2265 ns ERROR: tRC violation during Auto Refresh
at time      2265 ns ERROR: All banks must be Precharge before Auto Refresh
at time      2275 ns ERROR: tRC violation during Auto Refresh
at time      2275 ns ERROR: All banks must be Precharge before Auto Refresh
at time      2285 ns ERROR: tRC violation during Auto Refresh
at time      2285 ns ERROR: All banks must be Precharge before Auto Refresh
at time      2295 ns ERROR: tRC violation during Auto Refresh
at time      2295 ns ERROR: All banks must be Precharge before Auto Refresh
at time      2305 ns ERROR: tRC violation during Auto Refresh
at time      2305 ns ERROR: All banks must be Precharge before Auto Refresh
at time      2315 ns ERROR: tRC violation during Auto Refresh
at time      2315 ns ERROR: All banks must be Precharge before Auto Refresh
at time      2325 ns ERROR: tRC violation during Auto Refresh
at time      2325 ns ERROR: All banks must be Precharge before Auto Refresh
at time      2335 ns ERROR: tRC violation during Auto Refresh
at time      2335 ns ERROR: All banks must be Precharge before Auto Refresh
at time      2345 ns ERROR: tRC violation during Auto Refresh
at time      2345 ns ERROR: All banks must be Precharge before Auto Refresh
at time      2355 ns ERROR: tRC violation during Auto Refresh
at time      2355 ns ERROR: All banks must be Precharge before Auto Refresh
at time      2365 ns ERROR: tRC violation during Auto Refresh
at time      2365 ns ERROR: All banks must be Precharge before Auto Refresh
at time      2375 ns ERROR: tRC violation during Auto Refresh
at time      2375 ns ERROR: All banks must be Precharge before Auto Refresh
at time      2385 ns ERROR: tRC violation during Auto Refresh
at time      2385 ns ERROR: All banks must be Precharge before Auto Refresh
at time      2395 ns ERROR: tRC violation during Auto Refresh
at time      2395 ns ERROR: All banks must be Precharge before Auto Refresh
at time      2405 ns ERROR: tRC violation during Auto Refresh
at time      2405 ns ERROR: All banks must be Precharge before Auto Refresh
at time      2415 ns ERROR: all banks must be Precharge before Load Mode Register
at time      2415 ns ERROR: tRC violation during Load Mode Register
at time      2425 ns ERROR: all banks must be Precharge before Load Mode Register
at time      2425 ns ERROR: tRC violation during Load Mode Register
at time      2425 ns ERROR: tMRD violation during Load Mode Register
at time      2435 ns ERROR: all banks must be Precharge before Load Mode Register
at time      2435 ns ERROR: tRC violation during Load Mode Register
at time      2435 ns ERROR: tMRD violation during Load Mode Register
at time      2445 ns ERROR: all banks must be Precharge before Load Mode Register
at time      2445 ns ERROR: tRC violation during Load Mode Register
at time      2445 ns ERROR: tMRD violation during Load Mode Register
at time      2495 ns ERROR: Bank 0 is not Precharged.
at time      2505 ns ERROR: Bank 0 is not Precharged.
at time      2515 ns ERROR: Bank 0 is not Precharged.
at time      2525 ns ERROR: Bank 0 is not Precharged.
at time      2585 ns ERROR: tWR violation during Precharge bank 0
at time      2625 ns ERROR: Bank 1 is not Precharged.
at time      2635 ns ERROR: Bank 1 is not Precharged.
at time      2645 ns ERROR: Bank 1 is not Precharged.
at time      2655 ns ERROR: Bank 1 is not Precharged.
at time      2665 ns ERROR: Bank 1 is not Precharged.
at time      2725 ns ERROR: tWR violation during Precharge bank 1
at time      2765 ns ERROR: Bank 2 is not Precharged.
at time      2775 ns ERROR: Bank 2 is not Precharged.
at time      2785 ns ERROR: Bank 2 is not Precharged.
at time      2795 ns ERROR: Bank 2 is not Precharged.
at time      2805 ns ERROR: Bank 2 is not Precharged.
at time      2865 ns ERROR: tWR violation during Precharge bank 2
at time      2905 ns ERROR: Bank 3 is not Precharged.
at time      2915 ns ERROR: Bank 3 is not Precharged.
at time      2925 ns ERROR: Bank 3 is not Precharged.
at time      2935 ns ERROR: Bank 3 is not Precharged.
at time      2945 ns ERROR: Bank 3 is not Precharged.
at time      3005 ns ERROR: tWR violation during Precharge bank 3
at time      3045 ns ERROR: tRP violation during Auto Refresh
at time      3055 ns ERROR: tRC violation during Auto Refresh
at time      3065 ns ERROR: tRC violation during Auto Refresh
at time      3075 ns ERROR: tRC violation during Auto Refresh
at time      3085 ns ERROR: tRC violation during Auto Refresh
at time      3095 ns ERROR: tRC violation during Auto Refresh
at time      3105 ns ERROR: tRC violation during Auto Refresh
at time      3115 ns ERROR: tRC violation during Auto Refresh
at time      3125 ns ERROR: tRC violation during Auto Refresh
at time      3135 ns ERROR: tRC violation during Activate bank = 0
at time      3145 ns ERROR: Bank 0 is not Precharged.
at time      3145 ns ERROR: tRC violation during Activate bank = 0
at time      3155 ns ERROR: Bank 0 is not Precharged.
at time      3155 ns ERROR: tRC violation during Activate bank = 0
at time      3165 ns ERROR: Bank 0 is not Precharged.
at time      3165 ns ERROR: tRC violation during Activate bank = 0
at time      3175 ns ERROR: Bank 0 is not Precharged.
at time      3175 ns ERROR: tRC violation during Activate bank = 0
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_AUTO_REFRESH.sv:270: FAIL: [REQ_AUTO_REFRESH] Bank 0 data corrupted after refresh. Expected 16'hAAAA, got 16'hzzzz
       Time: 3220000 Scope: tb_REQ_AUTO_REFRESH.test_refresh_all_banks_precharged
