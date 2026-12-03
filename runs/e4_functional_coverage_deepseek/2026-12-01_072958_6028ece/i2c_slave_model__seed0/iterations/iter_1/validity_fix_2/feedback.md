### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test: start_detected
DEBUG i2c_slave; start condition detected at                12000
Test: stop_detected
DEBUG i2c_slave; stop condition detected at                17000
Test: low_clock_data_zero
Test: low_clock_data_one
Test: start_reset
DEBUG i2c_slave; start condition detected at                24000
FATAL: /work/runs/e4_functional_coverage_deepseek/2026-12-01_072958_6028ece/i2c_slave_model__seed0/iterations/iter_1/testbench.sv:180: FAIL: [REQ_RESET_ON_START_STOP] start_reset bit_cnt - expected bit_cnt 0, got 7
       Time: 27000 Scope: tb_i2c_slave_model.check_bit_cnt
