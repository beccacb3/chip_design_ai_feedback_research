### Requirement Group `[REQ_SDA_OUTPUT_CONTROL]`
Requirement: The SDA line is driven low when sda_o is 0, and released (high-impedance)
when sda_o is 1. This allows the slave to pull SDA low for acknowledgments
and data transmission, while letting the master control the line otherwise.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_SDA_OUTPUT_CONTROL tests
  Testing SDA released in idle state
DEBUG i2c_slave; stop condition detected at                    0
DEBUG i2c_slave; start condition detected at                15000
DEBUG i2c_slave; stop condition detected at                16000
  Testing SDA driven low (ACK)
DEBUG i2c_slave; start condition detected at                32000
DEBUG i2c_slave; command byte received (write) at                68000
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_SDA_OUTPUT_CONTROL.sv:157: FAIL: [REQ_SDA_OUTPUT_CONTROL] SDA not driven low during ACK
       Time: 73000 Scope: tb_REQ_SDA_OUTPUT_CONTROL.test_sda_driven_low
