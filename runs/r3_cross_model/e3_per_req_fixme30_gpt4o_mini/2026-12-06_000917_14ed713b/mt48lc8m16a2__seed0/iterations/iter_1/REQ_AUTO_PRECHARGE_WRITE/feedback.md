### Requirement Group `[REQ_AUTO_PRECHARGE_WRITE]`
Requirement: When a write command with auto-precharge is issued, the bank is automatically precharged
after the write burst completes. The precharge occurs when the burst length has been
satisfied and the RAS timing constraint is met, or when an interrupt condition occurs.
This requirement verifies that the bank state is updated to precharged and the
auto-precharge flags are cleared after the write burst.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_AUTO_PRECHARGE_WRITE.sv:92: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_AUTO_PRECHARGE_WRITE.sv:94: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_AUTO_PRECHARGE_WRITE.sv:94: error: Malformed conditional expression.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_AUTO_PRECHARGE_WRITE.sv:92: error: Malformed conditional expression.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_AUTO_PRECHARGE_WRITE.sv:109: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_AUTO_PRECHARGE_WRITE.sv:109: error: malformed statement
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_AUTO_PRECHARGE_WRITE.sv:112: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_AUTO_PRECHARGE_WRITE.sv:112: error: Malformed conditional expression.
