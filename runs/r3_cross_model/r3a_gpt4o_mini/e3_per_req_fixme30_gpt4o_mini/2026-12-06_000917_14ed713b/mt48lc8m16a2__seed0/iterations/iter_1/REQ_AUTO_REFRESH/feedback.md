### Requirement Group `[REQ_AUTO_REFRESH]`
Requirement: The SDRAM must recognize auto-refresh commands and support refresh operation subject to bank state and timing constraints.

### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_AUTO_REFRESH.sv:79: warning: task definition for "precharge_all_banks" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_AUTO_REFRESH.sv:99: warning: task definition for "issue_refresh" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_AUTO_REFRESH.sv:111: warning: task definition for "check_refresh_all_banks_precharged" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_AUTO_REFRESH.sv:132: warning: task definition for "check_refresh_with_active_bank" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_AUTO_REFRESH.sv:51: error: Dq Unable to assign to unresolved wires.
1 error(s) during elaboration.
