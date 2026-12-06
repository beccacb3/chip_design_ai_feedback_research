### Requirement Group `[REQ_REG_ADDRESS_CAPTURE]`
Requirement: After the physical address, the module must shift in the 5-bit register address from the MDIO line. The address is 
captured bit-by-bit into the reg_add shift register. The captured register address is then presented on the reg_addr 
output for use by the external logic.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:62: warning: task definition for "reg_addr_shift" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:82: warning: task definition for "reg_addr_shift_zero" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:98: warning: task definition for "reg_addr_capture_start" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:114: warning: task definition for "write_reg_addr_capture_start" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:130: warning: task definition for "read_register_minimum" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:146: warning: task definition for "read_register_intermediate" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:162: warning: task definition for "read_register_maximum" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:178: warning: task definition for "write_register_minimum" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:194: warning: task definition for "write_register_intermediate" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:210: warning: task definition for "write_register_maximum" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:229: error: mdio is not a valid l-value in tb_REQ_REG_ADDRESS_CAPTURE.drive_mdio.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:15:      : mdio is declared here as tri.
1 error(s) during elaboration.
