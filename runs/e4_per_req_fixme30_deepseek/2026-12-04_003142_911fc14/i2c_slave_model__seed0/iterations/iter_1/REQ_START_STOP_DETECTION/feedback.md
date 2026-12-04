### Requirement Group `[REQ_START_STOP_DETECTION]`
Requirement: Detects I2C start and stop conditions on the SDA line while SCL is high.
A start condition (SDA falling while SCL high) sets sta and clears sto.
A stop condition (SDA rising while SCL high) sets sto and clears sta.
Either condition asserts i2c_reset.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
DEBUG i2c_slave; stop condition detected at                    0
DEBUG i2c_slave; start condition detected at                10000
Test: start_detected
DEBUG i2c_slave; stop condition detected at                30000
DEBUG i2c_slave; start condition detected at                35000
DEBUG i2c_slave; stop condition detected at                66000
DEBUG i2c_slave; start condition detected at                71000
Test: stop_detected
DEBUG i2c_slave; stop condition detected at                91000
DEBUG i2c_slave; start condition detected at                96000
DEBUG i2c_slave; stop condition detected at               107000
DEBUG i2c_slave; start condition detected at               112000
Test: low_clock_data_zero
Test: low_clock_data_one
Test: transition while SCL low
Test: start after stop
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_START_STOP_DETECTION.sv:87: FAIL: [REQ_START_STOP_DETECTION] Start condition not detected - sta not set
       Time: 231000 Scope: tb_REQ_START_STOP_DETECTION.check_start_detected
