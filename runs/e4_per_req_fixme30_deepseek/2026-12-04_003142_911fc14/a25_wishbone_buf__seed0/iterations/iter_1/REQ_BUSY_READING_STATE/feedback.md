### Requirement Group `[REQ_BUSY_READING_STATE]`
Requirement: The busy reading flag is set when a valid read request is output (valid high, write low),
indicating the module is handling a read transaction. It is cleared when read data
becomes valid, indicating the read transaction is complete.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Checking busy_reading_set scenario...
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/a25_wishbone_buf__seed0/iterations/iter_0/req_tbs/tb_REQ_BUSY_READING_STATE.sv:79: FAIL: [REQ_BUSY_READING_STATE] o_valid not high after read request
       Time: 46000 Scope: tb_REQ_BUSY_READING_STATE.check_busy_reading_set
