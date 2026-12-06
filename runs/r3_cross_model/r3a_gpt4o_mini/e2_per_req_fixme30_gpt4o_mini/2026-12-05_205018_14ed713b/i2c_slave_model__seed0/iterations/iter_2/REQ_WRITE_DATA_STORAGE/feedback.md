### Requirement Group `[REQ_WRITE_DATA_STORAGE]`
Requirement: In write operations, when a full data byte is received, the module stores
the byte into the internal memory at the current memory address and
transitions to the data_ack state. The memory address is then incremented.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
DEBUG i2c_slave; stop condition detected at                 5000
DEBUG i2c_slave; start condition detected at                15000
DEBUG i2c_slave; start condition detected at                25000
DEBUG i2c_slave; start condition detected at                35000
DEBUG i2c_slave; start condition detected at                45000
DEBUG i2c_slave; start condition detected at                55000
DEBUG i2c_slave; start condition detected at                65000
DEBUG i2c_slave; stop condition detected at                75000
DEBUG i2c_slave; stop condition detected at                85000
DEBUG i2c_slave; start condition detected at                95000
DEBUG i2c_slave; start condition detected at               105000
DEBUG i2c_slave; stop condition detected at               115000
DEBUG i2c_slave; start condition detected at               125000
DEBUG i2c_slave; stop condition detected at               135000
DEBUG i2c_slave; start condition detected at               145000
DEBUG i2c_slave; stop condition detected at               155000
DEBUG i2c_slave; stop condition detected at               165000
DEBUG i2c_slave; start condition detected at               175000
DEBUG i2c_slave; start condition detected at               185000
DEBUG i2c_slave; start condition detected at               195000
DEBUG i2c_slave; start condition detected at               205000
DEBUG i2c_slave; start condition detected at               215000
DEBUG i2c_slave; start condition detected at               225000
DEBUG i2c_slave; stop condition detected at               235000
DEBUG i2c_slave; stop condition detected at               245000
DEBUG i2c_slave; start condition detected at               255000
DEBUG i2c_slave; start condition detected at               265000
DEBUG i2c_slave; stop condition detected at               275000
DEBUG i2c_slave; start condition detected at               285000
DEBUG i2c_slave; stop condition detected at               295000
DEBUG i2c_slave; start condition detected at               305000
DEBUG i2c_slave; stop condition detected at               315000
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_DATA_STORAGE.sv:95: FAIL: [REQ_WRITE_DATA_STORAGE] Memory mismatch at address 0: expected aa, got xx
       Time: 320000 Scope: tb_REQ_WRITE_DATA_STORAGE.$ivl_for_loop0
