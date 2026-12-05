### Requirement Group `[REQ_SDA_OUTPUT_CONTROL]`
Requirement: The SDA line is driven low when sda_o is 0, and released (high-impedance)
when sda_o is 1. This allows the slave to pull SDA low for acknowledgments
and data transmission, while letting the master control the line otherwise.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing SDA driven low for ACK...
DEBUG i2c_slave; stop condition detected at                    0
DEBUG i2c_slave; start condition detected at                11000
DEBUG i2c_slave; command byte received (write) at                47000
DEBUG i2c_slave; address received. adr=00, ack=1
DEBUG i2c_slave; data block write aa to address 00
DEBUG i2c_slave; stop condition detected at               130000
PASS: SDA driven low test completed
Testing SDA released (high-Z) for read...
DEBUG i2c_slave; start condition detected at               172000
DEBUG i2c_slave; command byte received (read) at               208000
DEBUG i2c_slave; data block read xx from address 01 (1)
DEBUG i2c_slave; memcheck [0]=aa, [1]=xx, [2]=xx
DEBUG i2c_slave; data block read xx from address 02 (2)
DEBUG i2c_slave; stop condition detected at               264000
PASS: SDA released test completed
Testing SDA released in idle state...
PASS: SDA released in idle test completed
Testing SDA driven low during data transmission...
DEBUG i2c_slave; start condition detected at               346000
DEBUG i2c_slave; command byte received (write) at               382000
DEBUG i2c_slave; address received. adr=00, ack=1
DEBUG i2c_slave; data block write 55 to address 00
DEBUG i2c_slave; start condition detected at               465000
DEBUG i2c_slave; data block write 90 to address 01
DEBUG i2c_slave; data block write zz to address 02
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_SDA_OUTPUT_CONTROL.sv:250: FAIL: [REQ_SDA_OUTPUT_CONTROL] Read data mismatch: expected 0x55, got 0xzZ
       Time: 550000 Scope: tb_REQ_SDA_OUTPUT_CONTROL.test_sda_driven_low_data
