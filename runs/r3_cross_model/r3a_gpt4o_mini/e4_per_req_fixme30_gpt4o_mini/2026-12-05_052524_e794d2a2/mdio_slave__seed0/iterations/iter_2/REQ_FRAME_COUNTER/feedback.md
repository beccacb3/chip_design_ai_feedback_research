### Requirement Group `[REQ_FRAME_COUNTER]`
Requirement: The module must maintain a frame counter (cnt_32) to track progress through the 32-bit MDIO frame. The counter 
increments on each active clock cycle during the frame and resets to zero when the frame is complete or when an 
error condition causes the module to return to the idle state. The counter value is used to generate phase 
completion flags (ok_5, ok_10, ok_16, ok_32).


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_FRAME_COUNTER.sv:61: warning: task definition for "test_counter_enabled" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_FRAME_COUNTER.sv:73: warning: task definition for "test_counter_disabled" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_FRAME_COUNTER.sv:87: warning: task definition for "test_preamble_terminal_count" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_FRAME_COUNTER.sv:99: warning: task definition for "test_read_phy_terminal_count" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_FRAME_COUNTER.sv:111: warning: task definition for "test_write_phy_terminal_count" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_FRAME_COUNTER.sv:123: warning: task definition for "test_read_register_terminal_count" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_FRAME_COUNTER.sv:135: warning: task definition for "test_write_register_terminal_count" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_FRAME_COUNTER.sv:147: warning: task definition for "test_read_data_terminal_count" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_FRAME_COUNTER.sv:159: warning: task definition for "test_write_data_terminal_count" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_FRAME_COUNTER.sv:173: error: mdio is not a valid l-value in tb_REQ_FRAME_COUNTER.drive_mdio.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_FRAME_COUNTER.sv:16:      : mdio is declared here as tri.
1 error(s) during elaboration.
