### Requirement Group `[REQ_06]`
Requirement: During busy state, the prescaler counter increments until it reaches the demultiplexed prescaler value, then resets and increments the SPI clock counter.

### compile feedback
Compilation failed:
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_06.sv:50: warning: task definition for "reset_dut" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_06.sv:84: warning: task definition for "wait_for_busy" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_06.sv:29: error: reg data; cannot be driven by primitives or continuous assignment.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_06.sv:29: error: Inout port expression must support continuous assignment.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_06.sv:29:      : Port 3 (data) of spi_master is connected to data
2 error(s) during elaboration.
