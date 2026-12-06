### Requirement Group `[REQ_READ_OPERATION]`
Requirement: When a read operation is decoded (opcode 10), the module must drive the MDIO line with the data from the reg_din 
input. The data is shifted out serially, MSB first. The reg_read output signal must be asserted during the data 
output phase. The MDIO line is driven by the module when cd_oe is low, and the mux_0 signal selects the data bit 
to be transmitted.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:64: warning: task definition for "read_opcode_second_bit" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:79: warning: task definition for "read_turnaround_high" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:85: warning: task definition for "read_turnaround_invalid" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:91: warning: task definition for "read_turnaround_drive_zero" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:97: warning: task definition for "read_load_zero" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:103: warning: task definition for "read_load_ones" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:109: warning: task definition for "read_load_mixed" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:115: warning: task definition for "read_data_bit_one" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:121: warning: task definition for "read_data_bit_zero" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:127: warning: task definition for "read_signal_asserted" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:132: warning: task definition for "read_completion" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:138: warning: task definition for "idle_driver_disabled" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:22: error: reg mdio; cannot be driven by primitives or continuous assignment.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:22: error: Inout port expression must support continuous assignment.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:22:      : Port 3 (mdio) of mdio_slave is connected to mdio
2 error(s) during elaboration.
