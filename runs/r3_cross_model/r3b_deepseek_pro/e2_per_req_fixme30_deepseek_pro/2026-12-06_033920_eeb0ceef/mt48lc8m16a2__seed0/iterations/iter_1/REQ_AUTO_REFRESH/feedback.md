### Requirement Group `[REQ_AUTO_REFRESH]`
Requirement: The SDRAM must recognize auto-refresh commands and support refresh operation subject to bank state and timing constraints.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Running test_refresh_all_banks_precharged...
at time       195 ns ERROR: tRP violation during Auto Refresh
at time       195 ns ERROR: All banks must be Precharge before Auto Refresh
at time       205 ns ERROR: tRC violation during Auto Refresh
at time       205 ns ERROR: All banks must be Precharge before Auto Refresh
at time       215 ns ERROR: tRC violation during Auto Refresh
at time       215 ns ERROR: All banks must be Precharge before Auto Refresh
at time       225 ns ERROR: tRC violation during Auto Refresh
at time       225 ns ERROR: All banks must be Precharge before Auto Refresh
at time       235 ns ERROR: tRC violation during Auto Refresh
at time       235 ns ERROR: All banks must be Precharge before Auto Refresh
at time       245 ns ERROR: tRC violation during Auto Refresh
at time       245 ns ERROR: All banks must be Precharge before Auto Refresh
at time       255 ns ERROR: tRC violation during Auto Refresh
at time       255 ns ERROR: All banks must be Precharge before Auto Refresh
at time       265 ns ERROR: tRC violation during Auto Refresh
at time       265 ns ERROR: All banks must be Precharge before Auto Refresh
at time       275 ns ERROR: tRC violation during Auto Refresh
at time       275 ns ERROR: All banks must be Precharge before Auto Refresh
at time       285 ns ERROR: tRC violation during Auto Refresh
at time       285 ns ERROR: All banks must be Precharge before Auto Refresh
at time       295 ns ERROR: tRC violation during Auto Refresh
at time       295 ns ERROR: All banks must be Precharge before Auto Refresh
at time       305 ns ERROR: tRC violation during Auto Refresh
at time       305 ns ERROR: All banks must be Precharge before Auto Refresh
at time       315 ns ERROR: tRC violation during Auto Refresh
at time       315 ns ERROR: All banks must be Precharge before Auto Refresh
at time       325 ns ERROR: tRC violation during Auto Refresh
at time       325 ns ERROR: All banks must be Precharge before Auto Refresh
at time       335 ns ERROR: all banks must be Precharge before Load Mode Register
at time       335 ns ERROR: tRC violation during Load Mode Register
at time       345 ns ERROR: all banks must be Precharge before Load Mode Register
at time       345 ns ERROR: tRC violation during Load Mode Register
at time       345 ns ERROR: tMRD violation during Load Mode Register
at time       355 ns ERROR: tMRD violation during Activate bank = 0
at time       355 ns ERROR: tRC violation during Activate bank = 0
at time       365 ns ERROR: Bank 0 is not Precharged.
at time       365 ns ERROR: tRC violation during Activate bank = 0
at time       375 ns ERROR: Bank 0 is not Precharged.
at time       375 ns ERROR: tRC violation during Activate bank = 0
at time       415 ns ERROR: tWR violation during Precharge bank 0
at time       435 ns ERROR: Bank 1 is not Precharged.
at time       445 ns ERROR: Bank 1 is not Precharged.
at time       455 ns ERROR: Bank 1 is not Precharged.
at time       495 ns ERROR: tWR violation during Precharge bank 1
at time       515 ns ERROR: Bank 2 is not Precharged.
at time       525 ns ERROR: Bank 2 is not Precharged.
at time       535 ns ERROR: Bank 2 is not Precharged.
at time       575 ns ERROR: tWR violation during Precharge bank 2
at time       595 ns ERROR: Bank 3 is not Precharged.
at time       605 ns ERROR: Bank 3 is not Precharged.
at time       615 ns ERROR: Bank 3 is not Precharged.
at time       655 ns ERROR: tWR violation during Precharge bank 3
at time       675 ns ERROR: tRP violation during Auto Refresh
at time       685 ns ERROR: tRC violation during Auto Refresh
at time       695 ns ERROR: tRC violation during Auto Refresh
at time       705 ns ERROR: tRC violation during Auto Refresh
at time       715 ns ERROR: tRC violation during Auto Refresh
at time       725 ns ERROR: tRC violation during Auto Refresh
at time       735 ns ERROR: tRC violation during Auto Refresh
at time       745 ns ERROR: tRC violation during Activate bank = 0
at time       755 ns ERROR: Bank 0 is not Precharged.
at time       755 ns ERROR: tRC violation during Activate bank = 0
at time       765 ns ERROR: Bank 0 is not Precharged.
at time       765 ns ERROR: tRC violation during Activate bank = 0
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_AUTO_REFRESH.sv:239: FAIL: [REQ_AUTO_REFRESH] Bank 0 data corrupted after refresh. Expected 16'hAAAA, got 16'hzzzz
       Time: 800000 Scope: tb_REQ_AUTO_REFRESH.test_refresh_all_banks_precharged
