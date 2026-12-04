### Requirement Group `[REQ_WRITE_DATA_STORAGE]`
Requirement: In write operations, when a full data byte is received, the module stores
the byte into the internal memory at the current memory address and
transitions to the data_ack state. The memory address is then incremented.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing write_data_complete scenario...
DEBUG i2c_slave; stop condition detected at               100000
DEBUG i2c_slave; start condition detected at               107000
DEBUG i2c_slave; command byte received (write) at               210000
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_DATA_STORAGE.sv:135: FAIL: [REQ_WRITE_DATA_STORAGE] No ACK for address
       Time: 225000 Scope: tb_REQ_WRITE_DATA_STORAGE.test_write_data_complete
