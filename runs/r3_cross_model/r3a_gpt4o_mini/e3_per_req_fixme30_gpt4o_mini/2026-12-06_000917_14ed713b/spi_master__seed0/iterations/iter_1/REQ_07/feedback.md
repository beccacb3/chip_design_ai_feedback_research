### Requirement Group `[REQ_07]`
Requirement: During busy state, on the appropriate SPI clock phase, data is shifted in from MISO and shifted out through the shift register, with the bit order determining the direction of shifting.

### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_07.sv:70: warning: task definition for "test_msb_shift_miso_0" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_07.sv:98: warning: task definition for "test_msb_shift_miso_1" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_07.sv:126: warning: task definition for "test_lsb_shift_miso_0" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_07.sv:154: warning: task definition for "test_lsb_shift_miso_1" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_07.sv:138: error: ss is not a valid l-value in tb_REQ_07.test_lsb_shift_miso_0.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_07.sv:21:      : ss is declared here as wire.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_07.sv:150: error: ss is not a valid l-value in tb_REQ_07.test_lsb_shift_miso_0.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_07.sv:21:      : ss is declared here as wire.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_07.sv:166: error: ss is not a valid l-value in tb_REQ_07.test_lsb_shift_miso_1.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_07.sv:21:      : ss is declared here as wire.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_07.sv:178: error: ss is not a valid l-value in tb_REQ_07.test_lsb_shift_miso_1.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_07.sv:21:      : ss is declared here as wire.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_07.sv:82: error: ss is not a valid l-value in tb_REQ_07.test_msb_shift_miso_0.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_07.sv:21:      : ss is declared here as wire.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_07.sv:94: error: ss is not a valid l-value in tb_REQ_07.test_msb_shift_miso_0.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_07.sv:21:      : ss is declared here as wire.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_07.sv:110: error: ss is not a valid l-value in tb_REQ_07.test_msb_shift_miso_1.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_07.sv:21:      : ss is declared here as wire.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_07.sv:122: error: ss is not a valid l-value in tb_REQ_07.test_msb_shift_miso_1.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_07.sv:21:      : ss is declared here as wire.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_07.sv:29: error: reg data; cannot be driven by primitives or continuous assignment.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_07.sv:29: error: Inout port expression must support continuous assignment.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_07.sv:29:      : Port 3 (data) of spi_master is connected to data
10 error(s) during elaboration.
