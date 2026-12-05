### Requirement Group `[REQ_START_STOP_DETECTION]`
Requirement: Detects I2C start and stop conditions on the SDA line while SCL is high.
A start condition (SDA falling while SCL high) sets sta and clears sto.
A stop condition (SDA rising while SCL high) sets sto and clears sta.
Either condition asserts i2c_reset.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_START_STOP_DETECTION tests
  Test: start_detected
DEBUG i2c_slave; start condition detected at                40000
DEBUG i2c_slave; stop condition detected at                50000
DEBUG i2c_slave; start condition detected at                70000
DEBUG i2c_slave; stop condition detected at                80000
DEBUG i2c_slave; start condition detected at               160000
DEBUG i2c_slave; stop condition detected at               170000
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_START_STOP_DETECTION.sv:85: FAIL: [REQ_START_STOP_DETECTION] Test 1: Start condition not detected (sta=0)
       Time: 200000 Scope: tb_REQ_START_STOP_DETECTION.check_start_detected
