### Requirement Group `[REQ_WRITE_OPERATION]`
Requirement: When a write operation is decoded (opcode 01), the module must capture the 16-bit data from the MDIO line. The data 
is shifted in serially, MSB first, into the reg_out shift register. After the complete data word is received, the 
reg_write output signal is asserted, and the captured data is presented on the reg_dout output.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:101: error: mdio is not a valid l-value in tb_REQ_WRITE_OPERATION.drive_mdio.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:15:      : mdio is declared here as tri.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:103: error: mdio is not a valid l-value in tb_REQ_WRITE_OPERATION.drive_mdio.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:15:      : mdio is declared here as tri.
2 error(s) during elaboration.
