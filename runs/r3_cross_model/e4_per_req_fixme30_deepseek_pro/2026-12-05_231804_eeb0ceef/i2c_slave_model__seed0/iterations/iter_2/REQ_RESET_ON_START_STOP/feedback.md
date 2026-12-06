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
Test 2: Stop condition reset
DEBUG i2c_slave; command byte received (write) at            190102000
DEBUG i2c_slave; stop condition detected at            205100000
Test 3: Start during data transfer
DEBUG i2c_slave; start condition detected at            215100000
DEBUG i2c_slave; command byte received (write) at            302602000
DEBUG i2c_slave; address received. adr=00, ack=1
DEBUG i2c_slave; data block write 55 to address 00
DEBUG i2c_slave; stop condition detected at            492600000
DEBUG i2c_slave; stop condition detected at            492601000
DEBUG i2c_slave; start condition detected at            495100000
Test 4: Stop during data transfer
DEBUG i2c_slave; start condition detected at            505100000
DEBUG i2c_slave; command byte received (write) at            592602000
DEBUG i2c_slave; address received. adr=01, ack=1
DEBUG i2c_slave; data block write aa to address 01
DEBUG i2c_slave; stop condition detected at            787600000
Test 5: Start during read operation
DEBUG i2c_slave; start condition detected at            797600000
DEBUG i2c_slave; command byte received (write) at            885102000
DEBUG i2c_slave; address received. adr=02, ack=1
DEBUG i2c_slave; stop condition detected at            985100000
DEBUG i2c_slave; stop condition detected at            985101000
DEBUG i2c_slave; start condition detected at            987600000
DEBUG i2c_slave; command byte received (read) at           1075102000
DEBUG i2c_slave; data block read xx from address 02 (1)
DEBUG i2c_slave; memcheck [0]=55, [1]=aa, [2]=xx
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_RESET_ON_START_STOP.sv:112: FAIL: [REQ_RESET_ON_START_STOP] start during read: state expected 0, got 4
       Time: 1115100000 Scope: tb_REQ_RESET_ON_START_STOP.check_state
