### Requirement Group `[REQ_12]`
Requirement: The MOSI output is driven high when slave select is deasserted, otherwise it reflects the internal MOSI signal.

### compile feedback
Compilation failed:
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_12.sv:29: error: reg data; cannot be driven by primitives or continuous assignment.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_12.sv:29: error: Inout port expression must support continuous assignment.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_12.sv:29:      : Port 3 (data) of spi_master is connected to data
2 error(s) during elaboration.
