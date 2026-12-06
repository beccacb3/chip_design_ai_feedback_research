### Requirement Group `[REQ_AUTO_REFRESH]`
Requirement: The SDRAM must recognize auto-refresh commands and support refresh operation subject to bank state and timing constraints.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test: refresh_all_banks_precharged
at time        25 ns ERROR: all banks must be Precharge before Load Mode Register
at time        25 ns ERROR: tRC violation during Load Mode Register
at time        55 ns ERROR: Bank 0 is not Precharged.
at time        55 ns ERROR: tRC violation during Activate bank = 0
at time       105 ns ERROR: tWR violation during Precharge all bank
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_AUTO_REFRESH.sv:172: FAIL: [REQ_AUTO_REFRESH] Data corrupted after auto-refresh with all banks precharged. Expected a5a5, got zzzz
       Time: 266000 Scope: tb_REQ_AUTO_REFRESH.test_refresh_all_banks_precharged
