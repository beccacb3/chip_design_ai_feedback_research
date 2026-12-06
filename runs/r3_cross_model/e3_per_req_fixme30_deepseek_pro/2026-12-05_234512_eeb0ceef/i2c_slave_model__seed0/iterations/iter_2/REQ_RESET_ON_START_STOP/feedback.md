### Requirement Group `[REQ_RESET_ON_START_STOP]`
Requirement: On a start or stop condition, the FSM is reset to idle, the SDA output is
released (sda_o set to 1), and the bit counter load signal is asserted.
This ensures the device is ready for a new transaction.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
============================================
Starting REQ_RESET_ON_START_STOP tests
============================================
DEBUG i2c_slave; stop condition detected at                    0
Running test_start_reset...
DEBUG i2c_slave; start condition detected at              3500000
DEBUG i2c_slave; command byte received (write) at             12252000
DEBUG i2c_slave; start condition detected at             13750000
test_start_reset PASSED
Running test_stop_reset...
DEBUG i2c_slave; stop condition detected at             14500000
DEBUG i2c_slave; start condition detected at             16000000
DEBUG i2c_slave; command byte received (write) at             24752000
DEBUG i2c_slave; stop condition detected at             26500000
test_stop_reset PASSED
Running test_start_reset_from_data...
DEBUG i2c_slave; start condition detected at             28750000
DEBUG i2c_slave; command byte received (write) at             37502000
DEBUG i2c_slave; address received. adr=00, ack=1
DEBUG i2c_slave; start condition detected at             48250000
test_start_reset_from_data PASSED
Running test_stop_reset_from_data...
DEBUG i2c_slave; stop condition detected at             48750000
DEBUG i2c_slave; start condition detected at             50250000
DEBUG i2c_slave; command byte received (write) at             59002000
DEBUG i2c_slave; address received. adr=00, ack=1
DEBUG i2c_slave; stop condition detected at             69750000
test_stop_reset_from_data PASSED
Running test_start_reset_during_read...
DEBUG i2c_slave; start condition detected at             71750000
DEBUG i2c_slave; command byte received (read) at             80502000
DEBUG i2c_slave; data block read xx from address 00 (1)
DEBUG i2c_slave; memcheck [0]=xx, [1]=xx, [2]=xx
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_RESET_ON_START_STOP.sv:131: FAIL: [REQ_RESET_ON_START_STOP] FSM not in idle state after reset condition. Expected 3'b000, got 100
       Time: 82750000 Scope: tb_REQ_RESET_ON_START_STOP.check_idle_state
