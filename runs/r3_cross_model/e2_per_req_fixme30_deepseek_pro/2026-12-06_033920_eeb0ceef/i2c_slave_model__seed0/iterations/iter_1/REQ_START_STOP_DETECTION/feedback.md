### Requirement Group `[REQ_START_STOP_DETECTION]`
Requirement: Detects I2C start and stop conditions on the SDA line while SCL is high.
A start condition (SDA falling while SCL high) sets sta and clears sto.
A stop condition (SDA rising while SCL high) sets sto and clears sta.
Either condition asserts i2c_reset.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
DEBUG i2c_slave; stop condition detected at                    0
Test 1: start_detected
DEBUG i2c_slave; start condition detected at                10000
DEBUG i2c_slave; stop condition detected at                16000
DEBUG i2c_slave; start condition detected at                30000
Test 2: stop_detected
DEBUG i2c_slave; stop condition detected at                44000
Test 3: low_clock_data_zero
DEBUG i2c_slave; start condition detected at                52000
DEBUG i2c_slave; stop condition detected at                58000
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_START_STOP_DETECTION.sv:82: FAIL: [REQ_START_STOP_DETECTION] low_clock_data_one: sto expected 1, got 0
       Time: 88000 Scope: tb_REQ_START_STOP_DETECTION.check_signals
