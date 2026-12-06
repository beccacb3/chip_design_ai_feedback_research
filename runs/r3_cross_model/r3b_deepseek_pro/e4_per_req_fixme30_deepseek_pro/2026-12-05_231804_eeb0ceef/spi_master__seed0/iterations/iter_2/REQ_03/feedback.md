### Requirement Group `[REQ_03]`
Requirement: A send error is asserted when a write is attempted while the input buffer is not empty, and is cleared on reset or when res_senderr is asserted.

### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_03.sv:57: warning: task definition for "apply_reset" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_03.sv:96: warning: task definition for "wait_for_idle" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_03.sv:104: warning: task definition for "clear_senderr" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_03.sv:116: warning: task definition for "test_write_when_full" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_03.sv:172: warning: task definition for "test_clear_error" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_03.sv:220: warning: task definition for "test_reset_clear_error" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_03.sv:65: error: lsbfirst is not a valid l-value in tb_REQ_03.apply_reset.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_03.sv:46:      : lsbfirst is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_03.sv:66: error: mode is not a valid l-value in tb_REQ_03.apply_reset.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_03.sv:47:      : mode is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_03.sv:34: warning: Port 13 (mode) of spi_master expects 2 bits, got 1.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_03.sv:34:        : Padding 1 high bits of the port.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_03.sv:282: error: lsbfirst is not a valid l-value in tb_REQ_03.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_03.sv:46:      : lsbfirst is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_03.sv:283: error: mode is not a valid l-value in tb_REQ_03.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_03.sv:47:      : mode is declared here as wire.
4 error(s) during elaboration.
