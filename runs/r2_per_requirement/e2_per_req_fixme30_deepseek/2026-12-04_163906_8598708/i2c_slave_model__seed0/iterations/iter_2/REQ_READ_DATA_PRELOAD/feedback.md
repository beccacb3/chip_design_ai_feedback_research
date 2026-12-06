### Requirement Group `[REQ_READ_DATA_PRELOAD]`
Requirement: When a read operation is requested (R/W bit set), the module preloads
the data from the current memory address into mem_do so it can be
shifted out on subsequent SCL cycles.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
DEBUG i2c_slave; stop condition detected at                    0
DEBUG i2c_slave; start condition detected at                12000
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_DATA_PRELOAD.sv:122: FAIL: [REQ_READ_DATA_PRELOAD] Expected ACK from slave
       Time: 40000 Scope: tb_REQ_READ_DATA_PRELOAD.check_ack
