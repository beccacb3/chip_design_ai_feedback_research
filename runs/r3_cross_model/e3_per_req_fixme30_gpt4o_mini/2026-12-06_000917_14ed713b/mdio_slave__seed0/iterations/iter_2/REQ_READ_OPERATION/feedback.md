### Requirement Group `[REQ_READ_OPERATION]`
Requirement: When a read operation is decoded (opcode 10), the module must drive the MDIO line with the data from the reg_din 
input. The data is shifted out serially, MSB first. The reg_read output signal must be asserted during the data 
output phase. The MDIO line is driven by the module when cd_oe is low, and the mux_0 signal selects the data bit 
to be transmitted.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:64: warning: task definition for "read_opcode_second_bit" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:78: warning: task definition for "read_turnaround_high" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:84: warning: task definition for "read_turnaround_invalid" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:90: warning: task definition for "read_turnaround_drive_zero" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:96: warning: task definition for "read_load_zero" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:102: warning: task definition for "read_load_ones" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:108: warning: task definition for "read_load_mixed" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:114: warning: task definition for "read_data_bit_one" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:120: warning: task definition for "read_data_bit_zero" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:126: warning: task definition for "read_signal_asserted" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:131: warning: task definition for "read_completion" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:137: warning: task definition for "idle_driver_disabled" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:115: error: mdio is not a valid l-value in tb_REQ_READ_OPERATION.read_data_bit_one.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:16:      : mdio is declared here as wire.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:121: error: mdio is not a valid l-value in tb_REQ_READ_OPERATION.read_data_bit_zero.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:16:      : mdio is declared here as wire.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:109: error: mdio is not a valid l-value in tb_REQ_READ_OPERATION.read_load_mixed.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:16:      : mdio is declared here as wire.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:103: error: mdio is not a valid l-value in tb_REQ_READ_OPERATION.read_load_ones.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:16:      : mdio is declared here as wire.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:97: error: mdio is not a valid l-value in tb_REQ_READ_OPERATION.read_load_zero.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:16:      : mdio is declared here as wire.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:65: error: mdio is not a valid l-value in tb_REQ_READ_OPERATION.read_opcode_second_bit.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:16:      : mdio is declared here as wire.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:66: error: mdio is not a valid l-value in tb_REQ_READ_OPERATION.read_opcode_second_bit.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:16:      : mdio is declared here as wire.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:67: error: mdio is not a valid l-value in tb_REQ_READ_OPERATION.read_opcode_second_bit.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:16:      : mdio is declared here as wire.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:68: error: mdio is not a valid l-value in tb_REQ_READ_OPERATION.read_opcode_second_bit.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:16:      : mdio is declared here as wire.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:69: error: mdio is not a valid l-value in tb_REQ_READ_OPERATION.read_opcode_second_bit.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:16:      : mdio is declared here as wire.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:70: error: mdio is not a valid l-value in tb_REQ_READ_OPERATION.read_opcode_second_bit.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:16:      : mdio is declared here as wire.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:71: error: mdio is not a valid l-value in tb_REQ_READ_OPERATION.read_opcode_second_bit.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:16:      : mdio is declared here as wire.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:72: error: mdio is not a valid l-value in tb_REQ_READ_OPERATION.read_opcode_second_bit.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:16:      : mdio is declared here as wire.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:73: error: mdio is not a valid l-value in tb_REQ_READ_OPERATION.read_opcode_second_bit.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:16:      : mdio is declared here as wire.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:91: error: mdio is not a valid l-value in tb_REQ_READ_OPERATION.read_turnaround_drive_zero.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:16:      : mdio is declared here as wire.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:79: error: mdio is not a valid l-value in tb_REQ_READ_OPERATION.read_turnaround_high.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:16:      : mdio is declared here as wire.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:85: error: mdio is not a valid l-value in tb_REQ_READ_OPERATION.read_turnaround_invalid.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_OPERATION.sv:16:      : mdio is declared here as wire.
17 error(s) during elaboration.
