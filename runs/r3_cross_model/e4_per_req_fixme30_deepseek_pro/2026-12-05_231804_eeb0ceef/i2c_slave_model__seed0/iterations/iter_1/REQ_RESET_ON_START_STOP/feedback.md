### Requirement Group `[REQ_RESET_ON_START_STOP]`
Requirement: On a start or stop condition, the FSM is reset to idle, the SDA output is
released (sda_o set to 1), and the bit counter load signal is asserted.
This ensures the device is ready for a new transaction.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test 1: Start condition reset
DEBUG i2c_slave; start condition detected at              2600000
DEBUG i2c_slave; command byte received (write) at             90102000
DEBUG i2c_slave; stop condition detected at            100100000
DEBUG i2c_slave; stop condition detected at            100101000
DEBUG i2c_slave; start condition detected at            102600000
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET_ON_START_STOP.sv:130: FAIL: [REQ_RESET_ON_START_STOP] ld after pulse: ld expected 0, got 1
       Time: 110200000 Scope: tb_REQ_RESET_ON_START_STOP.check_ld
