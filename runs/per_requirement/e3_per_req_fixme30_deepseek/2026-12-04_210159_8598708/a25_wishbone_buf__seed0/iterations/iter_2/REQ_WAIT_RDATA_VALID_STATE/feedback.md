### Requirement Group `[REQ_WAIT_RDATA_VALID_STATE]`
Requirement: The wait for read data valid flag is set when a valid read request is accepted by the
bus, indicating the module is waiting for the read data to return. It is cleared when
read data becomes valid, allowing subsequent requests to proceed.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test: wait_rdata_set
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/a25_wishbone_buf__seed0/iterations/iter_1/req_tbs/tb_REQ_WAIT_RDATA_VALID_STATE.sv:106: FAIL: [REQ_WAIT_RDATA_VALID_STATE] Write request incorrectly forwarded while waiting for read data
       Time: 36000 Scope: tb_REQ_WAIT_RDATA_VALID_STATE
