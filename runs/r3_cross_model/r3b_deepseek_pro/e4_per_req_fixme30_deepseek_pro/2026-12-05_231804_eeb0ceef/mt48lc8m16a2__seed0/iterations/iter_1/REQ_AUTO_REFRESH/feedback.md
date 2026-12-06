### Requirement Group `[REQ_AUTO_REFRESH]`
Requirement: The SDRAM must recognize auto-refresh commands and support refresh operation subject to bank state and timing constraints.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
at time      2035 ns ERROR: All banks must be Precharge before Auto Refresh
at time      2125 ns ERROR: All banks must be Precharge before Auto Refresh
at time      2215 ns ERROR: all banks must be Precharge before Load Mode Register
Test 1: Auto-refresh with all banks precharged
at time      2245 ns ERROR: All banks must be Precharge before Auto Refresh
at time      2405 ns ERROR: Bank 0 is not Precharged.
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_AUTO_REFRESH.sv:203: FAIL: [REQ_AUTO_REFRESH] Data corruption after auto-refresh with all banks precharged. Expected a5a5, got zzzz
       Time: 2465000 Scope: tb_REQ_AUTO_REFRESH
