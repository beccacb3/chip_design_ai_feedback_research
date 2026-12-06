### Requirement Group `[REQ_AUTO_PRECHARGE_WRITE]`
Requirement: When a write command with auto-precharge is issued, the bank is automatically precharged
after the write burst completes. The precharge occurs when the burst length has been
satisfied and the RAS timing constraint is met, or when an interrupt condition occurs.
This requirement verifies that the bank state is updated to precharged and the
auto-precharge flags are cleared after the write burst.


### compile feedback
Compilation failed:
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_AUTO_PRECHARGE_WRITE.sv:40: warning: task definition for "initialize_dut" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_AUTO_PRECHARGE_WRITE.sv:71: warning: task definition for "load_mode_register" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_AUTO_PRECHARGE_WRITE.sv:27: error: reg Dq; cannot be driven by primitives or continuous assignment.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_AUTO_PRECHARGE_WRITE.sv:27: error: Inout port expression must support continuous assignment.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_AUTO_PRECHARGE_WRITE.sv:27:      : Port 1 (Dq) of mt48lc8m16a2 is connected to Dq
2 error(s) during elaboration.
