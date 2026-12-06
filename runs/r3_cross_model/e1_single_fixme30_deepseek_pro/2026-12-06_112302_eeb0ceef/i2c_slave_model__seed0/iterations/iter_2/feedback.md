### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
=== I2C Slave Model Testbench ===
Test 1: Wrong address (no ACK)
DEBUG i2c_slave; stop condition detected at              1000000
DEBUG i2c_slave; start condition detected at              1500000
FATAL: /work/runs/r3_cross_model/e1_single_fixme30_deepseek_pro/2026-12-06_112302_eeb0ceef/i2c_slave_model__seed0/iterations/iter_2/testbench.sv:187: FAIL: ACK received for wrong address
       Time: 11750000 Scope: tb_i2c_slave_model.test_wrong_address
