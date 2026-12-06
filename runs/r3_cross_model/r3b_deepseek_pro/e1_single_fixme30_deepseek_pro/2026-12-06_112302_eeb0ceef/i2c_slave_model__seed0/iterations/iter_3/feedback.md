### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
=== I2C Slave Model Testbench ===
Test 1: Wrong address (no ACK)
DEBUG i2c_slave; start condition detected at              1500000
DEBUG i2c_slave; stop condition detected at             12750000
Test 2: Write and read single byte
DEBUG i2c_slave; start condition detected at             14250000
DEBUG i2c_slave; command byte received (write) at             23002000
DEBUG i2c_slave; address received. adr=00, ack=1
DEBUG i2c_slave; data block write a5 to address 00
DEBUG i2c_slave; stop condition detected at             44000000
DEBUG i2c_slave; start condition detected at             45500000
DEBUG i2c_slave; command byte received (write) at             54252000
DEBUG i2c_slave; address received. adr=00, ack=1
DEBUG i2c_slave; stop condition detected at             66000000
DEBUG i2c_slave; start condition detected at             67500000
DEBUG i2c_slave; command byte received (read) at             76252000
DEBUG i2c_slave; data block read a5 from address 00 (1)
DEBUG i2c_slave; memcheck [0]=a5, [1]=xx, [2]=xx
DEBUG i2c_slave; data block read xx from address 01 (2)
DEBUG i2c_slave; data block read xx from address 02 (2)
FATAL: /work/runs/r3_cross_model/e1_single_fixme30_deepseek_pro/2026-12-06_112302_eeb0ceef/i2c_slave_model__seed0/iterations/iter_3/testbench.sv:156: FAIL: No ACK on device address for read setup
       Time: 99750000 Scope: tb_i2c_slave_model.i2c_read_byte
