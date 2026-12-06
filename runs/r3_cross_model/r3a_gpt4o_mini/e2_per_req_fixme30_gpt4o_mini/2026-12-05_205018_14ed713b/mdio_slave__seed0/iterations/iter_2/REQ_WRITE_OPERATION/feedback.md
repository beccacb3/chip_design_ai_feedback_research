### Requirement Group `[REQ_WRITE_OPERATION]`
Requirement: When a write operation is decoded (opcode 01), the module must capture the 16-bit data from the MDIO line. The data 
is shifted in serially, MSB first, into the reg_out shift register. After the complete data word is received, the 
reg_write output signal is asserted, and the captured data is presented on the reg_dout output.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:62: warning: task definition for "write_opcode_detected" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:78: warning: task definition for "write_data_shift_zero" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:94: warning: task definition for "write_signal_asserted" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:102: warning: task definition for "write_turnaround_first_bit" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:110: warning: task definition for "write_turnaround_second_bit" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:118: warning: task definition for "write_complete_zero" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:126: warning: task definition for "write_complete_ones" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:134: warning: task definition for "write_complete_mixed" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:142: warning: task definition for "write_driver_disabled" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:155: error: mdio is not a valid l-value in tb_REQ_WRITE_OPERATION.drive_mdio.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:15:      : mdio is declared here as tri.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:158: error: mdio is not a valid l-value in tb_REQ_WRITE_OPERATION.drive_mdio.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:15:      : mdio is declared here as tri.
2 error(s) during elaboration.
