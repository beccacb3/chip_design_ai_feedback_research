### Requirement Group `[REQ_MEMORY_ADDRESS_RECEPTION]`
Requirement: In write operations, after the slave acknowledgment, the module receives
an 8-bit memory address. When the byte is complete, it stores the address,
transitions to gma_ack, and drives SDA low to acknowledge if the address
is within the valid memory range (0-15), otherwise it does not acknowledge.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing implemented memory address (0-15)
DEBUG i2c_slave; start condition detected at                20000
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_MEMORY_ADDRESS_RECEPTION.sv:84: FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Address not acknowledged
       Time: 165000 Scope: tb_REQ_MEMORY_ADDRESS_RECEPTION.send_addr_write
