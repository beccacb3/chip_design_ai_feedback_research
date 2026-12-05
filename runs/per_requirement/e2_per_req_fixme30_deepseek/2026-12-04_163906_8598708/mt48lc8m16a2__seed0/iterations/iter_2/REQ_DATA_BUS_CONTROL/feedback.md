### Requirement Group `[REQ_DATA_BUS_CONTROL]`
Requirement: The bidirectional data bus is driven by the DQ register during read operations and
receives data during write operations. When data output is disabled, the DQ bus is
placed in high-impedance state. The data bus is also masked according to the DQM
signals during both read and write operations. This requirement verifies that the
data bus is correctly driven, tri-stated, and masked.


### compile feedback
Compilation failed:
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_BUS_CONTROL.sv:53: warning: task definition for "init_sdram" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_BUS_CONTROL.sv:23: error: reg Dq; cannot be driven by primitives or continuous assignment.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_BUS_CONTROL.sv:23: error: Inout port expression must support continuous assignment.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_DATA_BUS_CONTROL.sv:23:      : Port 1 (Dq) of mt48lc8m16a2 is connected to Dq
2 error(s) during elaboration.
