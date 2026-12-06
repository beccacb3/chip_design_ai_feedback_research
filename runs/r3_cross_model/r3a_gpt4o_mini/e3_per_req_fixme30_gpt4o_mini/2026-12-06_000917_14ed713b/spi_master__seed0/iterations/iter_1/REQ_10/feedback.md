### Requirement Group `[REQ_10]`
Requirement: The data output port drives the output buffer when read is asserted, otherwise it is high-impedance.

### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_10.sv:30: error: reg data; cannot be driven by primitives or continuous assignment.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_10.sv:30: error: Inout port expression must support continuous assignment.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_10.sv:30:      : Port 3 (data) of spi_master is connected to data
2 error(s) during elaboration.
