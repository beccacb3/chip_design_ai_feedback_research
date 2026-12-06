### Requirement Group `[REQ_START_STOP_DETECTION]`
Requirement: Detects I2C start and stop conditions on the SDA line while SCL is high.
A start condition (SDA falling while SCL high) sets sta and clears sto.
A stop condition (SDA rising while SCL high) sets sto and clears sta.
Either condition asserts i2c_reset.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
DEBUG i2c_slave; start condition detected at                20000
DEBUG i2c_slave; stop condition detected at                30000
DEBUG i2c_slave; start condition detected at                55000
PASS: start_detected
DEBUG i2c_slave; stop condition detected at                80000
PASS: stop_detected
DEBUG i2c_slave; start condition detected at                95000
DEBUG i2c_slave; stop condition detected at               105000
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_START_STOP_DETECTION.sv:83: FAIL: [REQ_START_STOP_DETECTION] low_clock_data_zero (SDA falling): sto expected 0, got 1
       Time: 145000 Scope: tb_REQ_START_STOP_DETECTION.check_signals
