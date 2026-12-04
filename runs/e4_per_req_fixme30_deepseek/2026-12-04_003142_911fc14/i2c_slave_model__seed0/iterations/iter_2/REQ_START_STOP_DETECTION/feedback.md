### Requirement Group `[REQ_START_STOP_DETECTION]`
Requirement: Detects I2C start and stop conditions on the SDA line while SCL is high.
A start condition (SDA falling while SCL high) sets sta and clears sto.
A stop condition (SDA rising while SCL high) sets sto and clears sta.
Either condition asserts i2c_reset.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
DEBUG i2c_slave; stop condition detected at                    0
DEBUG i2c_slave; start condition detected at                20000
Test: start_detected
DEBUG i2c_slave; stop condition detected at                60000
DEBUG i2c_slave; start condition detected at                70000
DEBUG i2c_slave; stop condition detected at               151000
DEBUG i2c_slave; start condition detected at               161000
DEBUG i2c_slave; stop condition detected at               201000
DEBUG i2c_slave; start condition detected at               221000
Test: stop_detected
DEBUG i2c_slave; stop condition detected at               261000
DEBUG i2c_slave; start condition detected at               271000
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_START_STOP_DETECTION.sv:106: FAIL: [REQ_START_STOP_DETECTION] Stop condition not detected - sto not set
       Time: 292000 Scope: tb_REQ_START_STOP_DETECTION.check_stop_detected
