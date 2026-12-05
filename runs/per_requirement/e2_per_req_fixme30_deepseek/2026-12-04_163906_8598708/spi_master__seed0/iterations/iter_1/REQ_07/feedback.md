### Requirement Group `[REQ_07]`
Requirement: During busy state, on the appropriate SPI clock phase, data is shifted in from MISO and shifted out through the shift register, with the bit order determining the direction of shifting.

### compile feedback
Compilation failed:
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_07.sv:53: warning: task definition for "reset_dut" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_07.sv:69: warning: task definition for "wait_for_busy" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_07.sv:75: warning: task definition for "wait_for_idle" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_07.sv:30: error: reg data; cannot be driven by primitives or continuous assignment.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_07.sv:30: error: Inout port expression must support continuous assignment.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_07.sv:30:      : Port 3 (data) of spi_master is connected to data
2 error(s) during elaboration.
