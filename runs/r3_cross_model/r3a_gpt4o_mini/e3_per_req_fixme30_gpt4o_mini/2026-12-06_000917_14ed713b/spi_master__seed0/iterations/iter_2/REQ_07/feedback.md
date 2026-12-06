### Requirement Group `[REQ_07]`
Requirement: During busy state, on the appropriate SPI clock phase, data is shifted in from MISO and shifted out through the shift register, with the bit order determining the direction of shifting.

### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_07.sv:70: warning: task definition for "test_msb_shift_miso_0" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_07.sv:98: warning: task definition for "test_msb_shift_miso_1" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_07.sv:126: warning: task definition for "test_lsb_shift_miso_0" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_07.sv:154: warning: task definition for "test_lsb_shift_miso_1" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_07.sv:29: error: reg data; cannot be driven by primitives or continuous assignment.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_07.sv:29: error: Inout port expression must support continuous assignment.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_07.sv:29:      : Port 3 (data) of spi_master is connected to data
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_07.sv:37: error: reg ss; cannot be driven by primitives or continuous assignment.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_07.sv:37: error: Output port expression must support continuous assignment.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_07.sv:37:      : Port 11 (ss) of spi_master is connected to ss
4 error(s) during elaboration.
