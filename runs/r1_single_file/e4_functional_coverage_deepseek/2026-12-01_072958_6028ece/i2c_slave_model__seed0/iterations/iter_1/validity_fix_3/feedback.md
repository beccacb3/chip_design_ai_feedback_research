### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test: start_detected
DEBUG i2c_slave; start condition detected at                24000
Test: stop_detected
DEBUG i2c_slave; stop condition detected at                37000
Test: low_clock_data_zero
Test: low_clock_data_one
FATAL: /work/runs/e4_functional_coverage_deepseek/2026-12-01_072958_6028ece/i2c_slave_model__seed0/iterations/iter_1/testbench.sv:214: FAIL: [REQ_START_STOP_DETECTION] low_clock_data_one - expected sta=0 sto=1, got sta=0 sto=0
       Time: 56000 Scope: tb_i2c_slave_model.check_sta_sto
