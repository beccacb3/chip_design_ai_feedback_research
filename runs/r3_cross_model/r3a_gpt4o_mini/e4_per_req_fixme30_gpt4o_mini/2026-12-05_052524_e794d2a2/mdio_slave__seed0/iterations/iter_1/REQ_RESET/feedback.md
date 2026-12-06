### Requirement Group `[REQ_RESET]`
Requirement: Upon assertion of the synchronous reset signal, all internal state must be cleared to prepare the module for operation. 
This includes clearing the physical address shift register, register address shift register, data output shift register, 
data input register, and the frame counter. The state machine must return to the idle/wait state, the MDIO output 
driver must be disabled (high-impedance), and all internal enable signals must be deasserted.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:58: warning: task definition for "test_reset_active" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:78: warning: task definition for "test_reset_active_mdio_high" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:102: warning: task definition for "test_reset_active_mdio_low" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:84: error: mdio is not a valid l-value in tb_REQ_RESET.test_reset_active_mdio_high.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:16:      : mdio is declared here as tri.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:108: error: mdio is not a valid l-value in tb_REQ_RESET.test_reset_active_mdio_low.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:16:      : mdio is declared here as tri.
2 error(s) during elaboration.
