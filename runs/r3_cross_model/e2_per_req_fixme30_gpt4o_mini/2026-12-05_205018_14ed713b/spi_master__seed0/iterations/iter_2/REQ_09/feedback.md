### Requirement Group `[REQ_09]`
Requirement: On word completion, the producer flag toggles only if no previous character is pending. A read event acknowledges a pending character by toggling the consumer flag.

### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_09.sv:82: warning: task definition for "test_char_received_toggle" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_09.sv:96: warning: task definition for "test_completion_with_unread_character" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_09.sv:115: warning: task definition for "test_read_clears_char" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_09.sv:84: error: data is not a valid l-value in tb_REQ_09.test_char_received_toggle.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_09.sv:10:      : data is declared here as wire.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_09.sv:98: error: data is not a valid l-value in tb_REQ_09.test_completion_with_unread_character.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_09.sv:10:      : data is declared here as wire.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_09.sv:104: error: data is not a valid l-value in tb_REQ_09.test_completion_with_unread_character.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_09.sv:10:      : data is declared here as wire.
3 error(s) during elaboration.
