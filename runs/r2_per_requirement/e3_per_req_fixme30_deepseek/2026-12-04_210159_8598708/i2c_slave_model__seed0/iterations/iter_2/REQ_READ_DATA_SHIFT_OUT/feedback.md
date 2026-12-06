### Requirement Group `[REQ_READ_DATA_SHIFT_OUT]`
Requirement: In read operations, the module shifts out the data from mem_do on each
SCL cycle. When the byte is complete, it transitions to data_ack and
acknowledges if the memory address is still within the valid range.
The memory address is incremented after each byte.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing read_data_shift...
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_DATA_SHIFT_OUT.sv:260: FAIL: [REQ_READ_DATA_SHIFT_OUT] Test timeout
       Time: 100000000 Scope: tb_REQ_READ_DATA_SHIFT_OUT
