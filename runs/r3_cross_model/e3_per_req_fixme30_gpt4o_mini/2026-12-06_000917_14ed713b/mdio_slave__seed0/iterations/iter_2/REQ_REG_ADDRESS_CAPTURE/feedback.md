### Requirement Group `[REQ_REG_ADDRESS_CAPTURE]`
Requirement: After the physical address, the module must shift in the 5-bit register address from the MDIO line. The address is 
captured bit-by-bit into the reg_add shift register. The captured register address is then presented on the reg_addr 
output for use by the external logic.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:61: warning: task definition for "reg_addr_shift" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:77: warning: task definition for "reg_addr_shift_zero" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:93: warning: task definition for "reg_addr_capture_start" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:109: warning: task definition for "write_reg_addr_capture_start" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:126: warning: task definition for "read_register_minimum" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:143: warning: task definition for "read_register_intermediate" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:160: warning: task definition for "read_register_maximum" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:177: warning: task definition for "write_register_minimum" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:194: warning: task definition for "write_register_intermediate" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:211: warning: task definition for "write_register_maximum" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:21: error: reg mdio; cannot be driven by primitives or continuous assignment.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:21: error: Inout port expression must support continuous assignment.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_REG_ADDRESS_CAPTURE.sv:21:      : Port 3 (mdio) of mdio_slave is connected to mdio
2 error(s) during elaboration.
