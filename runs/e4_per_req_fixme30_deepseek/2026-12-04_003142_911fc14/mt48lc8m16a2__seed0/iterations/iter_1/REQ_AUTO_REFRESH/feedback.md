### Requirement Group `[REQ_AUTO_REFRESH]`
Requirement: The SDRAM must recognize auto-refresh commands and support refresh operation subject to bank state and timing constraints.

### compile feedback
Compilation failed:
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_AUTO_REFRESH.sv:39: warning: task definition for "initialize_signals" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_AUTO_REFRESH.sv:91: warning: task definition for "precharge_all" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_AUTO_REFRESH.sv:101: warning: task definition for "auto_refresh" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_AUTO_REFRESH.sv:132: warning: task definition for "test_refresh_all_banks_precharged" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_AUTO_REFRESH.sv:177: warning: task definition for "test_refresh_with_active_bank" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_AUTO_REFRESH.sv:26: error: reg Dq; cannot be driven by primitives or continuous assignment.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_AUTO_REFRESH.sv:26: error: Inout port expression must support continuous assignment.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_AUTO_REFRESH.sv:26:      : Port 1 (Dq) of mt48lc8m16a2 is connected to Dq
2 error(s) during elaboration.
