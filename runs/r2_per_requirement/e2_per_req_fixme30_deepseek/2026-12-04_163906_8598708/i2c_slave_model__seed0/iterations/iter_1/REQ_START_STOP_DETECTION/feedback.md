### Requirement Group `[REQ_START_STOP_DETECTION]`
Requirement: Detects I2C start and stop conditions on the SDA line while SCL is high.
A start condition (SDA falling while SCL high) sets sta and clears sto.
A stop condition (SDA rising while SCL high) sets sto and clears sta.
Either condition asserts i2c_reset.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_START_STOP_DETECTION tests
DEBUG i2c_slave; stop condition detected at                    0
DEBUG i2c_slave; start condition detected at                10000
  Test: start_detected
DEBUG i2c_slave; stop condition detected at                20000
DEBUG i2c_slave; start condition detected at                30000
DEBUG i2c_slave; stop condition detected at                35000
DEBUG i2c_slave; start condition detected at                40000
DEBUG i2c_slave; stop condition detected at                45000
DEBUG i2c_slave; start condition detected at                50000
DEBUG i2c_slave; stop condition detected at                60000
DEBUG i2c_slave; start condition detected at                65000
DEBUG i2c_slave; stop condition detected at                70000
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_START_STOP_DETECTION.sv:70: FAIL: [REQ_START_STOP_DETECTION] Test 1: Start condition not detected (sta=0)
       Time: 76000 Scope: tb_REQ_START_STOP_DETECTION.check_start_detected
