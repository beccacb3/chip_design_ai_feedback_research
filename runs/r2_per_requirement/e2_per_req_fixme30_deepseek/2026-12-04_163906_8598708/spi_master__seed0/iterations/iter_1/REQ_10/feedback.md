### Requirement Group `[REQ_10]`
Requirement: The data output port drives the output buffer when read is asserted, otherwise it is high-impedance.

### compile feedback
Compilation failed:
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_10.sv:50: warning: task definition for "reset_dut" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_10.sv:85: warning: task definition for "wait_for_transmission" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_10.sv:98: warning: task definition for "test_read_active" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_10.sv:132: warning: task definition for "test_read_inactive" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_10.sv:27: error: reg data; cannot be driven by primitives or continuous assignment.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_10.sv:27: error: Inout port expression must support continuous assignment.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_10.sv:27:      : Port 3 (data) of spi_master is connected to data
2 error(s) during elaboration.
