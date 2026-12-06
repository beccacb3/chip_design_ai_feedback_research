### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
DEBUG i2c_slave; stop condition detected at                    0
Test 1: [REQ_START_STOP_DETECTION] start_detected
DEBUG i2c_slave; stop condition detected at                58000
DEBUG i2c_slave; start condition detected at                69000
DEBUG i2c_slave; stop condition detected at               124000
FATAL: /work/runs/r3_cross_model/e3_single_fixme30_deepseek_pro/2026-12-06_060829_eeb0ceef/i2c_slave_model__seed0/iterations/iter_1/testbench.sv:100: [REQ_ADDRESS_RECOGNITION] FAIL: No ACK received from slave
       Time: 139000 Scope: tb_i2c_slave_model.i2c_write_byte
