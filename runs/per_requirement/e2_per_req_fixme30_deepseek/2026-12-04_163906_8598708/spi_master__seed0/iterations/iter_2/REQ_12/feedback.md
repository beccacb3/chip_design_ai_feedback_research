### Requirement Group `[REQ_12]`
Requirement: The MOSI output is driven high when slave select is deasserted, otherwise it reflects the internal MOSI signal.

### compile feedback
Compilation failed:
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_12.sv:51: warning: task definition for "reset_dut" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_12.sv:71: warning: task definition for "check_mosi_ss_high" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_12.sv:83: warning: task definition for "check_mosi_ss_low" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_12.sv:30: error: reg data; cannot be driven by primitives or continuous assignment.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_12.sv:30: error: Inout port expression must support continuous assignment.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_12.sv:30:      : Port 3 (data) of spi_master is connected to data
2 error(s) during elaboration.
