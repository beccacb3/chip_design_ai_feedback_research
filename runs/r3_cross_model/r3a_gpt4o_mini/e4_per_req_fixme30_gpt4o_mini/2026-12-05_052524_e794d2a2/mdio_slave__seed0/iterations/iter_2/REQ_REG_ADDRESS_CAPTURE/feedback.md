### Requirement Group `[REQ_REG_ADDRESS_CAPTURE]`
Requirement: After the physical address, the module must shift in the 5-bit register address from the MDIO line. The address is 
captured bit-by-bit into the reg_add shift register. The captured register address is then presented on the reg_addr 
output for use by the external logic.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:78: warning: task definition for "read_register_minimum" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:87: warning: task definition for "read_register_intermediate" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:96: warning: task definition for "read_register_maximum" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:105: warning: task definition for "write_register_minimum" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:114: warning: task definition for "write_register_intermediate" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:123: warning: task definition for "write_register_maximum" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:137: error: mdio is not a valid l-value in tb_REQ_REG_ADDRESS_CAPTURE.drive_mdio.$ivl_for_loop0.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:15:      : mdio is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:143: error: mdio is not a valid l-value in tb_REQ_REG_ADDRESS_CAPTURE.drive_mdio.$ivl_for_loop1.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:15:      : mdio is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:148: error: mdio is not a valid l-value in tb_REQ_REG_ADDRESS_CAPTURE.drive_mdio.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:15:      : mdio is declared here as wire.
3 error(s) during elaboration.
