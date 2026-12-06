### Requirement Group `[REQ_SDA_OUTPUT_CONTROL]`
Requirement: The SDA line is driven low when sda_o is 0, and released (high-impedance)
when sda_o is 1. This allows the slave to pull SDA low for acknowledgments
and data transmission, while letting the master control the line otherwise.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_SDA_OUTPUT_CONTROL.sv:10: error: reg sda; cannot be driven by primitives or continuous assignment.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_SDA_OUTPUT_CONTROL.sv:10: error: Inout port expression must support continuous assignment.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_SDA_OUTPUT_CONTROL.sv:10:      : Port 2 (sda) of i2c_slave_model is connected to sda
2 error(s) during elaboration.
