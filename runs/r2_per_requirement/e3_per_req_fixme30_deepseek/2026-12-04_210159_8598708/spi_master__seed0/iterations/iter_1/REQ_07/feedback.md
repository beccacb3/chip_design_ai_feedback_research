### Requirement Group `[REQ_07]`
Requirement: During busy state, on the appropriate SPI clock phase, data is shifted in from MISO and shifted out through the shift register, with the bit order determining the direction of shifting.

### compile feedback
Compilation failed:
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_07.sv:54: warning: task definition for "reset_dut" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_07.sv:80: warning: task definition for "read_data" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_07.sv:88: warning: task definition for "wait_for_transmission" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_07.sv:101: warning: task definition for "test_msb_shift_miso_0" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_07.sv:149: warning: task definition for "test_msb_shift_miso_1" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_07.sv:197: warning: task definition for "test_lsb_shift_miso_0" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_07.sv:245: warning: task definition for "test_lsb_shift_miso_1" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_07.sv:31: error: reg data; cannot be driven by primitives or continuous assignment.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_07.sv:31: error: Inout port expression must support continuous assignment.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_07.sv:31:      : Port 3 (data) of spi_master is connected to data
2 error(s) during elaboration.
