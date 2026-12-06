### Requirement Group `[REQ_AUTO_REFRESH]`
Requirement: The SDRAM must recognize auto-refresh commands and support refresh operation subject to bank state and timing constraints.

### compile feedback
Compilation failed:
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_AUTO_REFRESH.sv:27: error: reg Dq; cannot be driven by primitives or continuous assignment.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_AUTO_REFRESH.sv:27: error: Inout port expression must support continuous assignment.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_AUTO_REFRESH.sv:27:      : Port 1 (Dq) of mt48lc8m16a2 is connected to Dq
2 error(s) during elaboration.
