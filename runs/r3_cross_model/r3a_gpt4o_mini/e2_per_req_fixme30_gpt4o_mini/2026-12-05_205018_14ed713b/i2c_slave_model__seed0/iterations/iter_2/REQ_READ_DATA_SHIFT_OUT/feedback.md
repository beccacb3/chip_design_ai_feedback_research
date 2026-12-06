### Requirement Group `[REQ_READ_DATA_SHIFT_OUT]`
Requirement: In read operations, the module shifts out the data from mem_do on each
SCL cycle. When the byte is complete, it transitions to data_ack and
acknowledges if the memory address is still within the valid range.
The memory address is incremented after each byte.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
DEBUG i2c_slave; start condition detected at                 5000
DEBUG i2c_slave; stop condition detected at                15000
DEBUG i2c_slave; start condition detected at                25000
DEBUG i2c_slave; stop condition detected at                65000
DEBUG i2c_slave; start condition detected at                75000
DEBUG i2c_slave; stop condition detected at                95000
DEBUG i2c_slave; start condition detected at               125000
DEBUG i2c_slave; stop condition detected at               135000
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_DATA_SHIFT_OUT.sv:65: FAIL: [REQ_READ_DATA_SHIFT_OUT] Data mismatch at address 0. Expected: aa, Got: z
       Time: 145000 Scope: tb_REQ_READ_DATA_SHIFT_OUT
