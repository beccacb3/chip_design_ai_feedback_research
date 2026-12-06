### Requirement Group `[REQ_07]`
Requirement: During busy state, on the appropriate SPI clock phase, data is shifted in from MISO and shifted out through the shift register, with the bit order determining the direction of shifting.

### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_07.sv:29: error: reg data; cannot be driven by primitives or continuous assignment.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_07.sv:29: error: Inout port expression must support continuous assignment.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_07.sv:29:      : Port 3 (data) of spi_master is connected to data
2 error(s) during elaboration.
