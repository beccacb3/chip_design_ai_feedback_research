### Requirement Group `[REQ_10]`
Requirement: The data output port drives the output buffer when read is asserted, otherwise it is high-impedance.

### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_10.sv:29: error: reg data; cannot be driven by primitives or continuous assignment.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_10.sv:29: error: Inout port expression must support continuous assignment.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_10.sv:29:      : Port 3 (data) of spi_master is connected to data
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_10.sv:63: error: ss is not a valid l-value in tb_REQ_10.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_10.sv:37:      : ss is declared here as wire.
3 error(s) during elaboration.
