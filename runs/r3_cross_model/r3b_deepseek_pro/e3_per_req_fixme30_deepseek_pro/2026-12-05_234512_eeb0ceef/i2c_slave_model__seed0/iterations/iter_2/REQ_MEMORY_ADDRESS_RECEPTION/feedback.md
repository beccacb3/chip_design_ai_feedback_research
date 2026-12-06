### Requirement Group `[REQ_MEMORY_ADDRESS_RECEPTION]`
Requirement: In write operations, after the slave acknowledgment, the module receives
an 8-bit memory address. When the byte is complete, it stores the address,
transitions to gma_ack, and drives SDA low to acknowledge if the address
is within the valid memory range (0-15), otherwise it does not acknowledge.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
DEBUG i2c_slave; stop condition detected at                    0
=== TEST: REQ_MEMORY_ADDRESS_RECEPTION ===
--- Scenario 1: Valid memory address (0x05) ---
DEBUG i2c_slave; start condition detected at              1750000
DEBUG i2c_slave; stop condition detected at              4500000
DEBUG i2c_slave; start condition detected at              5500000
DEBUG i2c_slave; stop condition detected at             10500000
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_MEMORY_ADDRESS_RECEPTION.sv:115: FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Expected ACK for device address write
       Time: 11750000 Scope: tb_REQ_MEMORY_ADDRESS_RECEPTION.$unm_blk_23
