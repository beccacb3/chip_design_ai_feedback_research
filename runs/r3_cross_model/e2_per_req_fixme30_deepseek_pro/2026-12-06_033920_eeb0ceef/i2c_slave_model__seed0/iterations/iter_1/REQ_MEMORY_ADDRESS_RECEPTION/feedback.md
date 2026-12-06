### Requirement Group `[REQ_MEMORY_ADDRESS_RECEPTION]`
Requirement: In write operations, after the slave acknowledgment, the module receives
an 8-bit memory address. When the byte is complete, it stores the address,
transitions to gma_ack, and drives SDA low to acknowledge if the address
is within the valid memory range (0-15), otherwise it does not acknowledge.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test 1: implemented_memory_address - Write with valid address 0x05
DEBUG i2c_slave; stop condition detected at               100000
DEBUG i2c_slave; start condition detected at               600000
DEBUG i2c_slave; command byte received (write) at             13102000
DEBUG i2c_slave; address received. adr=05, ack=1
DEBUG i2c_slave; data block write aa to address 05
DEBUG i2c_slave; stop condition detected at             43100000
Test 1 PASSED
Test 2: acknowledged_out_of_range_address - Write with out-of-range address 0x10
DEBUG i2c_slave; start condition detected at             44600000
DEBUG i2c_slave; command byte received (write) at             57102000
DEBUG i2c_slave; address received. adr=10, ack=1
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_MEMORY_ADDRESS_RECEPTION.sv:174: FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Slave should NOT have ACKed out-of-range address 0x10
       Time: 72600000 Scope: tb_REQ_MEMORY_ADDRESS_RECEPTION.$unm_blk_27
