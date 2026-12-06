### Requirement Group `[REQ_AUTO_REFRESH]`
Requirement: The SDRAM must recognize auto-refresh commands and support refresh operation subject to bank state and timing constraints.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Running test_refresh_all_banks_precharged...
at time       355 ns ERROR: all banks must be Precharge before Load Mode Register
at time       395 ns ERROR: All banks must be Precharge before Auto Refresh
at time       575 ns ERROR: tWR violation during Precharge bank 0
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_AUTO_REFRESH.sv:204: FAIL: [REQ_AUTO_REFRESH] Data integrity failed after auto-refresh with all banks precharged. Expected 16'hABCD, got zzzz
       Time: 690000 Scope: tb_REQ_AUTO_REFRESH.test_refresh_all_banks_precharged
