### Requirement Group `[REQ_WRITE_DATA_STORAGE]`
Requirement: In write operations, when a full data byte is received, the module stores
the byte into the internal memory at the current memory address and
transitions to the data_ack state. The memory address is then incremented.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
DEBUG i2c_slave; start condition detected at                12000
DEBUG i2c_slave; stop condition detected at                30000
DEBUG i2c_slave; stop condition detected at               100000
DEBUG i2c_slave; start condition detected at               115000
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_DATA_STORAGE.sv:150: FAIL: [REQ_WRITE_DATA_STORAGE] Memory mismatch at index 0: expected aa, got ff
       Time: 130000 Scope: tb_REQ_WRITE_DATA_STORAGE.check_memory
