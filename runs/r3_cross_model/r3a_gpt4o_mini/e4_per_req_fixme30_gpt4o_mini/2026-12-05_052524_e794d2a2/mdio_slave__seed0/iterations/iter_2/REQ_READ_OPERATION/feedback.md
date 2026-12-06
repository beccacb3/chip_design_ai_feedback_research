### Requirement Group `[REQ_READ_OPERATION]`
Requirement: When a read operation is decoded (opcode 10), the module must drive the MDIO line with the data from the reg_din 
input. The data is shifted out serially, MSB first. The reg_read output signal must be asserted during the data 
output phase. The MDIO line is driven by the module when cd_oe is low, and the mux_0 signal selects the data bit 
to be transmitted.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:64: warning: task definition for "read_opcode_second_bit" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:83: warning: task definition for "read_turnaround_high" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:91: warning: task definition for "read_turnaround_invalid" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:99: warning: task definition for "read_turnaround_drive_zero" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:107: warning: task definition for "read_load_zero" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:114: warning: task definition for "read_load_ones" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:121: warning: task definition for "read_load_mixed" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:128: warning: task definition for "read_data_bit_one" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:135: warning: task definition for "read_data_bit_zero" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:142: warning: task definition for "read_signal_asserted" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:148: warning: task definition for "read_completion" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:154: warning: task definition for "idle_driver_disabled" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:22: error: reg mdio; cannot be driven by primitives or continuous assignment.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:22: error: Inout port expression must support continuous assignment.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:22:      : Port 3 (mdio) of mdio_slave is connected to mdio
2 error(s) during elaboration.
