### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
DEBUG i2c_slave; stop condition detected at                15000
DEBUG i2c_slave; stop condition detected at               105000
DEBUG i2c_slave; stop condition detected at               165000
DEBUG i2c_slave; start condition detected at               195000
DEBUG i2c_slave; stop condition detected at               315000
DEBUG i2c_slave; stop condition detected at               465000
FATAL: /work/runs/r3_cross_model/e1_single_fixme30_gpt4o_mini/2026-12-05_180039_14ed713b/i2c_slave_model__seed0/iterations/iter_2/testbench.sv:73: FAIL: Write operation failed, expected 0xFF at address 1
       Time: 480000 Scope: tb_i2c_slave_model.test_write
