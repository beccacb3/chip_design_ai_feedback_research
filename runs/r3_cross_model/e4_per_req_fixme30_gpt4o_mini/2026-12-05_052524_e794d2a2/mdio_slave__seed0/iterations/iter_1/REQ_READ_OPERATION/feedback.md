### Requirement Group `[REQ_READ_OPERATION]`
Requirement: When a read operation is decoded (opcode 10), the module must drive the MDIO line with the data from the reg_din 
input. The data is shifted out serially, MSB first. The reg_read output signal must be asserted during the data 
output phase. The MDIO line is driven by the module when cd_oe is low, and the mux_0 signal selects the data bit 
to be transmitted.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:70: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:73: error: malformed statement
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:64: warning: task definition for "read_opcode_second_bit" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:84: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:87: error: malformed statement
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:80: warning: task definition for "read_turnaround_invalid" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:98: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:101: error: malformed statement
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:94: warning: task definition for "read_load_zero" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:112: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:115: error: malformed statement
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:108: warning: task definition for "read_load_mixed" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:126: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:129: error: malformed statement
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:122: warning: task definition for "read_data_bit_zero" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:138: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:141: error: malformed statement
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:135: warning: task definition for "read_completion" has an empty port declaration list!
