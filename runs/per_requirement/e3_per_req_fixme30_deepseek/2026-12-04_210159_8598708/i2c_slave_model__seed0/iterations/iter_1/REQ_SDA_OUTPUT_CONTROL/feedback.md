### Requirement Group `[REQ_SDA_OUTPUT_CONTROL]`
Requirement: The SDA line is driven low when sda_o is 0, and released (high-impedance)
when sda_o is 1. This allows the slave to pull SDA low for acknowledgments
and data transmission, while letting the master control the line otherwise.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
DEBUG i2c_slave; stop condition detected at                    0
Test 1: Checking slave drives SDA low for ACK
DEBUG i2c_slave; start condition detected at                11000
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_SDA_OUTPUT_CONTROL.sv:85: FAIL: [REQ_SDA_OUTPUT_CONTROL] Address ACK - SDA should be driven low by slave
       Time: 31000 Scope: tb_REQ_SDA_OUTPUT_CONTROL.check_sda_low
