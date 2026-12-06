### Requirement Group `[REQ_WRITE_OPERATION]`
Requirement: When a write operation is decoded (opcode 01), the module must capture the 16-bit data from the MDIO line. The data 
is shifted in serially, MSB first, into the reg_out shift register. After the complete data word is received, the 
reg_write output signal is asserted, and the captured data is presented on the reg_dout output.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_WRITE_OPERATION.sv:64: warning: task definition for "write_opcode_detected" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_WRITE_OPERATION.sv:81: warning: task definition for "write_data_shift_zero" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_WRITE_OPERATION.sv:97: warning: task definition for "write_signal_asserted" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_WRITE_OPERATION.sv:105: warning: task definition for "write_turnaround_first_bit" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_WRITE_OPERATION.sv:113: warning: task definition for "write_turnaround_second_bit" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_WRITE_OPERATION.sv:121: warning: task definition for "write_complete_zero" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_WRITE_OPERATION.sv:129: warning: task definition for "write_complete_ones" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_WRITE_OPERATION.sv:137: warning: task definition for "write_complete_mixed" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_WRITE_OPERATION.sv:145: warning: task definition for "write_driver_disabled" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_WRITE_OPERATION.sv:156: error: mdio is not a valid l-value in tb_REQ_WRITE_OPERATION.drive_mdio.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_WRITE_OPERATION.sv:15:      : mdio is declared here as tri.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_WRITE_OPERATION.sv:159: error: mdio is not a valid l-value in tb_REQ_WRITE_OPERATION.drive_mdio.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_WRITE_OPERATION.sv:15:      : mdio is declared here as tri.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_WRITE_OPERATION.sv:52: error: Enable of unknown task ``invalid_first_turnaround_bit''.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_WRITE_OPERATION.sv:53: error: Enable of unknown task ``invalid_second_turnaround_bit''.
4 error(s) during elaboration.
