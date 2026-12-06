### Requirement Group `[REQ_08]`
Requirement: During busy state, on the opposite SPI clock phase, the next MOSI bit is driven from the shift register, and when the word length is complete, the received data is captured, slave select is deasserted if no more data, and the module returns to idle.

### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_08.sv:72: warning: task definition for "test_msb_mosi_phase" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_08.sv:101: warning: task definition for "test_lsb_mosi_phase" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_08.sv:130: warning: task definition for "test_word_complete" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_08.sv:152: warning: task definition for "test_word_complete_no_more_data" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_08.sv:174: warning: task definition for "test_word_complete_queued_data" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_08.sv:31: error: reg data; cannot be driven by primitives or continuous assignment.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_08.sv:31: error: Inout port expression must support continuous assignment.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_08.sv:31:      : Port 3 (data) of spi_master is connected to data
2 error(s) during elaboration.
