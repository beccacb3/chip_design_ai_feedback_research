### Requirement Group `[REQ_09]`
Requirement: On word completion, the producer flag toggles only if no previous character is pending. A read event acknowledges a pending character by toggling the consumer flag.

### compile feedback
Compilation failed:
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_09.sv:54: warning: task definition for "reset_dut" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_09.sv:76: warning: task definition for "wait_for_transmission" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_09.sv:99: warning: task definition for "read_data_from_spi" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_09.sv:126: warning: task definition for "test_char_received_toggle" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_09.sv:154: warning: task definition for "test_completion_with_unread_character" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_09.sv:196: warning: task definition for "test_read_clears_char" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_09.sv:33: error: reg data; cannot be driven by primitives or continuous assignment.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_09.sv:33: error: Inout port expression must support continuous assignment.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_09.sv:33:      : Port 3 (data) of spi_master is connected to data
2 error(s) during elaboration.
