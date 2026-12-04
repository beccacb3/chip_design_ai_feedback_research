### Requirement Group `[REQ_READ_DATA_PRELOAD]`
Requirement: When a read operation is requested (R/W bit set), the module preloads
the data from the current memory address into mem_do so it can be
shifted out on subsequent SCL cycles.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
DEBUG i2c_slave; stop condition detected at                10000
DEBUG i2c_slave; start condition detected at                12000
DEBUG i2c_slave; stop condition detected at                97000
DEBUG i2c_slave; start condition detected at               102000
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/i2c_slave_model__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_DATA_PRELOAD.sv:158: FAIL: [REQ_READ_DATA_PRELOAD] Read data mismatch: expected a5, got zz
       Time: 182000 Scope: tb_REQ_READ_DATA_PRELOAD.read_with_preload_check
