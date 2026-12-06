### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
DEBUG i2c_slave; stop condition detected at                    0
[REQ_START_STOP_DETECTION] Testing start condition detection
DEBUG i2c_slave; start condition detected at               131000
[REQ_START_STOP_DETECTION] start_detected PASSED
[REQ_START_STOP_DETECTION] Testing stop condition detection
DEBUG i2c_slave; start condition detected at               161000
DEBUG i2c_slave; stop condition detected at               171000
[REQ_START_STOP_DETECTION] stop_detected PASSED
[REQ_RESET_ON_START_STOP] Testing reset on start
DEBUG i2c_slave; stop condition detected at               201000
DEBUG i2c_slave; start condition detected at               211000
DEBUG i2c_slave; stop condition detected at               281000
DEBUG i2c_slave; start condition detected at               291000
[REQ_RESET_ON_START_STOP] start_reset PASSED
[REQ_RESET_ON_START_STOP] Testing reset on stop
DEBUG i2c_slave; stop condition detected at               321000
DEBUG i2c_slave; start condition detected at               331000
DEBUG i2c_slave; stop condition detected at               411000
[REQ_RESET_ON_START_STOP] stop_reset PASSED
[REQ_ADDRESS_RECOGNITION] Testing address match (write)
DEBUG i2c_slave; stop condition detected at               441000
DEBUG i2c_slave; start condition detected at               451000
FATAL: /work/runs/r3_cross_model/e2_single_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/i2c_slave_model__seed0/iterations/iter_1/testbench.sv:526: FAIL: Expected ACK (SDA low) but got SDA high
       Time: 556000 Scope: tb_i2c_slave_model.send_byte
