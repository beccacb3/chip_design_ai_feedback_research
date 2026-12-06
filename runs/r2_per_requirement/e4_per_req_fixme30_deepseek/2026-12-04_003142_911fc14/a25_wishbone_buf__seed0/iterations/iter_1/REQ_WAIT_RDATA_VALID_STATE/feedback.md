### Requirement Group `[REQ_WAIT_RDATA_VALID_STATE]`
Requirement: The wait for read data valid flag is set when a valid read request is accepted by the
bus, indicating the module is waiting for the read data to return. It is cleared when
read data becomes valid, allowing subsequent requests to proceed.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test: wait_rdata_set
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/a25_wishbone_buf__seed0/iterations/iter_0/req_tbs/tb_REQ_WAIT_RDATA_VALID_STATE.sv:59: FAIL: [REQ_WAIT_RDATA_VALID_STATE] o_valid not set after read request accepted
       Time: 16000 Scope: tb_REQ_WAIT_RDATA_VALID_STATE
