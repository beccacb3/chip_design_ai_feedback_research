### Requirement Group `[REQ_FRAME_COUNTER]`
Requirement: The module must maintain a frame counter (cnt_32) to track progress through the 32-bit MDIO frame. The counter 
increments on each active clock cycle during the frame and resets to zero when the frame is complete or when an 
error condition causes the module to return to the idle state. The counter value is used to generate phase 
completion flags (ok_5, ok_10, ok_16, ok_32).


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_FRAME_COUNTER.sv:60: warning: task definition for "test_counter_enabled" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_FRAME_COUNTER.sv:71: warning: task definition for "test_counter_disabled" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_FRAME_COUNTER.sv:81: warning: task definition for "test_preamble_terminal_count" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_FRAME_COUNTER.sv:90: warning: task definition for "test_read_phy_terminal_count" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_FRAME_COUNTER.sv:99: warning: task definition for "test_write_phy_terminal_count" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_FRAME_COUNTER.sv:108: warning: task definition for "test_read_register_terminal_count" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_FRAME_COUNTER.sv:117: warning: task definition for "test_write_register_terminal_count" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_FRAME_COUNTER.sv:126: warning: task definition for "test_read_data_terminal_count" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_FRAME_COUNTER.sv:135: warning: task definition for "test_write_data_terminal_count" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_FRAME_COUNTER.sv:159: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_FRAME_COUNTER.sv:162: error: malformed statement
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_FRAME_COUNTER.sv:156: warning: task definition for "drive_mdio_preamble" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_FRAME_COUNTER.sv:171: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_FRAME_COUNTER.sv:174: error: malformed statement
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_FRAME_COUNTER.sv:168: warning: task definition for "drive_mdio_write_phy" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_FRAME_COUNTER.sv:183: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_FRAME_COUNTER.sv:186: error: malformed statement
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_FRAME_COUNTER.sv:180: warning: task definition for "drive_mdio_write_register" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_FRAME_COUNTER.sv:195: syntax error
I give up.
