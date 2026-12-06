### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
DEBUG i2c_slave; stop condition detected at                    0
[REQ_START_STOP_DETECTION] Testing start condition detection
DEBUG i2c_slave; start condition detected at               101000
[REQ_START_STOP_DETECTION] start_detected PASSED
[REQ_START_STOP_DETECTION] Testing stop condition detection
DEBUG i2c_slave; start condition detected at               131000
DEBUG i2c_slave; stop condition detected at               141000
[REQ_START_STOP_DETECTION] stop_detected PASSED
[REQ_RESET_ON_START_STOP] Testing reset on start
DEBUG i2c_slave; stop condition detected at               171000
DEBUG i2c_slave; start condition detected at               181000
DEBUG i2c_slave; stop condition detected at               251000
DEBUG i2c_slave; start condition detected at               261000
[REQ_RESET_ON_START_STOP] start_reset PASSED
[REQ_RESET_ON_START_STOP] Testing reset on stop
DEBUG i2c_slave; stop condition detected at               291000
DEBUG i2c_slave; start condition detected at               301000
DEBUG i2c_slave; stop condition detected at               381000
[REQ_RESET_ON_START_STOP] stop_reset PASSED
[REQ_ADDRESS_RECOGNITION] Testing address match (write)
DEBUG i2c_slave; stop condition detected at               411000
DEBUG i2c_slave; start condition detected at               421000
FATAL: /work/runs/r3_cross_model/e2_single_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/i2c_slave_model__seed0/iterations/iter_1/testbench.sv:515: FAIL: Expected ACK (SDA low) but got SDA high
       Time: 524000 Scope: tb_i2c_slave_model.send_byte
