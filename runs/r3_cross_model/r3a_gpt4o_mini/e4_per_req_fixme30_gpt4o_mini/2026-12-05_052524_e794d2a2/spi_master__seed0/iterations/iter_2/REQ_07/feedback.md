### Requirement Group `[REQ_07]`
Requirement: During busy state, on the appropriate SPI clock phase, data is shifted in from MISO and shifted out through the shift register, with the bit order determining the direction of shifting.

### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_07.sv:80: warning: task definition for "test_msb_shift_miso_0" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_07.sv:97: warning: task definition for "test_msb_shift_miso_1" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_07.sv:115: warning: task definition for "test_lsb_shift_miso_0" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_07.sv:132: warning: task definition for "test_lsb_shift_miso_1" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_07.sv:29: error: reg data; cannot be driven by primitives or continuous assignment.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_07.sv:29: error: Inout port expression must support continuous assignment.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_07.sv:29:      : Port 3 (data) of spi_master is connected to data
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_07.sv:37: error: reg ss; cannot be driven by primitives or continuous assignment.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_07.sv:37: error: Output port expression must support continuous assignment.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_07.sv:37:      : Port 11 (ss) of spi_master is connected to ss
4 error(s) during elaboration.
