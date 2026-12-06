### Requirement Group `[REQ_07]`
Requirement: During busy state, on the appropriate SPI clock phase, data is shifted in from MISO and shifted out through the shift register, with the bit order determining the direction of shifting.

### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_07.sv:78: warning: task definition for "test_msb_shift_miso_0" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_07.sv:95: warning: task definition for "test_msb_shift_miso_1" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_07.sv:113: warning: task definition for "test_lsb_shift_miso_0" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_07.sv:130: warning: task definition for "test_lsb_shift_miso_1" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_07.sv:120: error: ss is not a valid l-value in tb_REQ_07.test_lsb_shift_miso_0.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_07.sv:36:      : ss is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_07.sv:126: error: ss is not a valid l-value in tb_REQ_07.test_lsb_shift_miso_0.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_07.sv:36:      : ss is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_07.sv:137: error: ss is not a valid l-value in tb_REQ_07.test_lsb_shift_miso_1.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_07.sv:36:      : ss is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_07.sv:144: error: ss is not a valid l-value in tb_REQ_07.test_lsb_shift_miso_1.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_07.sv:36:      : ss is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_07.sv:85: error: ss is not a valid l-value in tb_REQ_07.test_msb_shift_miso_0.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_07.sv:36:      : ss is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_07.sv:91: error: ss is not a valid l-value in tb_REQ_07.test_msb_shift_miso_0.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_07.sv:36:      : ss is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_07.sv:102: error: ss is not a valid l-value in tb_REQ_07.test_msb_shift_miso_1.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_07.sv:36:      : ss is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_07.sv:109: error: ss is not a valid l-value in tb_REQ_07.test_msb_shift_miso_1.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_07.sv:36:      : ss is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_07.sv:28: error: reg data; cannot be driven by primitives or continuous assignment.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_07.sv:28: error: Inout port expression must support continuous assignment.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_07.sv:28:      : Port 3 (data) of spi_master is connected to data
10 error(s) during elaboration.
