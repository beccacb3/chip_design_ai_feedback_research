### Requirement Group `[REQ_RESET]`
Requirement: Upon assertion of the synchronous reset signal, all internal state must be cleared to prepare the module for operation. 
This includes clearing the physical address shift register, register address shift register, data output shift register, 
data input register, and the frame counter. The state machine must return to the idle/wait state, the MDIO output 
driver must be disabled (high-impedance), and all internal enable signals must be deasserted.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:74: error: mdio is not a valid l-value in tb_REQ_RESET.test_reset_active_mdio_high.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:16:      : mdio is declared here as wire.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:91: error: mdio is not a valid l-value in tb_REQ_RESET.test_reset_active_mdio_low.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:16:      : mdio is declared here as wire.
2 error(s) during elaboration.
