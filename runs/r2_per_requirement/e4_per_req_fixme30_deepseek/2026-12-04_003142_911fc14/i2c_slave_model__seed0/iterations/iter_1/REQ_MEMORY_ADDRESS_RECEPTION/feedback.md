### Requirement Group `[REQ_MEMORY_ADDRESS_RECEPTION]`
Requirement: In write operations, after the slave acknowledgment, the module receives
an 8-bit memory address. When the byte is complete, it stores the address,
transitions to gma_ack, and drives SDA low to acknowledge if the address
is within the valid memory range (0-15), otherwise it does not acknowledge.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing implemented memory address (0-15)...
DEBUG i2c_slave; start condition detected at                20000
DEBUG i2c_slave; command byte received (write) at               147000
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_MEMORY_ADDRESS_RECEPTION.sv:127: FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Address not acknowledged
       Time: 165000 Scope: tb_REQ_MEMORY_ADDRESS_RECEPTION.test_implemented_memory_address
